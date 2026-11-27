"""Check the shipped app metadata, not only the source Info.plist."""
import plistlib
import sys
import zipfile

with zipfile.ZipFile(sys.argv[1]) as archive:
    app = "Payload/Sakeenah.app/"
    info = plistlib.loads(archive.read(app + "Info.plist"))
    assert info["CFBundleShortVersionString"] == "0.1.2", "Unexpected app version"
    assert info["CFBundleVersion"] == "3", "Unexpected build number"
    assert info["UIDeviceFamily"] == [1], f"Expected native iPhone target, got {info['UIDeviceFamily']!r}"
    assert "UIApplicationSceneManifest" in info, "Missing scene lifecycle metadata"
    assert "UISceneConfigurations" in info["UIApplicationSceneManifest"]
    launch = info["UILaunchStoryboardName"]
    assert any(name.startswith(app + launch + ".storyboardc/") for name in archive.namelist()), "Launch storyboard was not bundled"
    print("IPA_OK: iPhone app 0.1.2 (3), scene manifest and compiled launch screen present")
