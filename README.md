# FocusNFlow

**Team Boomers · Georgia State University · Mobile Application Development, Graduate Project 2 (Fall 2026)**

Harshit Jain and Parsh Jadon developed FocusNFlow to help students plan personal study time and coordinate coursework with classmates. The Flutter Android app uses Firebase for authentication and real-time collaboration; the study scheduler runs locally in Dart.

## Final submission (December 13, 2026)

- [Presentation video (YouTube)](https://youtu.be/74-Mz9icDNc)
- [Final presentation (PowerPoint)](docs/Boomers_FocusNFlow_Final_Presentation.pptx)
- [Final project report (PDF)](docs/Boomers_FocusNFlow_Final_Project_Report.pdf)
- [Team AI usage log](AI_Usage_Log.md)
- [Final regression evidence](evidence/21_final_regression_9a668c4/Final_Regression_Test_Report.md)
- [Tested Android APK (GitHub Release download)](https://github.com/harshitjain25/boomers-focusnflow/releases/download/focusnflow-final-9a668c4/app-release.apk).

The final release was tested on commit `9a668c46de89a7efb435c85e32d744ff613bbd07`. It passed 237 Flutter and 73 local Firebase automated tests (310 total); all 28 executed Samsung/paired-device cases passed. There were 3 blocked device checks (Google sign-in, password reset and physical-device FCM) and one not tested (input during active calculation). The release APK installed on Samsung SM-S938U1 Android 17 and Android 17 emulator. Fresh Analytics opening and generation events and published Remote Config template v5 were verified. Prior QA results are recorded separately. There are 194 distinct screenshots and 349 acceptance entries across both QA rounds.

APK: `app-release.apk`, 57,729,046 bytes. SHA-256: `4a405a381c9216a03bb01b211fb80c4c478be84cda7266db20539e9746f7d125`. Install via `adb install -r app-release.apk` on an authorized Android device. The release is debug-signed for academic testing and not intended for app store distribution.

The academic release, presentation and evidence are provided for grading. Do not publish service account credentials, registration tokens or passwords.

## Features

- Firebase email/password and Google sign-in, profile editing, class times, weekly availability and personal study tasks.
- Four schedule algorithms: earliest deadline, slack priority, prerequisite-aware and bounded search. The planner includes deadline risks, placement explanations, sensitivity analysis, historical estimates, saved plans, and a configurable daily maximum.
- Campus study-room discovery with explicitly simulated occupancy, course groups, member-only real-time chat and synchronized shared timer.
- Local Firebase emulator demo: study-session requests, conflict prevention, notification inbox, secure session links and image attachments. Separate Android debug FCM diagnostic verifies push receipt.
- Analytics, Remote Config and Crashlytics integration.

## Setup

Use Flutter 3.47.2 / Dart 3.13.2 (or compatible locked SDK), an Android SDK, Java 21 for Firebase emulators, Node.js 22 for Functions and Firebase CLI. Use the project's existing authorized Firebase Android configuration for live testing; do not publish service account credentials, passwords or registration tokens. The tested academic APK is provided as a release asset, not a Git-tracked binary.

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

Live entry point: `lib/main.dart`. A release build can be generated with `flutter build apk --release`; the existing debug signing is for private coursework installation, not distribution through an app store. Google Sign-In requires an authorized signing certificate and matching Firebase configuration.

### Isolated Firebase demo

Install dependencies for the emulator and rules test packages:

```sh
npm ci --prefix functions_sessions
npm ci --prefix test/firestore_rules
firebase emulators:start --project demo-focusnflow --config firebase.storage-emulator.json --only auth,firestore,functions,storage
```

In a separate terminal, for a physical Android device connected over ADB:

```sh
adb reverse tcp:9099 tcp:9099
adb reverse tcp:8080 tcp:8080
adb reverse tcp:9199 tcp:9199
flutter run -t lib/main_demo.dart --dart-define=EMULATOR_HOST=127.0.0.1
```

For a standard Android emulator use `--dart-define=EMULATOR_HOST=10.0.2.2` (the default). Seed permitted fictional groups/courses using the emulator and use fictional accounts. The debug manifest allows only the local emulator addresses for HTTP; release network security is unchanged.

Run the separate messaging diagnostic with `flutter run -t lib/main_fcm_demo.dart` using the authorized live Firebase project. See [messaging architecture and scope](docs/firebase_messaging.md). Automatic production session-change-to-push delivery is not connected; local functions write notification records instead. The project does not require enabling Firebase billing for its emulator demonstration.

## Evaluation and evidence

```sh
dart tool/scheduler_evaluation.dart
```

The fixed synthetic scenarios compare the algorithms on deadline completion, unscheduled work, peak workload, overlaps, prerequisites and median runtime. Bounded search is limited and is not guaranteed globally optimal; difficulty and breaks are user-defined non-medical estimates. Study data is processed locally by the scheduler; authenticated private tasks and saved plans are kept in Firestore.

- [Original scheduler evaluation](docs/scheduler_evaluation.txt)
- [QA evidence index for main ba2c4b6](https://github.com/harshitjain25/boomers-focusnflow/tree/qa/final-verification-evidence-ba2c4b6/evidence)
- [QA follow-up and verification](docs/final_qa_followup.md)

The earlier QA report records 278 unique automated passes and 90 of 94 interactive Android cases passing on `ba2c4b6`. It is historical evidence, not verification of later commits. The final merged build was verified separately on December 13; see the final submission section. The evidence-only branch is intentionally separate from the application history.

## Architecture and contributions

Flutter screens call narrowly scoped Dart services. Firebase Auth establishes identity, and Firestore/Storage rules enforce ownership and group membership. Private membership and chat data require appropriate server-backed authorization. The local Cloud Functions process session requests transactionally and use request/event identifiers for duplicate-action safety. Shared timer state is synchronized using Firestore.

Harshit: app foundation, authentication, profiles, scheduler design/evaluation, task planning, analytics/Remote Config/Crashlytics integrations and shared focus timer. Parsh: room discovery, course groups, chat, session scheduling, notification inbox/functions, image attachments and FCM diagnostic. Both developers review and test the application.

## Limitations

Room occupancy is simulated, not sensor data. Local and live Firebase workflows must be demonstrated separately. The release APK is intended for academic testing, not app store distribution. Large task sets are bounded by the search budget; the planner displays the best verified feasible result rather than claiming optimality. See the QA evidence and follow-up for remaining device checks.
