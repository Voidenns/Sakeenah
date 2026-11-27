# Full-screen layout validation — 0.1.2 (3)

The app window now uses the SwiftUI scene lifecycle, fills the available scene,
and declares the native iPhone device family explicitly on the app and widget
targets. The shipped IPA is checked for its scene manifest and compiled launch
storyboard, rather than relying only on the source configuration.

Verified workflow: https://github.com/Voidenns/Sakeenah/actions/runs/46019580232

| Simulator | iOS | Display / app window in points | Tab bar bottom | Result |
| --- | --- | --- | --- | --- |
| iPhone SE (3rd generation) | 18.5 | 375 × 667 | 667 | Passed |
| iPhone 16 Pro | 18.5 | 402 × 874 | 874 | Passed |
| iPhone 16 Pro Max | 18.5 | 440 × 956 | 956 | Passed |
| iPhone 16 Pro | 26.2 | 402 × 874 | 874 | Passed |

Each UI test launches the app, dismisses initial setup, opens all five tabs,
asserts that the app window matches the device display, checks that the bottom
navigation is visible and hittable, and opens Al-Fatihah. Screenshots are retained
for every tab and the reader. Quran-list screenshots from iPhone 16 Pro and SE,
and the SE reader screenshot, were also inspected visually.

The test uses SpringBoard's native coordinate space. `UIScreen.main` in the
separate XCTest runner can report a legacy 320 × 480 viewport and is not used as
the display-size reference.

The workflow also passed all 17 core tests and verified the packaged unsigned
IPA as version 0.1.2, build 3, with UIDeviceFamily `[1]`, a scene manifest and
the compiled LaunchScreen storyboard. These are simulator and build checks;
they do not certify changes an external signing tool may make to the IPA.
