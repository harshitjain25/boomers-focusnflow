# Final End-to-End Testing Report

FocusNFlow | Team Boomers | 11 December 2026 (America/New_York)
Tested main: `ba2c4b64cbb272f30ff76642f231fad7ac7834d4`

## Objectives and method

Verify the latest merged main, execute existing regression suites, inspect implementation boundaries, exercise Android user journeys, collect authentic screenshots and preserve source integrity.

Main ba2c4b6 (merge PR #27) was fetched and pulled in an isolated qa-main checkout. Final remote fetch still matched. All213 original tracked-file hashes matched the starting baseline, including five pre-existing generated-file modifications. The temporary build checkout has seven regenerated desktop plugin files; application code, tests, rules and configuration were not edited. No commit, push, merge or deployment was performed.

## Version transition and evidence provenance

Testing began on d3b31d8 (PR #26). Main advanced to ba2c4b6 (PR #27) during the run. The isolated checkout was pulled again; all 200 Flutter tests, all 73 Firebase tests, four supplemental security tests, analysis, debug/release builds and the 23-scenario benchmark were rerun. Only five planner/explanation/saved-plan/test files changed; unchanged collaboration evidence is explicitly carried forward from d3b31d8. Fresh final-main screenshots cover explanations, legacy saved-plan compatibility, save/restart, task editing, profile boundaries, room offline guidance, outsider access, 25-task and25-group lists, and small-screen layouts.

## Environment and devices

| Surface | Configuration |
| --- | --- |
| Host | Windows 11 Home 10.0.26300, 64-bit; Flutter 3.47.2; Dart 3.13.2; Java 21; Firebase CLI 15.34.2; Node 24.22.1; npm 11.19.1 |
| Device A | Samsung SM-S938U1, Android 17/API37, 1440x3120; exact main release and separate local-demo debug build |
| Device B | Android16/API36 medium-phone emulator for live release; Android17/API37 replacement emulator for local demo; 1080x2400 |
| Local backend | demo-focusnflow Auth9099 / Firestore8080 / Storage9199 / Functions emulator. Existing configs unchanged. Functions declare Node22 but emulator used host Node24.22.1. |

## Measured results

| Measure | Recorded result |
| --- | --- |
| Unique automated tests | 278 passed / 0 failed (200 Flutter + 73 existing Firebase + 5 supplemental) |
| Interactive Android cases | 94 executed: 90 passed, 4 failed; operated by Codex, human execution count 0 |
| Acceptance requirements | 297 rows: 9 BLOCKED, 272 PASS, 3 NOT IMPLEMENTED, 10 NOT TESTED, 3 FAIL. Passing rows are verified only within their stated scope. |
| Screenshot files | 150 distinct authentic captures; 16 retained context captures excluded as passing proof |
| Features inventoried | 14 user-facing feature areas; source presence is separate from acceptance verification |
| Issues | 4 confirmed functional/UI/accessibility defects + 1 measured performance risk; 6 scope/policy/documentation issues; no Critical issue identified |

## Feature-by-feature verification

| Feature area | Evidence-supported scope |
| --- | --- |
| Authentication | Live release registration/login/logout/persistence and negative validation; Google/mailbox round trips blocked. |
| Profile | Name, multiple courses, availability and breaks persisted; remaining time-entry boundary cases recorded in RTM. |
| Tasks | Creation, prerequisite, priority, completion/actual time, user isolation and persistence exercised. |
| EDF / Slack / Prerequisite / Bounded (4 areas) | All compared in UI; 23 structured scenarios x4 algorithms measured. Constraint differences documented. |
| Advanced planner | Sensitivity, insufficient history, completed-task exclusion, save/reopen/replace/restart exercised. |
| Room discovery | Simulated stale/unknown rooms/details observed; fresh cross-device occupancy mutation not established. |
| Course groups | Creation, discovery, join/leave/removal/revocation tested; join-route loading defect found. |
| Text and image chat | Live bidirectional/offline/soft-delete text; local image upload/download on Android17 pair. |
| Study sessions | Local proposal/accept/revision/conflict handling; production deployment is intentionally unavailable. |
| Notification inbox | Local recipient event, read state and verified session link; separate real FCM diagnostic delivery passed. |
| Shared timer | Live owner/member start/pause/resume/reset/expiry/restart/reconnection; sampled delta <=1 second. |

## Defects and limitations

High-priority: bounded-search performance risk on a large debug benchmark, Android16 local cleartext-auth failure, and tracked client-configuration values that conflict with the standing publishing policy. Medium: join/rejoin route can remain loading. Low: new-account greeting may be blank and the availability remove button lacks an accessible label.

The release builds and core live collaboration workflows work, but local-only session/storage/inbox features are not production deployment proof. Real FCM on physical vendor devices, an isolated Remote Config false toggle, original rubric compliance and remaining RTM cases are unresolved. No unexpected crash was observed during exercised paths; this is not exhaustive crash-free certification.

## Release and security

Release APK: 57,696,278 bytes, SHA256 8CA6441A533588B01941188663E8C5014985F9654483E0D33D1E26D0A98BE9EF. Installed and exercised on phone and emulator. Existing debug signing was retained; APK is local/private and ignored.

Security tests cover private profiles/tasks, rooms, groups, chat, timers, session requests, inboxes, saved plans and Storage access in local emulators. Live membership removal hid private group/chat content. Emulator results do not certify deployed production rule parity.

## Evidence interpretation

Screenshots retain original app state. Early wrong-foreground, pre-delivery and pre-acknowledgement captures were preserved and excluded from passing proof in the index. Console captures are read-only observations; the existing controlled crash event is not a new failure or proof tied to final main.

Machine logs determine unique automated counts. Benchmark repetitions, screenshots and linked requirement rows are not counted as new automated tests. Interactive cases are agent-operated Android tests; no human-run cases are claimed.

## Readiness verdict

NOT READY - FIXES REQUIRED. Resolve confirmed defects and publishing-policy concerns, finish the targeted acceptance checks, and reconcile the original rubric before submission sign-off. Strong automated results and substantial live device evidence support a credible demonstration with the documented boundaries.

![Live release: settled owner pause at 24:28.](../11_shared_focus_timer/owner_device/TIMER-015_owner_paused.png)

Live release: settled owner pause at 24:28.
