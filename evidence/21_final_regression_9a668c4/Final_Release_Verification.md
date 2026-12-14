# Final release verification

Tested December 13, 2026. Application source and remote main both resolved to `9a668c46de89a7efb435c85e32d744ff613bbd07`. The original working tree had existing desktop-generated changes. Testing used a separate clean checkout. Flutter regenerated desktop registrants in that disposable checkout.

| Release field | Verified value |
|---|---|
| File | app-release.apk |
| Size | 57,729,046 bytes |
| SHA-256 | `4a405a381c9216a03bb01b211fb80c4c478be84cda7266db20539e9746f7d125` |
| Private local copy | C:/MAD/proj02/private-release-9a668c4/app-release.apk |
| Build | Flutter 3.47.2, Dart 3.13.2, Windows, shell Java Temurin 21.0.13.1 |
| Device | Samsung SM-S938U1, Android 17 |
| Package / entry point | com.example.focus_n_flow / lib/main.dart |
| Installation | ADB install -r succeeded on Samsung and paired Android 17 emulator |
| Launch | Cold launch returned OK in 546 ms and reached the authenticated home |
| Signing and distribution | Repository uses debug signing for private coursework release installation |

To reproduce from the verified checkout, run `flutter pub get`, `flutter analyze`, `flutter test`, then `flutter build apk --release`. On Windows run `Get-FileHash -Algorithm SHA256 .\app-release.apk` on the privately supplied file. With the phone unlocked and USB debugging authorized, use `adb -d install -r .\app-release.apk` and `adb -d shell am start -W -n com.example.focus_n_flow/.MainActivity`.

[Build and installation logs](01_build_and_automated_tests/) · [Launch screenshot](01_build_and_automated_tests/REL-01_samsung_home.png) · [Restrictions and manual checks](10_defects_and_limitations/observations.md).

The APK contains client configuration. Keep it outside Git and deliver only through the approved private course channel. The Android 16 local demo used a distinct debug APK and local Firebase services. No APK or course submission was uploaded.
