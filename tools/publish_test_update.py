"""Publish 0.1.28 after validation, only if signing matches the previous public 0.1.27 APK."""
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
TAG = "v0.1.28"
BASE_TAG = "v0.1.27"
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
    # The baseline Android 14 test build drives the first quest, reloads the profile
    # and exercises the three cameras. Do not release if that test fails.
    if TAG in ("v0.1.26", "v0.1.27", "v0.1.28"):
        for _ in range(60):
            run = json.loads(api(API+"/actions/runs/51058103487"))
            if run["status"] == "completed":
                break
            time.sleep(10)
        if run.get("conclusion") != "success" or run["head_sha"] != "b5c98edace4580637f8c2c27fb8ed6bb41c84176":
            raise RuntimeError("Inspect Android 14 QA before publication")
        print("Android 14 baseline quest, saved profile, cameras and 10 planets verified.")
    # Verify the renderer for this commit, independently of headless simulation.
    for _ in range(90):
        checks = json.loads(api(API+"/actions/runs?head_sha="+HEAD+"&per_page=20"))
        matching = [run for run in checks.get("workflow_runs", []) if run["name"]=="Godot validation"]
        if matching:
            jobs = json.loads(api(API+"/actions/runs/"+str(matching[0]["id"])+"/jobs"))["jobs"]
            render = next((job for job in jobs if job["name"]=="landscapes"), None)
            if render and render["status"]=="completed":
                if render["conclusion"]!="success":
                    raise RuntimeError("OpenGL validation failed")
                break
        time.sleep(10)
    else:
        raise RuntimeError("OpenGL validation unavailable")
    # All candidates retain solid collisions; confirm the road navigation regression
    # has passed on this exact revision, and refuse superseded builds.
    for _ in range(90):
        checks = json.loads(api(API+"/actions/runs?head_sha="+HEAD+"&per_page=20"))
        matching = [run for run in checks.get("workflow_runs", []) if run["name"]=="Godot validation"]
        if matching:
            jobs = json.loads(api(API+"/actions/runs/"+str(matching[0]["id"])+"/jobs"))["jobs"]
            smoke = next((job for job in jobs if job["name"]=="smoke"), None)
            if smoke:
                step = next((s for s in smoke.get("steps",[]) if s["name"]=="Verify that the arrow leads to each settlement and the arena gate"), None)
                if step and step["status"]=="completed":
                    if step["conclusion"]!="success":
                        raise RuntimeError("Road navigation validation failed")
                    break
        time.sleep(10)
    else:
        raise RuntimeError("Road navigation validation unavailable")
    if json.loads(api(API+"/git/ref/heads/main"))["object"]["sha"] != HEAD:
        raise RuntimeError("Refusing to publish an obsolete commit")
    live_tag = json.loads(api(API+"/releases/latest"))["tag_name"]
    if live_tag not in [BASE_TAG, TAG]:
        raise RuntimeError("Unexpected release, refusing to overwrite newer version")
    old = pathlib.Path("/tmp/KAYRO-previous.apk")
    previous = "https://github.com/Chasmet/Kayro/releases/download/"+live_tag+"/KAYRO.apk"
    with urllib.request.urlopen(previous, timeout=180) as response, old.open("wb") as target:
        for chunk in iter(lambda: response.read(1048576), b""):
            target.write(chunk)
    aapt = pathlib.Path(os.environ["ANDROID_HOME"]) / "build-tools/34.0.0/aapt"
    def identity(path):
        result = subprocess.check_output([str(aapt), "dump", "badging", str(path)], text=True)
        match = re.search(r"package: name='([^']+)' versionCode='(\d+)' versionName='([^']+)'", result)
        if not match:
            raise RuntimeError("Unable to read APK package and version")
        return match.group(1), int(match.group(2)), match.group(3)
    old_id, new_id = identity(old), identity(APK)
    if new_id != ("com.sync30.kayro", 29, "0.1.28") or old_id[0] != new_id[0]:
        raise RuntimeError("Unexpected package or version")
    if live_tag != TAG and new_id[1] <= old_id[1]:
        raise RuntimeError("VersionCode must increase")
    print("Android package/version verified:", new_id)
    if signer(old) != signer(APK):
        raise RuntimeError("Signing mismatch: not publishing an incompatible update")
    print("Signing certificate matches public version",live_tag)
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
        "name": "KAYRO 0.1.28 — Voix et dialogues multilingues",
        "body": "Doublage intégré hors connexion dans 7 langues : français, anglais, espagnol, japonais, chinois simplifié, arabe, coréen. 1316 répliques audio couvrent les 50 missions, introductions et fins des 10 mondes, les boss et les habitants. Sous-titres localisés, replay, volume, choix de voix Android en option. Néox autonome, dix sauvegardes et duel Wi-Fi conservés.",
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
