# Final regression screenshot index

45 new captures, 44 distinct new pixel hashes. Historical index has 150 distinct pixel hashes. Combined distinct screenshots: 194. Comparison uses SHA-256 of decoded RGB pixels.

| Screenshot | What it demonstrates |
|---|---|
| [REL-01_samsung_home](01_build_and_automated_tests/REL-01_samsung_home.png) | ADB installation succeeded; cold launch returned OK in 546 ms and opened the QA home. |
| [ACC-01_availability_label](02_daily_study_limit/ACC-01_availability_label.png) | Android accessibility tree included distinct descriptions for Saturday availability and Monday class time. |
| [LIM-01_choices](02_daily_study_limit/LIM-01_choices.png) | Selected No limit, 30 minutes, and 1, 2, 3, 4, 6 and 8 hours. |
| [LIM-02_restart](02_daily_study_limit/LIM-02_restart.png) | After force-stop and relaunch My Profile showed 30 minutes. |
| [LIM-03_three_days](02_daily_study_limit/LIM-03_three_days.png) | All four placed one 30-minute block per day at 15:00 on Dec 14, 15 and 16. |
| [LIM-04_capped_comparison](02_daily_study_limit/LIM-04_capped_comparison.png) | 20% longer yielded 0/3 scheduled. 20% shorter yielded 3/3 and 24-minute peak. |
| [EXP-01_deadline](03_scheduler_explainability/EXP-01_deadline.png) | All four showed Why this time for the Saturday 09:00–09:30 slot; deadline margin and daily workload matched the plan. |
| [EXP-02_slack_prerequisite](03_scheduler_explainability/EXP-02_slack_prerequisite.png) | All four showed Why this time for the Saturday 09:00–09:30 slot; deadline margin and daily workload matched the plan. |
| [EXP-03_bounded](03_scheduler_explainability/EXP-03_bounded.png) | All four showed Why this time for the Saturday 09:00–09:30 slot; deadline margin and daily workload matched the plan. |
| [PLAN-01_saved](04_saved_plans/PLAN-01_saved.png) | QA Outline and its 09:00–09:30 placement and explanation appeared in Saved plan. |
| [PLAN-02_restart](04_saved_plans/PLAN-02_restart.png) | Same name, time, generation timestamp and explanation after relaunch. |
| [PLAN-03_replaced](04_saved_plans/PLAN-03_replaced.png) | Renamed QA Outline Revised and saved another generated plan. New title appeared in Saved plan. |
| [PERF-01_70_completed](05_scheduler_performance/PERF-01_70_completed.png) | 70/70 scheduled. Result scrolled, saved and reopened. One release run displayed 1,259 microseconds. |
| [PERF-02_bounded_70_saved](05_scheduler_performance/PERF-02_bounded_70_saved.png) | 70/70 scheduled. Result scrolled, saved and reopened. One release run displayed 1,259 microseconds. |
| [PERF-03_device_runtime](05_scheduler_performance/PERF-03_device_runtime.png) | 70/70 scheduled. Result scrolled, saved and reopened. One release run displayed 1,259 microseconds. |
| [PERF-05_search_limit](05_scheduler_performance/PERF-05_search_limit.png) | With breaks, 64/70 scheduled and six unscheduled. Screen explicitly reported best result found after reaching search limit. |
| [GRP-01_member_before](06_group_rejoin/GRP-01_member_before.png) | Member joined, opened chat and timer, left, saw join-only UI, and rejoined without restarting. |
| [GRP-02_left](06_group_rejoin/GRP-02_left.png) | Member joined, opened chat and timer, left, saw join-only UI, and rejoined without restarting. |
| [GRP-03_rejoined](06_group_rejoin/GRP-03_rejoined.png) | Member joined, opened chat and timer, left, saw join-only UI, and rejoined without restarting. |
| [GRP-04_owner_received](06_group_rejoin/GRP-04_owner_received.png) | Samsung owner received QA-regression-rejoin-13 from rejoined emulator member. |
| [GRP-05_after_restart](06_group_rejoin/GRP-05_after_restart.png) | Member role and activities were present after emulator app restart. |
| [TMR-01_e_running](07_shared_timer/TMR-01_e_running.png) | Android 17 emulator member view. Owner/member sequential UI-tree reading after concurrent capture: 24:54 / 24:54. |
| [TMR-01_p_running](07_shared_timer/TMR-01_p_running.png) | Samsung owner view. Owner/member sequential UI-tree reading after concurrent capture: 24:54 / 24:54. |
| [TMR-02_e_paused](07_shared_timer/TMR-02_e_paused.png) | Android 17 emulator member view. Owner/member sequential UI-tree reading after concurrent capture: 24:50 / 24:50. |
| [TMR-02_p_paused](07_shared_timer/TMR-02_p_paused.png) | Samsung owner view. Owner/member sequential UI-tree reading after concurrent capture: 24:50 / 24:50. |
| [TMR-03_e_resumed](07_shared_timer/TMR-03_e_resumed.png) | Android 17 emulator member view. Owner/member sequential UI-tree reading after concurrent capture: 24:44 / 24:44. |
| [TMR-03_p_resumed](07_shared_timer/TMR-03_p_resumed.png) | Samsung owner view. Owner/member sequential UI-tree reading after concurrent capture: 24:44 / 24:44. |
| [TMR-04_e_reset](07_shared_timer/TMR-04_e_reset.png) | Android 17 emulator member view. Owner/member sequential UI-tree reading after concurrent capture: 25:00 / 25:00. |
| [TMR-04_p_reset](07_shared_timer/TMR-04_p_reset.png) | Samsung owner view. Owner/member sequential UI-tree reading after concurrent capture: 25:00 / 25:00. |
| [TMR-05_member_foreground](07_shared_timer/TMR-05_member_foreground.png) | Android 17 emulator member view. Reopened to running timer, observed reconnect prompt offline and synchronized status after reconnection. |
| [TMR-06_member_reconnect](07_shared_timer/TMR-06_member_reconnect.png) | Android 17 emulator member view. Reopened to running timer, observed reconnect prompt offline and synchronized status after reconnection. |
| [TMR-07_p_expiry](07_shared_timer/TMR-07_p_expiry.png) | Samsung owner view. The Samsung owner displayed 00:00 and Focus session complete at the end of the first expiry run. |
| [TMR-08_e_expiry](07_shared_timer/TMR-08_e_expiry.png) | Android 17 emulator member view. Both showed 00:00 and Focus session complete. |
| [TMR-08_p_expiry](07_shared_timer/TMR-08_p_expiry.png) | Samsung owner view. Both showed 00:00 and Focus session complete. |
| [ACC-02_both_labels](08_core_smoke_tests/ACC-02_both_labels.png) | Android accessibility tree included distinct descriptions for Saturday availability and Monday class time. |
| [HOME-02_fallback](08_core_smoke_tests/HOME-02_fallback.png) | Live registration displayed Hi, Student! on Samsung. Existing unnamed account also displayed fallback on emulator. |
| [HOME-03_new_registration](08_core_smoke_tests/HOME-03_new_registration.png) | Live registration displayed Hi, Student! on Samsung. Existing unnamed account also displayed fallback on emulator. |
| [ROOM-01_filter](08_core_smoke_tests/ROOM-01_filter.png) | Whiteboard reduced four rooms to two. Sample Room A was marked Stale. |
| [TASK-01_complete](08_core_smoke_tests/TASK-01_complete.png) | Opened Home, Planner, Rooms and Groups. Edited task deadline/title and verified completed checkbox after relaunch. |
| [A16-01_registered](09_firebase_verification/A16-01_registered.png) | Fictional account reached authenticated local demo after registration and fresh login. |
| [A16-02_reauthenticated](09_firebase_verification/A16-02_reauthenticated.png) | Fictional account reached authenticated local demo after registration and fresh login. |
| [LOCAL-01_inbox](09_firebase_verification/LOCAL-01_inbox.png) | Android opened the empty inbox. Local backend suite separately verified generated notifications. |
| [LOCAL-02_accepted](09_firebase_verification/LOCAL-02_accepted.png) | QA Regression Seminar was confirmed with one acceptance. |
| [LOCAL-03_overlap](09_firebase_verification/LOCAL-03_overlap.png) | Second request rejected with explicit conflict message. |
| [LOCAL-04_attachment](09_firebase_verification/LOCAL-04_attachment.png) | App sent the fictional PNG and rendered it in chat on Android 16. |

Timer readings in the log were read after the screenshot capture. The observations do not measure network latency.

PLAN-01 and PLAN-02 are independent captures before and after force-stop and relaunch. Their decoded pixels match exactly. Every other new capture has a distinct pixel hash.

