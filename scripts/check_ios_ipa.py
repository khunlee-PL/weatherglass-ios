import plistlib
import re
import sys
from zipfile import ZipFile


def check_ipa(path):
    with ZipFile(path) as ipa:
        app_plists = [
            name for name in ipa.namelist()
            if re.fullmatch(r"Payload/[^/]+\.app/Info\.plist", name)
        ]
        if len(app_plists) != 1:
            raise SystemExit(f"{path}: expected exactly one app Info.plist")
        info = plistlib.loads(ipa.read(app_plists[0]))

    sdk = info.get("DTSDKName", "")
    minimum = info.get("MinimumOSVersion", "")
    sdk_version = re.fullmatch(r"iphoneos(\d+)(?:\.\d+)*", sdk)
    os_version = re.fullmatch(r"(\d+)(?:\.\d+)*", minimum)
    if not sdk_version or int(sdk_version[1]) < 27:
        raise SystemExit(f"{path}: expected iPhoneOS SDK 27 or later, got {sdk!r}")
    if not os_version or int(os_version[1]) < 15:
        raise SystemExit(f"{path}: expected minimum iOS 15 or later, got {minimum!r}")
    print(f"{path}: {sdk}, minimum iOS {minimum}")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("Expected exactly one exported IPA")
    check_ipa(sys.argv[1])
