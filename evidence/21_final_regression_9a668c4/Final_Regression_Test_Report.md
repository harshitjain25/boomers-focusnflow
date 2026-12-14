# Final regression report

**NOT READY for final submission.** The tested release builds, installs and passes the exercised scheduler and collaboration regressions. The candidate still tracks a configured Firebase client key, contrary to the team’s publishing rule. The official checklist, AI disclosure and final presentation links require team review.

| Item | Result |
|---|---|
| Verified main | `9a668c46de89a7efb435c85e32d744ff613bbd07` |
| Date | December 13, 2026, America/New_York |
| Release environments | Samsung SM-S938U1 Android 17 and Android 17 emulator |
| Local demo environment | Separate Android 16 emulator and local Auth, Firestore, Storage and Functions |
| Build and automation | Pub get, analyze, Flutter test, release build all exited 0. Analyzer clean. Flutter 237/237. Local Firebase 73/73. |
| Release installation | Samsung install succeeded and cold launch reached home in 546 ms |
| New matrix | 52 entries. 28 passed Samsung or paired Samsung/emulator entries, 0 failed, 3 blocked, 1 not tested |
| New screenshots | 45 captures, 44 distinct |
| Historical round | ba2c4b6: 278 automated passes, including 200 Flutter; 90/94 interactive passes; 150 distinct screenshots; 297 acceptance entries |
| Combined evidence inventory | 194 distinct screenshots and 349 acceptance entries across both revisions |

Physical executed equals pass plus fail. A row counts toward physical results only when its environment is Samsung or the paired owner/member test. Emulator-only actions and automated assertions have separate entries. Repeated taps, shots, benchmark repetitions and historical tests do not add physical passes.

## Scheduler and device outcomes

Four algorithms each scheduled one 30-minute task on Dec 14, 15 and 16 at 15:00 under the 30-minute cap. The saved preference survived restart. Oversized work, sensitivity and history-adjusted estimates were covered in the automated suite. The release UI showed distinct explanations and deadline margins. The bounded plan’s names, times and explanations survived restart; replacing it displayed the revised title. [Daily limit](02_daily_study_limit/) · [Explanations](03_scheduler_explainability/) · [Saved plan](04_saved_plans/).

The 70-task Samsung plan covered 15:00–16:10, with zero overlaps and deadline violations. The app displayed 1,259 µs for one release run. The host benchmark median was 2,444 µs across seven measured runs. These measurements come from different environments. With 30-minute recovery intervals, two 10-minute gaps matched the saved explanations; the bounded result scheduled 64/70 and warned that it had reached its search limit. [Performance evidence](05_scheduler_performance/).

The member lost private activities on leave, rejoined without restart, opened chat and timer, and sent a message to the Samsung owner. Membership survived restart. Sampled owner/member readings matched at 24:54 running, 24:50 paused, 24:44 resumed, 25:00 reset and 00:00 expired. The emulator member recovered after backgrounding and losing connectivity. The group owner restored the 25-minute default. [Group evidence](06_group_rejoin/) · [Timer evidence](07_shared_timer/).

Live authentication, profile, Firestore chat/timer/saved plans, planner event logging and the visible planner tip were exercised. Local Android 16 registration and sign-in passed, as did image upload/view, session proposal/acceptance, overlap rejection and inbox navigation. Local backend tests verified notification generation. Console receipt, Remote Config source and physical FCM remain separate open checks. Existing Crashlytics evidence was retained without triggering another crash. [Core smoke](08_core_smoke_tests/) · [Firebase results](09_firebase_verification/).

## Submission review

The historical study retains earliest deadline, slack, prerequisite-aware and bounded comparisons on 23 scenarios with 92 records, including missing constraints, deadline completion, recovery, peak workload and search limits. Its runtime and daily-cap description belong to the historical revision. [Historic graduate evaluation](../20_final_documents/04_Graduate_Scheduler_Evaluation_Report.md).

The [official course checklist](https://codd.cs.gsu.edu/~lhenry23/mad/Projects/Project2/fa/v2/Additional_Requirements.html) was inaccessible from this environment. The final results remain local for human review. Review outstanding items in [manual checks and publication blocker](10_defects_and_limitations/observations.md). The existing [historical evidence branch](https://github.com/harshitjain25/boomers-focusnflow/tree/qa/final-verification-evidence-ba2c4b6) remains separate.

[Acceptance matrix](Final_Regression_Test_Matrix.csv) · [Screenshot index](Final_Regression_Evidence_Index.md) · [Private release identification](Final_Release_Verification.md).

## Submission handoff addendum — December 13, 2026

Two fresh cloud observations close CLOUD-01. The live project DebugView recorded the Samsung QA planner opening at 15:21:04 and plan generation at 15:21:07 Eastern. Published Remote Config template version 5 had planner_tips_enabled set to true without conditional overrides. [Console event receipt](09_firebase_verification/AN-03_console_receipt.md) · [Published template reading](09_firebase_verification/CONFIG-02_published_template.json).

The reviewed client key identifies the Firebase app/project, and the additional literal belongs to the fictional emulator configuration. The earlier publication finding is a team policy issue. It does not establish a leaked server credential or a need to rotate the key or rewrite history. Live API restrictions remain unverified. [Google’s guidance](https://firebase.google.com/docs/projects/api-keys).

The historical regression counts remain 310 automated and 28 executed physical/paired passes. The handoff updated an existing cloud matrix entry. The 52 current and 349 cumulative acceptance entries and the 45 current captures remain unchanged. Google Sign-In, mailbox recovery and targeted physical FCM still require their respective test prerequisites.
