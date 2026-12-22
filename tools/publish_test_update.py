"""Publish 0.1.17 after validation, only if signing matches the previous public 0.1.16 APK."""
import hashlib
import io
import time
import json
import os
import pathlib
import re
import subprocess
import urllib.request
import urllib.error
import zipfile

API = "https://api.github.com/repos/Chasmet/Kayro"
TAG = "v0.1.17"
BASE_TAG = "v0.1.16"
APK = pathlib.Path("build/KAYRO-debug.apk")
TOKEN = os.environ["GH_TOKEN"]
HEAD = os.environ["GITHUB_SHA"]

def api(url, data=None, method=None, content_type="application/json"):
    req = urllib.request.Request(url, data=data, method=method, headers={
        "Authorization": "Bearer " + TOKEN, "Accept": "application/vnd.github+json",
        "Content-Type": content_type, "User-Agent": "KAYRO-CI"})
    # urllib strips some headers on redirect; avoid forwarding token to storage hosts.
    class SafeRedirect(urllib.request.HTTPRedirectHandler):
        def redirect_request(self, req, fp, code, msg, headers, newurl):
            new = super().redirect_request(req, fp, code, msg, headers, newurl)
            if new is not None and not newurl.startswith("https://api.github.com/"):
                new.remove_header("Authorization")
            return new
    with urllib.request.build_opener(SafeRedirect()).open(req, timeout=120) as response:
        return response.read()

def signer(path):
    tool = pathlib.Path(os.environ["ANDROID_HOME"]) / "build-tools/34.0.0/apksigner"
    result = subprocess.check_output([str(tool), "verify", "--print-certs", str(path)], text=True)
    matches = re.findall(r"Signer #\d+ certificate SHA-256 digest: ([0-9a-fA-F]+)", result)
    if not matches:
        raise RuntimeError("No verified signing certificate")
    return sorted(matches)

def main():
    old = pathlib.Path("/tmp/KAYRO-previous.apk")
    previous = "https://github.com/Chasmet/Kayro/releases/download/"+BASE_TAG+"/KAYRO.apk"
    with urllib.request.urlopen(previous, timeout=180) as response, old.open("wb") as target:
        for chunk in iter(lambda: response.read(1048576), b""):
            target.write(chunk)
    if signer(old) != signer(APK):
        raise RuntimeError("Signing mismatch: not publishing an incompatible update")
    print("Signing certificate matches public test version 0.1.16.")
    try:
        existing = json.loads(api(API + "/releases/tags/" + TAG))
    except urllib.error.HTTPError as ex:
        if ex.code != 404:
            raise
        existing = None
    if existing is not None:
        if not existing.get("draft") and any(a["name"] == "KAYRO.apk" for a in existing.get("assets",[])):
            print("Release already available; no replacement.")
            return
        raise RuntimeError("Existing incomplete release: inspect before retrying")
    release = json.loads(api(API + "/releases", json.dumps({
        "tag_name": TAG, "target_commitish": HEAD,
        "name": "KAYRO 0.1.17 — Progression RPG",
        "body": "Progression RPG hors ligne : niveau zéro, chaque ennemi vaincu donne au moins un niveau, dix boss de niveau 10 à 100. Barres de vie, expérience, endurance et Néox ; niveaux des ennemis, patrouilles et tactiques ; profil, crédits, noyaux rares, équipement et sauvegarde. Mise à jour compatible avec la signature et la progression antérieures. Les dix mondes, les vues et les véhicules sont conservés.",
        "draft": True, "prerelease": False
    }).encode(), "POST"))
    upload = release["upload_url"].split("{")[0] + "?name=KAYRO.apk"
    payload = APK.read_bytes()
    asset = json.loads(api(upload, payload, "POST", "application/vnd.android.package-archive"))
    if asset.get("size") != len(payload):
        raise RuntimeError("APK upload size mismatch")
    digest = asset.get("digest")
    if digest and digest != "sha256:"+hashlib.sha256(payload).hexdigest():
        raise RuntimeError("APK checksum mismatch")
    final = json.loads(api(API+"/releases/"+str(release["id"]),json.dumps({"draft":False}).encode(),"PATCH"))
    print("Published:",final["html_url"])
    for attempt in range(6):
        latest = json.loads(api(API+"/releases/latest"))
        if latest["tag_name"] == TAG:
            break
        time.sleep(5)
    else:
        raise RuntimeError("Published tag is not latest")
    public = next(a for a in latest["assets"] if a["name"] == "KAYRO.apk")
    expected = "https://github.com/Chasmet/Kayro/releases/download/"+TAG+"/KAYRO.apk"
    if public["browser_download_url"] != expected:
        raise RuntimeError("Unexpected download location")
    with urllib.request.urlopen(expected,timeout=180) as response:
        remote = hashlib.sha256()
        for block in iter(lambda: response.read(1048576), b""):
            remote.update(block)
    if remote.digest() != hashlib.sha256(payload).digest():
        raise RuntimeError("Public APK mismatch")
    print("Verified public download", remote.hexdigest())

if __name__ == "__main__":
    main()
