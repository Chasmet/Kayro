import importlib.util
from pathlib import Path
import tempfile
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("tv_patch",ROOT/"tools/patch_tv_manifest.py")
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)
A=mod.A
with tempfile.TemporaryDirectory() as tmp:
    path=Path(tmp)/"src/main/AndroidManifest.xml"
    path.parent.mkdir(parents=True)
    path.write_text("""<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-feature android:name="android.hardware.touchscreen" android:required="true"/>
    <uses-permission android:name="com.android.vending.BILLING"/>
    <application android:label="KAYRO"><activity android:name="com.godot.game.GodotApp" android:exported="true">
    <intent-filter><action android:name="android.intent.action.MAIN"/><category android:name="android.intent.category.LAUNCHER"/></intent-filter>
    </activity></application></manifest>""")
    banner=ROOT/"play/tv/banner.png"
    assert mod.patch(path,banner)
    assert mod.patch(path,banner)
    root=ET.parse(path).getroot()
    assert len(root.findall("uses-feature"))==4
    for element in root.findall("uses-feature"):
        assert element.get(A+"required")=="false"
    app=root.find("application")
    assert app.get(A+"banner")==mod.BANNER
    cats=[x.get(A+"name") for x in app.findall(".//intent-filter/category")]
    assert cats.count("android.intent.category.LEANBACK_LAUNCHER")==1
    assert cats.count("android.intent.category.LAUNCHER")==1
    assert root.find("uses-permission").get(A+"name")=="com.android.vending.BILLING"
    assert (path.parent/"res/drawable-xhdpi/kayro_tv_banner.png").read_bytes()==banner.read_bytes()
print("KAYRO_TV_MANIFEST_FIXTURE_OK")
