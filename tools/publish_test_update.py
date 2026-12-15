"""Publish the explicitly approved 0.1.14 test update, only if signing matches 0.1.13."""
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
TAG = "v0.1.14"
APK = pathlib.Path("build/KAYRO-debug.apk")
BASE_ARTIFACT = 16896053916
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
    old_zip = api(API + "/actions/artifacts/" + str(BASE_ARTIFACT) + "/zip")
    with zipfile.ZipFile(io.BytesIO(old_zip)) as z:
        names = [name for name in z.namelist() if name.endswith(".apk")]
        if len(names) != 1:
            raise RuntimeError("Previous APK unavailable")
        old = pathlib.Path("/tmp/KAYRO-previous.apk")
        old.write_bytes(z.read(names[0]))
    if signer(old) != signer(APK):
        raise RuntimeError("Signing mismatch: not publishing an incompatible update")
    print("Signing certificate matches installed test version 0.1.13.")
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
        "name": "KAYRO 0.1.14 — Version de test Android",
        "body": "Mode léger, cadrage des arènes et jauge de boss. Pouvoirs tactiles, dangers par monde et trois échos pour briser le bouclier final. Dix gardiens originaux, combats en trois phases, parcours et objectifs par monde, musique adaptative, éclairage, textures et reprise aux arènes. Version de test Android.",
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
