"""Adds what Bags Count needs to the Android files made by `flutter create` (not kept in git)."""
import re
import shutil
from pathlib import Path

m = Path("android/app/src/main/AndroidManifest.xml")
x = m.read_text(encoding="utf-8")

perms = ["INTERNET", "ACCESS_NETWORK_STATE", "CAMERA",
         "READ_MEDIA_IMAGES", "READ_EXTERNAL_STORAGE"]
for p in perms:
    tag = f'<uses-permission android:name="android.permission.{p}"/>'
    if tag not in x:
        x = x.replace("<application", tag + "\n    <application", 1)

# allow a plain-http server address too (for testing); Cloud Run is https anyway
if "usesCleartextTraffic" not in x:
    x = x.replace("<application", '<application android:usesCleartextTraffic="true"', 1)

# app name
x = re.sub(r'android:label="[^"]*"', 'android:label="Bags Count"', x, count=1)

# url_launcher (https links + WhatsApp/Telegram share)
intents = ('<intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>')
if 'android.intent.action.VIEW' not in x:
    if "<queries>" in x:
        x = x.replace("<queries>", "<queries>\n        " + intents, 1)
    else:
        x = x.replace("</manifest>", "    <queries>\n        " + intents + "\n    </queries>\n</manifest>", 1)
m.write_text(x, encoding="utf-8")
print("AndroidManifest patched")

# app icon (brand logo)
for d in Path("ci/icons").iterdir():
    dst = Path("android/app/src/main/res") / d.name
    dst.mkdir(parents=True, exist_ok=True)
    shutil.copy(d / "ic_launcher.png", dst / "ic_launcher.png")
print("app icon copied")

# Pin SDK versions so plugins (image_picker, printing …) build cleanly
for name, subs in [
    ("android/app/build.gradle.kts", [
        (r"compileSdk\s*=\s*[^\n]+", "compileSdk = 36"),
        (r"minSdk\s*=\s*[^\n]+", "minSdk = 23"),
        (r"targetSdk\s*=\s*[^\n]+", "targetSdk = 34"),
    ]),
    ("android/app/build.gradle", [
        (r"compileSdk(Version)?\s+[^\n]+", "compileSdk 36"),
        (r"minSdkVersion\s+[^\n]+", "minSdkVersion 23"),
        (r"targetSdkVersion\s+[^\n]+", "targetSdkVersion 34"),
    ]),
]:
    g = Path(name)
    if g.exists():
        t = g.read_text()
        for pat, rep in subs:
            t = re.sub(pat, rep, t, count=1)
        g.write_text(t)
        print("SDK versions set in", name)
        break

# release build: turn OFF code shrinking (R8) so a plugin can't break the release APK
for name in ("android/app/build.gradle.kts", "android/app/build.gradle"):
    g = Path(name)
    if g.exists():
        t = g.read_text()
        if "isMinifyEnabled" not in t and "minifyEnabled" not in t:
            if re.search(r"release\s*\{", t):
                kts = name.endswith(".kts")
                add = ("\n            isMinifyEnabled = false\n            isShrinkResources = false"
                       if kts else "\n            minifyEnabled false\n            shrinkResources false")
                t = re.sub(r"(release\s*\{)", r"\1" + add, t, count=1)
                g.write_text(t)
                print("R8 shrinking off in", name)
        break

# some plugins trip Android lintVital — turn it off so the release build doesn't fail on a lint bug
for name in ("android/build.gradle.kts", "android/build.gradle"):
    g = Path(name)
    if g.exists():
        t = g.read_text()
        if "lintVital" not in t:
            t += ('\nsubprojects {\n    tasks.matching { it.name.contains("lintVital") }.configureEach { enabled = false }\n}\n')
            g.write_text(t)
            print("lintVital off in", name)
        break
