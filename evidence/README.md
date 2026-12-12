# FocusNFlow - final verification evidence

Team Boomers | 11 December 2026 (America/New_York) | main `ba2c4b64cbb272f30ff76642f231fad7ac7834d4`

**Verdict: NOT READY - FIXES REQUIRED.**

278 unique automated tests passed; 94 interactive Android cases (90 PASS / 4 FAIL). 297 acceptance rows: 9 BLOCKED, 272 PASS, 3 NOT IMPLEMENTED, 10 NOT TESTED, 3 FAIL. 150 distinct captures retained (160 image files including lossless encoding copies); 16 context captures excluded as passing proof.

## Start here

- [Executive QA summary](20_final_documents/14_Executive_QA_Summary.pdf)
- [Full testing report](20_final_documents/01_Final_Testing_Report.pdf)
- [Tests you still need to perform](20_final_documents/MANUAL_TESTS_REMAINING.md)
- [Test case CSV](20_final_documents/02_Test_Case_Register.csv)
- [Requirements CSV](20_final_documents/03_Requirements_Traceability_Matrix.csv)
- [Issue CSV](20_final_documents/07_Bug_and_Issue_Register.csv)
- [Screenshot CSV and hashes](20_final_documents/08_Screenshot_Evidence_Index.csv)

## Reports and editable registers

- [01 Final Testing Report](20_final_documents/01_Final_Testing_Report.pdf)
- [04 Graduate Scheduler Evaluation Report](20_final_documents/04_Graduate_Scheduler_Evaluation_Report.pdf)
- [05 Firebase Integration and Security Report](20_final_documents/05_Firebase_Integration_and_Security_Report.pdf)
- [06 Two Device Synchronization Report](20_final_documents/06_Two_Device_Synchronization_Report.pdf)
- [08 Screenshot Evidence Index](20_final_documents/08_Screenshot_Evidence_Index.pdf)
- [09 Installation and Testing Guide](20_final_documents/09_Installation_and_Testing_Guide.pdf)
- [10 Release Verification Report](20_final_documents/10_Release_Verification_Report.pdf)
- [11 Project Technical Documentation](20_final_documents/11_Project_Technical_Documentation.pdf)
- [12 Final Submission Readiness Checklist](20_final_documents/12_Final_Submission_Readiness_Checklist.pdf)
- [13 Final Demonstration Script](20_final_documents/13_Final_Demonstration_Script.pdf)
- [14 Executive QA Summary](20_final_documents/14_Executive_QA_Summary.pdf)
- [02 Test Case Register](20_final_documents/02_Test_Case_Register.xlsx)
- [03 Requirements Traceability Matrix](20_final_documents/03_Requirements_Traceability_Matrix.xlsx)
- [07 Bug and Issue Register](20_final_documents/07_Bug_and_Issue_Register.xlsx)

Principal PDF reports have matching editable Markdown sources in the documents folder. XLSX registers are accompanied by CSV and JSON. DOCX is not delivered as verified: the bundled runtime has no LibreOffice renderer.

## Evidence folders

- [00 project requirements](00_project_requirements/README.md)
- [01 automated testing](01_automated_testing/README.md)
- [02 authentication](02_authentication/README.md)
- [03 user profile](03_user_profile/README.md)
- [04 study task management](04_study_task_management/README.md)
- [05 scheduling algorithms](05_scheduling_algorithms/README.md)
- [06 advanced planner](06_advanced_planner/README.md)
- [07 room discovery](07_room_discovery/README.md)
- [08 course groups](08_course_groups/README.md)
- [09 group chat](09_group_chat/README.md)
- [10 study sessions](10_study_sessions/README.md)
- [11 shared focus timer](11_shared_focus_timer/README.md)
- [12 firebase](12_firebase/README.md)
- [13 notifications](13_notifications/README.md)
- [14 security testing](14_security_testing/README.md)
- [15 offline and reconnection](15_offline_and_reconnection/README.md)
- [16 ui and usability](16_ui_and_usability/README.md)
- [17 bug evidence](17_bug_evidence/README.md)
- [18 release build](18_release_build/README.md)
- [19 end to end demo](19_end_to_end_demo/README.md)
- [20 final documents](20_final_documents/README.md)

## Raw logs and measurements

- [Flutter machine log](01_automated_testing/flutter/flutter_test_ba2c4b6.machine.jsonl)
- [Firebase seven-suite log](01_automated_testing/firebase_all_suites_ba2c4b6.txt)
- [Additional security log](14_security_testing/additional_security_ba2c4b6.txt)
- [Scheduler measured records](05_scheduling_algorithms/benchmark_results/measured_results.json)
- [Timer reviewed pairs](11_shared_focus_timer/synchronization/reviewed_pair_measurements.csv)

## Private release artifact

- [Release verification and hash](20_final_documents/10_Release_Verification_Report.pdf)
- Private local APK (retained privately; excluded from this share branch)

The APK and local-demo debug APK are ignored and contain client configuration. Keep them local or in the private course portal; do not publish to GitHub. QA credentials remain ignored/private.

## Interpretation and limitations

Live release and local Firebase demo results are separate. FCM diagnostic and correlated final-main Analytics events passed. Physical-vendor FCM behavior, isolated Remote Config false state, original rubric and remaining RTM conditions are not certified. Historical controlled Crashlytics event is labeled with its original event time. Source presence is never treated as device verification.

Original worktree changes were preserved; testing used an isolated main checkout. See final integrity audit for exact final status and any concurrent user-generated changes. No commit, push, merge, rule deployment or billing change occurred.