# Screenshot Evidence Index

FocusNFlow | Team Boomers | 11 December 2026 (America/New_York)
Tested main: `ba2c4b64cbb272f30ff76642f231fad7ac7834d4`

## How to interpret this index

150 distinct captures were retained (160 image files including lossless encoding copies). Read the Environment and Evidence classification columns in the CSV/JSON for each image. 16 captures are context only and must not be used as passing proof. Device PNGs are unaltered ADB captures. Console captures preserve the native browser screenshot; any lossless PNG conversion is identified separately.

Images have original-resolution source files, SHA256 hashes and linked test IDs in the CSV. Filename wording is not an assertion: early filenames that described an intended state are corrected by the context note. Historical console event provenance is explicit.

## 02 authentication

| Capture ID | Cases | Caption / caveat |
| --- | --- | --- |
| AUTH-001_release_signed_out | DEVICE-001, DEVICE-006 | release signed out |
| AUTH-002_empty_input_validation | DEVICE-002 | empty input validation |
| AUTH-003_registration_success | DEVICE-003 | registration success |
| AUTH-004_restart_persistence | DEVICE-004, DEVICE-005 | restart persistence |
| AUTH-005_emulator_account_b | DEVICE-003, DEVICE-006 | emulator account b |
| AUTH-006_invalid_email_validation | DEVICE-061 | invalid email validation |
| AUTH-007_incorrect_password_response | DEVICE-062 | incorrect password response |
| AUTH-008_duplicate_registration_rejected | DEVICE-063 | duplicate registration rejected |

## 03 user profile

| Capture ID | Cases | Caption / caveat |
| --- | --- | --- |
| PROFILE-001_profile_courses_contact | Context only, no separate execution assertion | Provisional automation text with encoded spaces; corrected final name shown in PROFILE-002. |
| PROFILE-002_availability_breaks_saved | DEVICE-007, DEVICE-008 | Profile values visible while save was in progress; persistence is established by BUILD-002 and later profile evidence. |
| PROFILE-003_overlapping_availability_rejected | DEVICE-064 | overlapping availability rejected |
| PROFILE-004_class_overlaps_availability | DEVICE-065 | class overlaps availability |
| PROFILE-005_before_class_removal | DEVICE-065 | before class removal |
| PROFILE-006_class_removed_contact_off | DEVICE-065, DEVICE-067 | class removed contact off |
| PROFILE-007_end_before_start_rejected_ba2c4b6 | DEVICE-086 | end before start rejected ba2c4b6 |
| PROFILE-008_before_availability_remove_ba2c4b6 | DEVICE-085, DEVICE-094 | before availability remove ba2c4b6 |
| PROFILE-009_availability_restored_ba2c4b6 | DEVICE-085 | availability restored ba2c4b6 |

## 04 study task management

| Capture ID | Cases | Caption / caveat |
| --- | --- | --- |
| TASK-001_required_input_validation | DEVICE-010 | required input validation |
| TASK-002_task_created | DEVICE-011 | task created |
| TASK-003_priority_difficulty_prerequisite | DEVICE-012 | priority difficulty prerequisite |
| TASK-004_account_b_isolation | Context only, no separate execution assertion | Loading indicator visible; use final-main TASK-007 for settled account isolation. |
| TASK-005_actual_duration_completion | DEVICE-014 | actual duration completion |
| TASK-006_edit_and_mark_incomplete_ba2c4b6 | DEVICE-072 | edit and mark incomplete ba2c4b6 |
| TASK-007_account_b_settled_isolation_ba2c4b6 | DEVICE-013 | account b settled isolation ba2c4b6 |

## 05 scheduling algorithms

| Capture ID | Cases | Caption / caveat |
| --- | --- | --- |
| SCHED-002_prerequisites_and_bounded_breaks | DEVICE-016 | prerequisites and bounded breaks |
| SCHED-001_edf_and_slack_comparison | DEVICE-016 | edf and slack comparison |

## 06 advanced planner

| Capture ID | Cases | Caption / caveat |
| --- | --- | --- |
| ADV-009_course_recommendation_navigation_ba2c4b6 | DEVICE-087 | course recommendation navigation ba2c4b6 |
| EXPLAIN-001_edf_slack_ba2c4b6 | DEVICE-070 | edf slack ba2c4b6 |
| EXPLAIN-002_prerequisites_complete_ba2c4b6 | DEVICE-070 | prerequisites complete ba2c4b6 |
| EXPLAIN-003_bounded_priority_ba2c4b6 | DEVICE-070 | bounded priority ba2c4b6 |
| EXPLAIN-004_prerequisite_and_break_ba2c4b6 | DEVICE-073 | prerequisite and break ba2c4b6 |
| ADV-004_insufficient_history_completed_excluded | Context only, no separate execution assertion | Captured during modal transition; use settled final-main ADV-008 for history guidance. |
| ADV-008_settled_limited_history_ba2c4b6 | DEVICE-014, DEVICE-018 | settled limited history ba2c4b6 |
| PLANNER-006_class_blocks_all_availability | DEVICE-066 | class blocks all availability |
| PLANNER-007_no_availability_guidance_ba2c4b6 | DEVICE-085 | no availability guidance ba2c4b6 |
| ADV-003_saved_plan_reopened | DEVICE-019 | saved plan reopened |
| ADV-005_replaced_plan_restart_persistence | DEVICE-009, DEVICE-015 | replaced plan restart persistence |
| ADV-006_legacy_snapshot_opens_ba2c4b6 | DEVICE-069 | legacy snapshot opens ba2c4b6 |
| ADV-007_explanation_persisted_restart_ba2c4b6 | DEVICE-071 | explanation persisted restart ba2c4b6 |
| ADV-001_sensitivity_upper | DEVICE-017 | sensitivity upper |
| ADV-002_all_sensitivity_scenarios | DEVICE-017 | all sensitivity scenarios |

## 07 room discovery

| Capture ID | Cases | Caption / caveat |
| --- | --- | --- |
| ROOM-001_emulator_simulated_stale_occupancy | Context only, no separate execution assertion | Wrong foreground during first-boot emulator setup; retained but excluded from room verification. |
| ROOM-002_room_details_and_unknown | Context only, no separate execution assertion | Wrong foreground during first-boot emulator setup; retained but excluded from room verification. |
| ROOM-003_verified_simulated_stale_list | DEVICE-021, DEVICE-022 | verified simulated stale list |
| ROOM-004_verified_room_details | DEVICE-021 | verified room details |
| ROOM-005_unknown_occupancy | DEVICE-022 | unknown occupancy |
| ROOM-006_capacity_amenity_filter_ba2c4b6 | DEVICE-076 | capacity amenity filter ba2c4b6 |
| ROOM-007_filter_reset_ba2c4b6 | DEVICE-076 | filter reset ba2c4b6 |
| ROOM-008_offline_cached_unverified_ba2c4b6 | DEVICE-090 | offline cached unverified ba2c4b6 |
| ROOM-009_public_reservation_url_handoff | DEVICE-091 | public reservation url handoff |

## 08 course groups

| Capture ID | Cases | Caption / caveat |
| --- | --- | --- |
| GROUP-001_creation_validation | DEVICE-023 | creation validation |
| GROUP-002_nonmember_public_details | DEVICE-024 | nonmember public details |
| GROUP-003_member_joined | DEVICE-025 | member joined |
| GROUP-004_owner_membership_updated | DEVICE-025 | owner membership updated |
| GROUP-005_private_details_revoked | DEVICE-026 | private details revoked |
| GROUP-006_left_group | DEVICE-027 | left group |
| GROUP-007_reopen_recovers_private_view | DEVICE-028 | reopen recovers private view |
| GROUP-008_course_filter_persisted_group_ba2c4b6 | DEVICE-087, DEVICE-088 | course filter persisted group ba2c4b6 |
| GROUP-010_qa_c_outsider_private_timer_gated | DEVICE-092 | qa c outsider private timer gated |

## 09 group chat

| Capture ID | Cases | Caption / caveat |
| --- | --- | --- |
| ATTACH-001_local_image_preview | DEVICE-048 | local image preview |
| ATTACH-002_upload_sent | DEVICE-048 | upload sent |
| ATTACH-003_downloaded_image_view | DEVICE-049 | downloaded image view |
| ATTACH-004_member_download_view | DEVICE-054, DEVICE-055 | member download view |
| CHAT-001_owner_message_sent | DEVICE-029 | owner message sent |
| CHAT-002_member_received | Context only, no separate execution assertion | Captured before receipt; does not establish delivery. |
| CHAT-003_member_received_verified | DEVICE-029 | member received verified |
| CHAT-004_owner_received_member_reply | DEVICE-029 | owner received member reply |
| CHAT-005_offline_pending | DEVICE-030 | offline pending |
| CHAT-006_reconnected_message_sent | DEVICE-030 | reconnected message sent |
| CHAT-007_owner_received_offline_message | DEVICE-030 | owner received offline message |
| CHAT-008_owner_deleted_placeholder | DEVICE-031 | owner deleted placeholder |
| CHAT-009_member_deleted_placeholder | DEVICE-031 | member deleted placeholder |
| CHAT-010_history_after_final_main_restart | DEVICE-088 | history after final main restart |

## 10 study sessions

| Capture ID | Cases | Caption / caveat |
| --- | --- | --- |
| SESSION-001_local_proposed | DEVICE-044 | local proposed |
| SESSION-001_local_sessions_empty | Context only, no separate execution assertion | local sessions empty |
| SESSION-002_local_accepted | Context only, no separate execution assertion | PRIVATE original: unrelated phone notification banner visible; retained and ignored locally, excluded from distributable evidence. Use SESSION-004 for acceptance proof. |
| SESSION-003_revision_resets_acceptance | DEVICE-046 | revision resets acceptance |
| SESSION-004_member_accepted_version2 | DEVICE-045, DEVICE-054 | member accepted version2 |
| SESSION-005_overlap_acceptance_rejected | DEVICE-060 | overlap acceptance rejected |

## 11 shared focus timer

| Capture ID | Cases | Caption / caveat |
| --- | --- | --- |
| TIMER-001_member_initial | DEVICE-032 | member initial |
| TIMER-002_member_running | Context only, no separate execution assertion | Pre-acknowledgement idle/control-busy capture; not running-state proof. |
| TIMER-003_member_paused | Context only, no separate execution assertion | Pre-acknowledgement running/control-busy capture; not paused-state proof. |
| TIMER-004_member_resumed | Context only, no separate execution assertion | member resumed |
| TIMER-005_member_running | Context only, no separate execution assertion | member running |
| TIMER-006_member_background_reopened | DEVICE-038 | member background reopened |
| TIMER-007_member_reset | Context only, no separate execution assertion | member reset |
| TIMER-011_member_reconnected | DEVICE-040 | member reconnected |
| TIMER-012_member_expired | DEVICE-041 | member expired |
| TIMER-014_member_running | DEVICE-033, DEVICE-037 | member running |
| TIMER-015_member_paused | DEVICE-034, DEVICE-037 | member paused |
| TIMER-016_member_resumed | DEVICE-035 | member resumed |
| TIMER-018_member_app_restarted | DEVICE-039 | member app restarted |
| TIMER-019_member_reset | DEVICE-036 | member reset |
| TIMER-001_owner_initial | DEVICE-032 | owner initial |
| TIMER-002_owner_running | Context only, no separate execution assertion | Pre-acknowledgement idle/control-busy capture; not running-state proof. |
| TIMER-003_owner_paused | Context only, no separate execution assertion | Pre-acknowledgement running/control-busy capture; not paused-state proof. |
| TIMER-004_owner_resumed | Context only, no separate execution assertion | owner resumed |
| TIMER-005_owner_running | Context only, no separate execution assertion | owner running |
| TIMER-006_owner_background_reopened | DEVICE-038 | owner background reopened |
| TIMER-007_owner_reset | Context only, no separate execution assertion | owner reset |
| TIMER-008_invalid_duration_rejected | DEVICE-042 | invalid duration rejected |
| TIMER-009_owner_one_minute_running | DEVICE-041 | owner one minute running |
| TIMER-011_owner_reconnected | DEVICE-040 | owner reconnected |
| TIMER-012_owner_expired | DEVICE-041 | owner expired |
| TIMER-014_owner_running | DEVICE-033 | owner running |
| TIMER-015_owner_paused | DEVICE-034 | owner paused |
| TIMER-016_owner_resumed | DEVICE-035 | owner resumed |
| TIMER-018_owner_app_restarted | DEVICE-039 | owner app restarted |
| TIMER-019_owner_reset | DEVICE-036 | owner reset |

## 12 firebase

| Capture ID | Cases | Caption / caveat |
| --- | --- | --- |
| ANALYTICS-001_planner_debug_events_triggered | Context only, no separate execution assertion | planner debug events triggered |
| ANALYTICS-002_console_debugview_observed | Context only, no separate execution assertion | Transient Windows layout overlay; use clean ANALYTICS-003. |
| ANALYTICS-003_console_debugview_clean | DEVICE-053 | console debugview clean |
| ANALYTICS-004_final_debugview_observation | Context only, no separate execution assertion | Earlier observation without the explicit final-main trigger window. Use ANALYTICS-005 and final_event_console_correlation.json for fresh delivery. |
| ANALYTICS-005_fresh_final_main_events_correlated | DEVICE-053, DEVICE-084 | fresh final main events correlated |
| ANALYTICS-006_plan_generated_parameters | DEVICE-053 | plan generated parameters |
| ANALYTICS-007_planner_opened_console | Context only, no separate execution assertion | planner opened console |
| FCM-001_diagnostic_unregistered | DEVICE-077 | diagnostic unregistered |
| FCM-002_permission_denied_handled | DEVICE-077 | permission denied handled |
| FCM-003_authorized_registered_private_id_offscreen | DEVICE-077, DEVICE-078 | authorized registered private id offscreen |
| FCM-004_real_foreground_invalid_payload_rejected | DEVICE-080 | real foreground invalid payload rejected |
| FCM-005_valid_foreground_received | DEVICE-079 | valid foreground received |
| FCM-006_duplicate_ignored | DEVICE-081 | duplicate ignored |
| FCM-007_background_notification_received | DEVICE-082 | background notification received |
| FCM-008_background_tap_opened_handler | DEVICE-082 | background tap opened handler |
| FCM-009_terminated_notification_received | DEVICE-083 | terminated notification received |
| FCM-010_killed_process_tap_callback_observed | DEVICE-083 | killed process tap callback observed |
| FCM-011_terminated_state_opened_full_resolution | DEVICE-083 | terminated state opened full resolution |
| CRASH-001_existing_controlled_test_event | DEVICE-052 | existing controlled test event |
| CRASH-002_dedicated_debug_confirmation | Context only, no separate execution assertion | Prepared debug confirmation only. User selected existing crash evidence; confirmation canceled and release restored. No new crash triggered. |
| FBASE-001_console_overview_spark | DEVICE-050 | console overview spark |
| CONFIG-001_live_planner_tips_true | Context only, no separate execution assertion | Console landing page; target parameter not visible. |
| CONFIG-002_parameter_true_version_5 | DEVICE-051 | parameter true version 5 |

## 13 notifications

| Capture ID | Cases | Caption / caveat |
| --- | --- | --- |
| INBOX-001_actor_has_no_self_notifications | DEVICE-047 | actor has no self notifications |
| INBOX-002_owner_received_member_acceptance | DEVICE-057 | owner received member acceptance |
| INBOX-003_marked_read | DEVICE-058 | marked read |
| INBOX-004_membership_verified_session_link | DEVICE-059 | membership verified session link |

## 14 security testing

| Capture ID | Cases | Caption / caveat |
| --- | --- | --- |
| SEC-001_chat_access_revoked | DEVICE-026 | chat access revoked |

## 15 offline and reconnection

| Capture ID | Cases | Caption / caveat |
| --- | --- | --- |
| TIMER-010_member_offline | DEVICE-040 | member offline |

## 16 ui and usability

| Capture ID | Cases | Caption / caveat |
| --- | --- | --- |
| UI-001_small_screen_auth_ba2c4b6 | DEVICE-074 | small screen auth ba2c4b6 |
| UI-002_small_screen_home_ba2c4b6 | DEVICE-074 | small screen home ba2c4b6 |
| UI-003_landscape_home_ba2c4b6 | DEVICE-075 | landscape home ba2c4b6 |
| UI-004_long_task_list_top_ba2c4b6 | DEVICE-089 | long task list top ba2c4b6 |
| UI-005_long_task_list_bottom_ba2c4b6 | DEVICE-089 | long task list bottom ba2c4b6 |
| UI-006_long_group_list_top_ba2c4b6 | DEVICE-093 | long group list top ba2c4b6 |
| UI-007_long_group_list_bottom_ba2c4b6 | DEVICE-093 | long group list bottom ba2c4b6 |

## 17 bug evidence

| Capture ID | Cases | Caption / caveat |
| --- | --- | --- |
| BUG-002_final_main_blank_greeting | DEVICE-005 | final main blank greeting |
| BUG-003_rejoined_group_stalled | DEVICE-028 | rejoined group stalled |
| BUG-004_android16_local_auth_cleartext_blocked | DEVICE-043 | android16 local auth cleartext blocked |

## 18 release build

| Capture ID | Cases | Caption / caveat |
| --- | --- | --- |
| BUILD-001_release_restored_profile_persisted | Context only, no separate execution assertion | release restored profile persisted |
| BUILD-002_ba2c4b6_release_installed | DEVICE-007, DEVICE-068 | ba2c4b6 release installed |

## Missing capture coverage

Folders without separate images link to existing primary captures in their README. Algorithm boundaries are primarily machine-measured. Fresh occupancy, physical-vendor FCM behavior and false Remote Config remain unverified. User selected existing controlled Crashlytics evidence; no new crash was triggered. All three final-main Analytics events were freshly correlated.

CSV and JSON record paths and hashes. The Markdown appendix links distributable images; the original capture containing an unrelated phone notification remains ignored/private.

- [AUTH-001_release_signed_out](../02_authentication/AUTH-001_release_signed_out.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [AUTH-002_empty_input_validation](../02_authentication/AUTH-002_empty_input_validation.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [AUTH-003_registration_success](../02_authentication/AUTH-003_registration_success.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [AUTH-004_restart_persistence](../02_authentication/AUTH-004_restart_persistence.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [AUTH-005_emulator_account_b](../02_authentication/AUTH-005_emulator_account_b.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [AUTH-006_invalid_email_validation](../02_authentication/AUTH-006_invalid_email_validation.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [AUTH-007_incorrect_password_response](../02_authentication/AUTH-007_incorrect_password_response.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [AUTH-008_duplicate_registration_rejected](../02_authentication/AUTH-008_duplicate_registration_rejected.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [PROFILE-001_profile_courses_contact](../03_user_profile/PROFILE-001_profile_courses_contact.png) - Retained context - excluded as passing proof. Provisional automation text with encoded spaces; corrected final name shown in PROFILE-002.
- [PROFILE-002_availability_breaks_saved](../03_user_profile/PROFILE-002_availability_breaks_saved.png) - Retained context - excluded as passing proof. Profile values visible while save was in progress; persistence is established by BUILD-002 and later profile evidence.
- [PROFILE-003_overlapping_availability_rejected](../03_user_profile/PROFILE-003_overlapping_availability_rejected.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [PROFILE-004_class_overlaps_availability](../03_user_profile/PROFILE-004_class_overlaps_availability.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [PROFILE-005_before_class_removal](../03_user_profile/PROFILE-005_before_class_removal.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [PROFILE-006_class_removed_contact_off](../03_user_profile/PROFILE-006_class_removed_contact_off.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [PROFILE-007_end_before_start_rejected_ba2c4b6](../03_user_profile/PROFILE-007_end_before_start_rejected_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [PROFILE-008_before_availability_remove_ba2c4b6](../03_user_profile/PROFILE-008_before_availability_remove_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [PROFILE-009_availability_restored_ba2c4b6](../03_user_profile/PROFILE-009_availability_restored_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TASK-001_required_input_validation](../04_study_task_management/TASK-001_required_input_validation.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TASK-002_task_created](../04_study_task_management/TASK-002_task_created.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TASK-003_priority_difficulty_prerequisite](../04_study_task_management/TASK-003_priority_difficulty_prerequisite.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TASK-004_account_b_isolation](../04_study_task_management/TASK-004_account_b_isolation.png) - Retained context - excluded as passing proof. Loading indicator visible; use final-main TASK-007 for settled account isolation.
- [TASK-005_actual_duration_completion](../04_study_task_management/TASK-005_actual_duration_completion.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TASK-006_edit_and_mark_incomplete_ba2c4b6](../04_study_task_management/TASK-006_edit_and_mark_incomplete_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TASK-007_account_b_settled_isolation_ba2c4b6](../04_study_task_management/TASK-007_account_b_settled_isolation_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [SCHED-002_prerequisites_and_bounded_breaks](../05_scheduling_algorithms/bounded_search/SCHED-002_prerequisites_and_bounded_breaks.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [SCHED-001_edf_and_slack_comparison](../05_scheduling_algorithms/earliest_deadline/SCHED-001_edf_and_slack_comparison.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ADV-009_course_recommendation_navigation_ba2c4b6](../06_advanced_planner/ADV-009_course_recommendation_navigation_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [EXPLAIN-001_edf_slack_ba2c4b6](../06_advanced_planner/explainability/EXPLAIN-001_edf_slack_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [EXPLAIN-002_prerequisites_complete_ba2c4b6](../06_advanced_planner/explainability/EXPLAIN-002_prerequisites_complete_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [EXPLAIN-003_bounded_priority_ba2c4b6](../06_advanced_planner/explainability/EXPLAIN-003_bounded_priority_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [EXPLAIN-004_prerequisite_and_break_ba2c4b6](../06_advanced_planner/explainability/EXPLAIN-004_prerequisite_and_break_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ADV-004_insufficient_history_completed_excluded](../06_advanced_planner/history_adjustment/ADV-004_insufficient_history_completed_excluded.png) - Retained context - excluded as passing proof. Captured during modal transition; use settled final-main ADV-008 for history guidance.
- [ADV-008_settled_limited_history_ba2c4b6](../06_advanced_planner/history_adjustment/ADV-008_settled_limited_history_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [PLANNER-006_class_blocks_all_availability](../06_advanced_planner/PLANNER-006_class_blocks_all_availability.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [PLANNER-007_no_availability_guidance_ba2c4b6](../06_advanced_planner/PLANNER-007_no_availability_guidance_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ADV-003_saved_plan_reopened](../06_advanced_planner/saved_plans/ADV-003_saved_plan_reopened.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ADV-005_replaced_plan_restart_persistence](../06_advanced_planner/saved_plans/ADV-005_replaced_plan_restart_persistence.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ADV-006_legacy_snapshot_opens_ba2c4b6](../06_advanced_planner/saved_plans/ADV-006_legacy_snapshot_opens_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ADV-007_explanation_persisted_restart_ba2c4b6](../06_advanced_planner/saved_plans/ADV-007_explanation_persisted_restart_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ADV-001_sensitivity_upper](../06_advanced_planner/sensitivity_analysis/ADV-001_sensitivity_upper.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ADV-002_all_sensitivity_scenarios](../06_advanced_planner/sensitivity_analysis/ADV-002_all_sensitivity_scenarios.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ROOM-001_emulator_simulated_stale_occupancy](../07_room_discovery/ROOM-001_emulator_simulated_stale_occupancy.png) - Retained context - excluded as passing proof. Wrong foreground during first-boot emulator setup; retained but excluded from room verification.
- [ROOM-002_room_details_and_unknown](../07_room_discovery/ROOM-002_room_details_and_unknown.png) - Retained context - excluded as passing proof. Wrong foreground during first-boot emulator setup; retained but excluded from room verification.
- [ROOM-003_verified_simulated_stale_list](../07_room_discovery/ROOM-003_verified_simulated_stale_list.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ROOM-004_verified_room_details](../07_room_discovery/ROOM-004_verified_room_details.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ROOM-005_unknown_occupancy](../07_room_discovery/ROOM-005_unknown_occupancy.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ROOM-006_capacity_amenity_filter_ba2c4b6](../07_room_discovery/ROOM-006_capacity_amenity_filter_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ROOM-007_filter_reset_ba2c4b6](../07_room_discovery/ROOM-007_filter_reset_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ROOM-008_offline_cached_unverified_ba2c4b6](../07_room_discovery/ROOM-008_offline_cached_unverified_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ROOM-009_public_reservation_url_handoff](../07_room_discovery/ROOM-009_public_reservation_url_handoff.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [GROUP-001_creation_validation](../08_course_groups/GROUP-001_creation_validation.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [GROUP-002_nonmember_public_details](../08_course_groups/GROUP-002_nonmember_public_details.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [GROUP-003_member_joined](../08_course_groups/GROUP-003_member_joined.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [GROUP-004_owner_membership_updated](../08_course_groups/GROUP-004_owner_membership_updated.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [GROUP-005_private_details_revoked](../08_course_groups/GROUP-005_private_details_revoked.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [GROUP-006_left_group](../08_course_groups/GROUP-006_left_group.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [GROUP-007_reopen_recovers_private_view](../08_course_groups/GROUP-007_reopen_recovers_private_view.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [GROUP-008_course_filter_persisted_group_ba2c4b6](../08_course_groups/GROUP-008_course_filter_persisted_group_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [GROUP-010_qa_c_outsider_private_timer_gated](../08_course_groups/GROUP-010_qa_c_outsider_private_timer_gated.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ATTACH-001_local_image_preview](../09_group_chat/ATTACH-001_local_image_preview.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ATTACH-002_upload_sent](../09_group_chat/attachments/ATTACH-002_upload_sent.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ATTACH-003_downloaded_image_view](../09_group_chat/attachments/ATTACH-003_downloaded_image_view.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ATTACH-004_member_download_view](../09_group_chat/attachments/ATTACH-004_member_download_view.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [CHAT-001_owner_message_sent](../09_group_chat/CHAT-001_owner_message_sent.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [CHAT-002_member_received](../09_group_chat/CHAT-002_member_received.png) - Retained context - excluded as passing proof. Captured before receipt; does not establish delivery.
- [CHAT-003_member_received_verified](../09_group_chat/CHAT-003_member_received_verified.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [CHAT-004_owner_received_member_reply](../09_group_chat/CHAT-004_owner_received_member_reply.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [CHAT-005_offline_pending](../09_group_chat/CHAT-005_offline_pending.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [CHAT-006_reconnected_message_sent](../09_group_chat/CHAT-006_reconnected_message_sent.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [CHAT-007_owner_received_offline_message](../09_group_chat/CHAT-007_owner_received_offline_message.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [CHAT-008_owner_deleted_placeholder](../09_group_chat/CHAT-008_owner_deleted_placeholder.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [CHAT-009_member_deleted_placeholder](../09_group_chat/CHAT-009_member_deleted_placeholder.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [CHAT-010_history_after_final_main_restart](../09_group_chat/CHAT-010_history_after_final_main_restart.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [SESSION-001_local_proposed](../10_study_sessions/SESSION-001_local_proposed.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [SESSION-001_local_sessions_empty](../10_study_sessions/SESSION-001_local_sessions_empty.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- SESSION-002_local_accepted - PRIVATE retained original, excluded from submission.
- [SESSION-003_revision_resets_acceptance](../10_study_sessions/SESSION-003_revision_resets_acceptance.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [SESSION-004_member_accepted_version2](../10_study_sessions/SESSION-004_member_accepted_version2.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [SESSION-005_overlap_acceptance_rejected](../10_study_sessions/SESSION-005_overlap_acceptance_rejected.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-001_member_initial](../11_shared_focus_timer/member_device/TIMER-001_member_initial.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-002_member_running](../11_shared_focus_timer/member_device/TIMER-002_member_running.png) - Retained context - excluded as passing proof. Pre-acknowledgement idle/control-busy capture; not running-state proof.
- [TIMER-003_member_paused](../11_shared_focus_timer/member_device/TIMER-003_member_paused.png) - Retained context - excluded as passing proof. Pre-acknowledgement running/control-busy capture; not paused-state proof.
- [TIMER-004_member_resumed](../11_shared_focus_timer/member_device/TIMER-004_member_resumed.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-005_member_running](../11_shared_focus_timer/member_device/TIMER-005_member_running.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-006_member_background_reopened](../11_shared_focus_timer/member_device/TIMER-006_member_background_reopened.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-007_member_reset](../11_shared_focus_timer/member_device/TIMER-007_member_reset.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-011_member_reconnected](../11_shared_focus_timer/member_device/TIMER-011_member_reconnected.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-012_member_expired](../11_shared_focus_timer/member_device/TIMER-012_member_expired.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-014_member_running](../11_shared_focus_timer/member_device/TIMER-014_member_running.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-015_member_paused](../11_shared_focus_timer/member_device/TIMER-015_member_paused.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-016_member_resumed](../11_shared_focus_timer/member_device/TIMER-016_member_resumed.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-018_member_app_restarted](../11_shared_focus_timer/member_device/TIMER-018_member_app_restarted.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-019_member_reset](../11_shared_focus_timer/member_device/TIMER-019_member_reset.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-001_owner_initial](../11_shared_focus_timer/owner_device/TIMER-001_owner_initial.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-002_owner_running](../11_shared_focus_timer/owner_device/TIMER-002_owner_running.png) - Retained context - excluded as passing proof. Pre-acknowledgement idle/control-busy capture; not running-state proof.
- [TIMER-003_owner_paused](../11_shared_focus_timer/owner_device/TIMER-003_owner_paused.png) - Retained context - excluded as passing proof. Pre-acknowledgement running/control-busy capture; not paused-state proof.
- [TIMER-004_owner_resumed](../11_shared_focus_timer/owner_device/TIMER-004_owner_resumed.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-005_owner_running](../11_shared_focus_timer/owner_device/TIMER-005_owner_running.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-006_owner_background_reopened](../11_shared_focus_timer/owner_device/TIMER-006_owner_background_reopened.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-007_owner_reset](../11_shared_focus_timer/owner_device/TIMER-007_owner_reset.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-008_invalid_duration_rejected](../11_shared_focus_timer/owner_device/TIMER-008_invalid_duration_rejected.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-009_owner_one_minute_running](../11_shared_focus_timer/owner_device/TIMER-009_owner_one_minute_running.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-011_owner_reconnected](../11_shared_focus_timer/owner_device/TIMER-011_owner_reconnected.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-012_owner_expired](../11_shared_focus_timer/owner_device/TIMER-012_owner_expired.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-014_owner_running](../11_shared_focus_timer/owner_device/TIMER-014_owner_running.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-015_owner_paused](../11_shared_focus_timer/owner_device/TIMER-015_owner_paused.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-016_owner_resumed](../11_shared_focus_timer/owner_device/TIMER-016_owner_resumed.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-018_owner_app_restarted](../11_shared_focus_timer/owner_device/TIMER-018_owner_app_restarted.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-019_owner_reset](../11_shared_focus_timer/owner_device/TIMER-019_owner_reset.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ANALYTICS-001_planner_debug_events_triggered](../12_firebase/analytics/ANALYTICS-001_planner_debug_events_triggered.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ANALYTICS-002_console_debugview_observed](../12_firebase/analytics/ANALYTICS-002_console_debugview_observed.png) - Retained context - excluded as passing proof. Transient Windows layout overlay; use clean ANALYTICS-003.
- [ANALYTICS-002_console_debugview_observed_lossless_png](../12_firebase/analytics/ANALYTICS-002_console_debugview_observed_lossless_png.png) - Retained context - excluded as passing proof. Transient Windows layout overlay; use clean ANALYTICS-003. Lossless PNG encoding of 12_firebase/analytics/ANALYTICS-002_console_debugview_observed.png; identical decoded pixels, not another capture.
- [ANALYTICS-003_console_debugview_clean](../12_firebase/analytics/ANALYTICS-003_console_debugview_clean.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ANALYTICS-003_console_debugview_clean_lossless_png](../12_firebase/analytics/ANALYTICS-003_console_debugview_clean_lossless_png.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition. Lossless PNG encoding of 12_firebase/analytics/ANALYTICS-003_console_debugview_clean.png; identical decoded pixels, not another capture.
- [ANALYTICS-004_final_debugview_observation](../12_firebase/analytics/ANALYTICS-004_final_debugview_observation.jpg) - Retained context - excluded as passing proof. Earlier observation without the explicit final-main trigger window. Use ANALYTICS-005 and final_event_console_correlation.json for fresh delivery.
- [ANALYTICS-004_final_debugview_observation_lossless_png](../12_firebase/analytics/ANALYTICS-004_final_debugview_observation_lossless_png.png) - Retained context - excluded as passing proof. Earlier observation without the explicit final-main trigger window. Use ANALYTICS-005 and final_event_console_correlation.json for fresh delivery. Lossless PNG encoding of 12_firebase/analytics/ANALYTICS-004_final_debugview_observation.jpg; identical decoded pixels, not another capture.
- [ANALYTICS-005_fresh_final_main_events_correlated](../12_firebase/analytics/ANALYTICS-005_fresh_final_main_events_correlated.jpg) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ANALYTICS-005_fresh_final_main_events_correlated_lossless_png](../12_firebase/analytics/ANALYTICS-005_fresh_final_main_events_correlated_lossless_png.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition. Lossless PNG encoding of 12_firebase/analytics/ANALYTICS-005_fresh_final_main_events_correlated.jpg; identical decoded pixels, not another capture.
- [ANALYTICS-006_plan_generated_parameters](../12_firebase/analytics/ANALYTICS-006_plan_generated_parameters.jpg) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ANALYTICS-006_plan_generated_parameters_lossless_png](../12_firebase/analytics/ANALYTICS-006_plan_generated_parameters_lossless_png.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition. Lossless PNG encoding of 12_firebase/analytics/ANALYTICS-006_plan_generated_parameters.jpg; identical decoded pixels, not another capture.
- [ANALYTICS-007_planner_opened_console](../12_firebase/analytics/ANALYTICS-007_planner_opened_console.jpg) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [ANALYTICS-007_planner_opened_console_lossless_png](../12_firebase/analytics/ANALYTICS-007_planner_opened_console_lossless_png.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition. Lossless PNG encoding of 12_firebase/analytics/ANALYTICS-007_planner_opened_console.jpg; identical decoded pixels, not another capture.
- [FCM-001_diagnostic_unregistered](../12_firebase/cloud_messaging/FCM-001_diagnostic_unregistered.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [FCM-002_permission_denied_handled](../12_firebase/cloud_messaging/FCM-002_permission_denied_handled.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [FCM-003_authorized_registered_private_id_offscreen](../12_firebase/cloud_messaging/FCM-003_authorized_registered_private_id_offscreen.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [FCM-004_real_foreground_invalid_payload_rejected](../12_firebase/cloud_messaging/FCM-004_real_foreground_invalid_payload_rejected.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [FCM-005_valid_foreground_received](../12_firebase/cloud_messaging/FCM-005_valid_foreground_received.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [FCM-006_duplicate_ignored](../12_firebase/cloud_messaging/FCM-006_duplicate_ignored.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [FCM-007_background_notification_received](../12_firebase/cloud_messaging/FCM-007_background_notification_received.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [FCM-008_background_tap_opened_handler](../12_firebase/cloud_messaging/FCM-008_background_tap_opened_handler.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [FCM-009_terminated_notification_received](../12_firebase/cloud_messaging/FCM-009_terminated_notification_received.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [FCM-010_killed_process_tap_callback_observed](../12_firebase/cloud_messaging/FCM-010_killed_process_tap_callback_observed.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [FCM-011_terminated_state_opened_full_resolution](../12_firebase/cloud_messaging/FCM-011_terminated_state_opened_full_resolution.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [CRASH-001_existing_controlled_test_event](../12_firebase/crashlytics/CRASH-001_existing_controlled_test_event.jpg) - Historical event observed this run. Controlled test event predates this run; commit provenance unknown.
- [CRASH-001_existing_controlled_test_event_lossless_png](../12_firebase/crashlytics/CRASH-001_existing_controlled_test_event_lossless_png.png) - Historical event observed this run. Controlled test event predates this run; commit provenance unknown. Lossless PNG encoding of 12_firebase/crashlytics/CRASH-001_existing_controlled_test_event.jpg; identical decoded pixels, not another capture.
- [CRASH-002_dedicated_debug_confirmation](../12_firebase/crashlytics/CRASH-002_dedicated_debug_confirmation.png) - Retained context - excluded as passing proof. Prepared debug confirmation only. User selected existing crash evidence; confirmation canceled and release restored. No new crash triggered.
- [FBASE-001_console_overview_spark](../12_firebase/FBASE-001_console_overview_spark.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [FBASE-001_console_overview_spark_lossless_png](../12_firebase/FBASE-001_console_overview_spark_lossless_png.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition. Lossless PNG encoding of 12_firebase/FBASE-001_console_overview_spark.png; identical decoded pixels, not another capture.
- [CONFIG-001_live_planner_tips_true](../12_firebase/remote_config/CONFIG-001_live_planner_tips_true.png) - Retained context - excluded as passing proof. Console landing page; target parameter not visible.
- [CONFIG-001_live_planner_tips_true_lossless_png](../12_firebase/remote_config/CONFIG-001_live_planner_tips_true_lossless_png.png) - Retained context - excluded as passing proof. Console landing page; target parameter not visible. Lossless PNG encoding of 12_firebase/remote_config/CONFIG-001_live_planner_tips_true.png; identical decoded pixels, not another capture.
- [CONFIG-002_parameter_true_version_5](../12_firebase/remote_config/CONFIG-002_parameter_true_version_5.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [CONFIG-002_parameter_true_version_5_lossless_png](../12_firebase/remote_config/CONFIG-002_parameter_true_version_5_lossless_png.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition. Lossless PNG encoding of 12_firebase/remote_config/CONFIG-002_parameter_true_version_5.png; identical decoded pixels, not another capture.
- [INBOX-001_actor_has_no_self_notifications](../13_notifications/INBOX-001_actor_has_no_self_notifications.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [INBOX-002_owner_received_member_acceptance](../13_notifications/INBOX-002_owner_received_member_acceptance.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [INBOX-003_marked_read](../13_notifications/INBOX-003_marked_read.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [INBOX-004_membership_verified_session_link](../13_notifications/INBOX-004_membership_verified_session_link.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [SEC-001_chat_access_revoked](../14_security_testing/SEC-001_chat_access_revoked.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [TIMER-010_member_offline](../15_offline_and_reconnection/TIMER-010_member_offline.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [UI-001_small_screen_auth_ba2c4b6](../16_ui_and_usability/UI-001_small_screen_auth_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [UI-002_small_screen_home_ba2c4b6](../16_ui_and_usability/UI-002_small_screen_home_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [UI-003_landscape_home_ba2c4b6](../16_ui_and_usability/UI-003_landscape_home_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [UI-004_long_task_list_top_ba2c4b6](../16_ui_and_usability/UI-004_long_task_list_top_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [UI-005_long_task_list_bottom_ba2c4b6](../16_ui_and_usability/UI-005_long_task_list_bottom_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [UI-006_long_group_list_top_ba2c4b6](../16_ui_and_usability/UI-006_long_group_list_top_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [UI-007_long_group_list_bottom_ba2c4b6](../16_ui_and_usability/UI-007_long_group_list_bottom_ba2c4b6.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [BUG-002_final_main_blank_greeting](../17_bug_evidence/BUG-002_final_main_blank_greeting.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [BUG-003_rejoined_group_stalled](../17_bug_evidence/BUG-003_rejoined_group_stalled.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [BUG-004_android16_local_auth_cleartext_blocked](../17_bug_evidence/BUG-004_android16_local_auth_cleartext_blocked.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [BUILD-001_release_restored_profile_persisted](../18_release_build/BUILD-001_release_restored_profile_persisted.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.
- [BUILD-002_ba2c4b6_release_installed](../18_release_build/BUILD-002_ba2c4b6_release_installed.png) - New authentic screenshot. Read alongside linked case; image alone does not prove every condition.