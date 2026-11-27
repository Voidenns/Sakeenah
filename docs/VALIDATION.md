# Validation record

Initial full CI run: https://github.com/Voidenns/Sakeenah/actions/runs/45999947854

- Xcode 16.4, iOS 18.5 SDK, iOS deployment target 17.0.
- Quran integrity validation: passed, 114 surahs / 6,236 ayahs and expected text/font SHA-256.
- Swift core tests: 17 passed, 0 failures.
- Release build: app and WidgetKit extension succeeded for physical iPhone architecture arm64.
- Unsigned IPA packaged and uploaded as a workflow artifact.

This is build and unit-test evidence. Installation with the user's certificate,
runtime behavior on a physical iPhone, visual Quran/font review, notification delivery,
VoiceOver, Dynamic Type and widget entitlement behavior still need device testing.

The current Actions status is authoritative for later commits. A past successful run
does not certify unbuilt changes or external signing services.
