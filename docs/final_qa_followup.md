# Final QA follow-up

This candidate builds on the daily-study-limit commit `82dc0a3`. Historical QA was performed on `ba2c4b6` and is not automatically applicable to the candidate.

| Finding | Candidate change | Remaining acceptance |
| --- | --- | --- |
| BUG-001 | Off-UI-isolate schedule and sensitivity computation; incremental priority and peak-load scoring; skip search when the feasible seed demonstrably reaches all objectives | Verify responsiveness on final Android release device |
| BUG-002 | Non-blank trimmed profile or Auth name with Student fallback | Register without a name and verify the greeting |
| BUG-003 | Rebind membership and private streams after successful join/leave; retry control; keep server-confirmed access gating | Join, leave and rejoin using two actual accounts |
| BUG-004 | Debug-only network policy allowing loopback and Android emulator host; release unchanged | Verify local demo authentication on Android 16 |
| BUG-005 | Descriptive availability/class removal tooltips | Verify TalkBack/Android accessibility label |

Known scope boundaries are unchanged: local-only session and image workflows, separate FCM diagnostic, simulated room occupancy, private/debug-signed release APK. Google Sign-In, password reset, physical-device FCM and console checks require authorized test accounts and devices. Do not report unexecuted checks as passes.

## Official graduate presentation

The supplied Project 2 Curated Questions require the selected graduate topic pair and one individual lifecycle question per presenter, answered during a 20–25-minute recording with question IDs, live behavior, attributable implementation evidence and measured results. Suggested allocation:

- FOC-G1 (Harshit): compare personalized scheduling with the earliest-deadline baseline on feasible, conflicting and missing-constraint scenarios, incorporating peak workload and deadline risk; show limitations and reproducible results.
- FOC-G2 (Parsh): personally verify the optimizer's behavior under conflicting deadlines and a requested recovery break; difficulty and break settings are non-medical user estimates, not clinical judgments.
- GR-04 (Harshit): explain the evaluation data, metric justification, result, and overload or insufficient-history limitation.
- GR-07 (Parsh): show conflict-prevention or membership failure handling, observed emulator evidence, and what production behavior is not verified.

Rehearse with the final merged build. The 297-row QA matrix is a testing brief, not an official grade. Reconcile the supplied official rubric and submission instructions before claiming grading compliance.

## Candidate verification (December 13, 2026)

- Flutter 3.47.2 / Dart 3.13.2. Analyzer: no issues.
- Flutter suite: **237 passed, 0 failed** (231 existing tests plus six new regression tests). The tests cover blank greeting fallback, join/leave/rejoin with new private streams, cached membership denial, isolate computation with the daily limit, a 70-task search that still hits its search limit, and the exact single-day 70-task QA scenario.
- Single-day 70-task scenario: every one-minute task scheduled, peak 70 minutes, zero unscheduled tasks, no search-limit hit because the seed reaches the mathematical lower bound. Median **110,163 microseconds** across seven measured host-debug runs after a warm-up. Prior QA reported 10,068,968 microseconds on a different host/setup; this is not a controlled same-machine speedup or a device-release latency claim.
- Debug XML policy parsed and checked: cleartext default false, permitted addresses limited to localhost, 127.0.0.1 and 10.0.2.2; main Android manifest unchanged.
- Android debug APK build attempted but Gradle could not bind its local daemon socket (environment permission restriction). No connected Android device was available, so device acceptance, release APK build and Android 16 emulator sign-in remain unverified. Firebase rules and Functions were not changed; the historical backend results are not a fresh rerun.

No production deploy, billing upgrade, credential rotation, history rewrite, or signing change was performed. Final physical-device acceptance, Firebase service scope and the professor's exact upload checklist must be confirmed before claiming complete readiness.
