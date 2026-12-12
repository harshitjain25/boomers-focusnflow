# FocusNFlow - proposed project README

Team Boomers: Harshit Jain and Parsh Jadon. Flutter/Dart Android study planning and course collaboration application.

## Verified version

Main `ba2c4b64cbb272f30ff76642f231fad7ac7834d4`. QA results and limitations: [evidence master index](../README.md). This proposed README does not replace the tracked root README.

## Application entrypoints

- `lib/main.dart`: live Firebase release (auth, profiles, tasks, planner, rooms, groups, text chat, shared timer, saved plans).
- `lib/main_demo.dart`: named local Firebase app; fictional accounts; local session/inbox/image workflows.
- `lib/main_fcm_demo.dart`: separate real-FCM diagnostic; production session-to-push bridge is not connected.

## Setup and verification

Use Flutter3.47.2/Dart3.13.2, Java21, Android SDK and locked dependencies. Run `flutter pub get --enforce-lockfile`, `flutter analyze --no-pub`, `flutter test --no-pub --machine`. Backend suites use existing Firebase emulator configs and `demo-focusnflow`; see [installation/testing guide](09_Installation_and_Testing_Guide.md) for reproducible commands and ports. Functions declare Node22; this run used host24.22.1 in emulator.

## Security and release boundaries

No billing upgrade or production deployment is required for local testing. Keep real Firebase client configuration in ignored/build-time inputs before any future publication under the standing user policy. Current tracked literal values are an open policy issue. Never publish credentials, ignored QA private files or key-bearing APKs. Release build uses existing debug signing and is intended for private testing/course handoff only.

## Current QA

278 unique automated tests passed. 94 interactive Android cases: 90 PASS / 4 FAIL. See issue register for performance, greeting, accessibility, join-route and Android16 local-network findings. See [remaining tests](MANUAL_TESTS_REMAINING.md) before claiming full submission readiness.
