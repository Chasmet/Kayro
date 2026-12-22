"""Generate real, compressed seven-language speech without cloud services or keys."""
import argparse
import concurrent.futures
import json
import os
import re
import shutil
import subprocess
import tempfile
import wave
from pathlib import Path
from voice_catalog import ROOT, TEXT, LANGUAGES, build

OUT = ROOT / "assets/voice_audio"
VOICES = {"fr": "fr-fr", "en": "en-gb", "es": "es", "ja": "ja", "zh": "cmn-latn-pinyin", "ar": "ar", "ko": "ko"}
FEMALE = {"Sila","Amba","Lume","Esra","Tali","Mika","Nima","Maïa","Yane","Ola","Avi","Ume"}
def profile(role, key):
    if role == "Kayro": return "m2", 44, 158
    if role == "Narrateur": return "m3", 47, 150
    if role == "Iria": return "f2", 75, 156
    if role == "Gardien": return "m3", 28 + int(key[-1]) % 5 * 3, 137
    if role == "Habitant": return "m1", 53, 158
    n = sum(ord(c) for c in role)
    return (("f" if role in FEMALE else "m") + str(n%3+1), (58 if role in FEMALE else 43)+n%9, 152+n%16)

def render(job):
    language, key, words, role = job
    dest = OUT / language / (key + ".ogg")
    dest.parent.mkdir(parents=True, exist_ok=True)
    suffix, pitch, speed = profile(role, key)
    with tempfile.TemporaryDirectory() as temp:
        wav = Path(temp)/"line.wav"
        subprocess.run(["espeak-ng","-v",VOICES[language]+"+"+suffix,"-s",str(speed),"-p",str(pitch),"-a","140","-b","1","-w",str(wav),"--stdin"],input=words.encode("utf-8"),check=True,stdout=subprocess.DEVNULL,stderr=subprocess.PIPE)
        with wave.open(str(wav),"rb") as sound:
            assert sound.getnframes() > sound.getframerate()*.15, (language,key,"missing speech")
            assert sound.getnframes() < sound.getframerate()*90, (language,key,"unexpected length")
        subprocess.run(["ffmpeg","-v","error","-nostdin","-y","-i",str(wav),"-af","highpass=f=65,alimiter=limit=0.90","-ac","1","-ar","22050","-c:a","libvorbis","-q:a","2","-threads","1",str(dest)],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.PIPE)
    assert dest.stat().st_size>1000 and dest.read_bytes()[:4]==b"OggS", (language,key)
    return dest.stat().st_size

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check-only", action="store_true")
    parser.add_argument("--jobs", type=int, default=min(4,os.cpu_count() or 2))
    args = parser.parse_args()
    catalog = build()
    assert json.loads((TEXT/"catalog.json").read_text(encoding="utf-8"))==catalog
    # eSpeak Japanese cannot read kanji, so use a separate phonetic reading
    # (generated from the same Japanese script). Keep the original text for subtitles
    # and native TTS. The Mandarin pinyin-aware voice also pronounces Hanzi correctly.
    ja_readings = json.loads((TEXT/"ja_pronunciation.json").read_text(encoding="utf-8"))
    assert set(ja_readings)==set(catalog["languages"]["ja"])
    assert all(v and not re.search(r"[\u3400-\u9fff\uf900-\ufaff]",v) for v in ja_readings.values())
    jobs=[(code,key,ja_readings[key] if code=="ja" else value,catalog["speakers"][key]) for code in LANGUAGES for key,value in catalog["languages"][code].items()]
    if not args.check_only:
        for tool in ("espeak-ng","ffmpeg"):
            if not shutil.which(tool): raise SystemExit("Install "+tool+" before rendering")
        with concurrent.futures.ThreadPoolExecutor(max_workers=max(1,args.jobs)) as pool:
            total=0
            for i,size in enumerate(pool.map(render,jobs),1):
                total+=size
                if i%188==0: print("KAYRO_VOICE_RENDER",i,"/",len(jobs),flush=True)
    expected={(OUT/code/(key+".ogg")).resolve() for code,key,_,_ in jobs}
    actual={p.resolve() for p in OUT.glob("*/*.ogg")}
    assert actual==expected, (len(actual),len(expected))
    total=0
    for p in expected:
        assert p.stat().st_size>1000
        with p.open("rb") as f: assert f.read(4)==b"OggS"
        total+=p.stat().st_size
    print("KAYRO_OFFLINE_VOICES_OK",len(expected),total,flush=True)

if __name__=="__main__": main()
