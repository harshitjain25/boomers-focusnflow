# Installation and Testing Guide

FocusNFlow | Team Boomers | 11 December 2026 (America/New_York)
Tested main: `ba2c4b64cbb272f30ff76642f231fad7ac7834d4`

## Private release installation

Use the ignored private release APK in ../18_release_build/. Verify its SHA256 against SHA256SUMS.txt. Enable USB debugging, authorize the computer, then use adb install -r with the complete APK path. Launch com.example.focus_n_flow/.MainActivity. Do not uninstall or clear app data to preserve the current account and saved data.

The phone was restored to the exact main release after local-demo testing. It remains on approved fictional QA account A; sign out and use your normal account when you are ready. Original saved Firebase data was not deleted.

## Reproduce regression tests

Use a clean isolated clone of main at ba2c4b6; flutter pub get --enforce-lockfile; flutter analyze --no-pub; flutter test --no-pub --machine. Use existing lockfiles and emulator configuration. Run npm ci in test/firestore_rules and functions_sessions with ignore-scripts/no-audit/no-fund as recorded in logs.

Run the seven existing Node suites serially under firebase emulators:exec with --project demo-focusnflow --config firebase.storage-emulator.json --only auth,firestore,functions,storage. Java21 is required here. Exact commands, duration metadata and complete sanitized logs are retained in 01_automated_testing/. Supplemental security and scheduler harnesses live only in _support/.

## Local-only Android demo

Start existing Firebase emulators on Auth9099, Firestore8080, Storage9199 and Functions. Create only fictional fixtures in demo-focusnflow. Build: flutter build apk --debug --no-pub -t lib/main_demo.dart --dart-define=EMULATOR_HOST=127.0.0.1. Reverse tcp9099/8080/9199 via adb for each attached device.

Use Android17 for the current localhost build. Android16 blocked Auth HTTP cleartext (BUG-004). The replacement Android17 virtual device and SDK were created under temporary directories; no app network policy was changed. Without emulators and reverse ports, local demo features will not work.

Account secrets are intentionally excluded from reports. Use your own disposable fictional QA credentials. _support/private contains local-only generated test values and is ignored; never publish it. The seeded local group is fixture setup, not proof of group creation through UI.

## Real FCM and Console

Use the separate existing main_fcm_demo.dart diagnostic for registered real-device FCM tests. Keep tokens private; send only to your dedicated QA device. Follow docs/firebase_messaging.md. Do not enable billing or deploy services as part of this handoff.

Analytics verification requires a currently selected debug device and fresh event receipt; existing event counts do not establish delivery from final main. Restore app-specific diagnostic properties after use. See manual checklist for remaining user-controlled steps.

## Known setup caveats

Windows blocked the bundled JRE used by an existing Android CLI. An official separate command-line-tools distribution with installed Java21 was used instead; no security protection was disabled. An existing emulator SDK update failed on a locked file; the Android17 runtime was installed in a separate temporary SDK.

No LibreOffice renderer is available in the bundled runtime, so polished PDFs and editable Markdown are supplied. DOCX output is not presented as finished without the required render-and-inspect verification. XLSX files are editable and separately rendered/checked.
