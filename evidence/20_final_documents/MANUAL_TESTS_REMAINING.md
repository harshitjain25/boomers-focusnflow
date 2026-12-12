# Remaining hands-on and acceptance tests

Tested main `ba2c4b64cbb272f30ff76642f231fad7ac7834d4`. Human-executed tests recorded: 0. Android UI cases above were operated by Codex.

## Tests requiring your account, physical judgement or external setup

### User-controlled sign-in

Google Sign-In with your own account, cancellation, account switch and revoked access; I used fictional QA accounts only.

### Password reset mailbox

Request reset to a mailbox you own, receive the message, follow link, change password, then sign in. Fictional example.test accounts cannot receive mail.

### Physical-phone notification acceptance

The QA Android17 emulator passed real FCM permission denial/grant, registration, foreground, invalid/duplicate, background/tap and terminated/tap. Repeat vendor battery restrictions, screen-lock behavior and force-stop/re-enable behavior on your Samsung. Private session navigation remains a separate local flow.

### Firebase Console attribution

All three planner events now correlate with the final-main trigger window. Exercise Remote Config false/true in an isolated flag/project. Existing Crashlytics evidence was accepted by the user; no new crash is required by this run. Historical and newly verified evidence remain labeled.

### Official grading scope

Supply/review original proposal, rubric and graduate-topic questions. Confirm whether daily cap or session cancel/decline were promised. Placement explanations are implemented and verified.

### Physical usability

TalkBack, font scaling, touch comfort, battery/background restrictions, real Wi-Fi/mobile handover and long-session behavior require human/device acceptance beyond screenshots.

### Release handoff

Install the private APK on the actual grader/test device; validate expected signing requirements and upload only to your private course portal. Do not publish key-bearing APKs or current tracked client config to GitHub.

## Remaining recorded acceptance conditions

These rows are not all impossible to automate. NOT TESTED means this run did not execute that specific condition; BLOCKED gives the external dependency. Do not treat unexecuted cases as failures.

### Requirements provenance

- **OFFICIAL-001 [BLOCKED]** Original proposal, official project brief, grading rubric and graduate-topic questions - Provide originals before claiming complete rubric compliance or individual assignment of every requirement.

### Authentication

- **FNF-06-004 [BLOCKED]** Google Sign-In - Requires a user-controlled real Google account or mailbox/reset-link round trip. Fictional QA emails cannot receive mail.
- **FNF-06-009 [BLOCKED]** Password reset - Requires a user-controlled real Google account or mailbox/reset-link round trip. Fictional QA emails cannot receive mail.

### User profile

- **FNF-07-009 [NOT IMPLEMENTED]** Configuring daily study limits, if implemented - Conditional brief item. Cannot establish whether the absent official proposal promised this feature.

### Study tasks

- **FNF-08-016 [NOT TESTED]** Additional task-management features present in the final code - Not executed for this specific acceptance condition; source presence is not a pass.

### Graduate scheduling

- **FNF-09-019 [NOT IMPLEMENTED]** Maximum daily study duration, if implemented - Conditional brief item. Cannot establish whether the absent official proposal promised this feature.

### Advanced planner

- **FNF-10-022 [NOT IMPLEMENTED]** Daily study limits, if implemented on final main - Conditional brief item. Cannot establish whether the absent official proposal promised this feature.

### Room discovery

- **FNF-11-011 [BLOCKED]** Real-time Firestore occupancy updates - Observed production rooms were simulated and stale/unknown. Fresh two-device occupancy mutation would require authorized room fixture/admin setup; production room data was not changed.
- **FNF-11-012 [BLOCKED]** Synchronization across two devices - Observed production rooms were simulated and stale/unknown. Fresh two-device occupancy mutation would require authorized room fixture/admin setup; production room data was not changed.

### Group chat and attachments

- **FNF-13-018 [NOT TESTED]** Upload progress - Not executed for this specific acceptance condition; source presence is not a pass.
- **FNF-13-025 [NOT TESTED]** Failed upload handling - Not executed for this specific acceptance condition; source presence is not a pass.

### Study sessions

- **FNF-14-004 [NOT TESTED]** Selecting session times - Not executed for this specific acceptance condition; source presence is not a pass.

### Shared Focus Timer

- **FNF-15-022 [NOT TESTED]** Simultaneous or duplicate owner actions are handled safely - Not executed for this specific acceptance condition; source presence is not a pass.

### Firebase services

- **FNF-16-004 [BLOCKED]** Room occupancy updates - Observed production rooms were simulated and stale/unknown. Fresh two-device occupancy mutation would require authorized room fixture/admin setup; production room data was not changed.
- **FNF-16-011 [BLOCKED]** Required query indexes and reproducibility of their configuration - Queries used in this run worked, but live deployed index inventory/export and recreation in a clean project were not verified.
- **FNF-16-024 [BLOCKED]** Announcement opt-in, if implemented - Real FCM diagnostic registration, permission and targeted delivery passed on the dedicated QA emulator. Production session-change-to-push workflow is intentionally disconnected; announcement opt-in/intended production session recipients are not established by the diagnostic.
- **FNF-16-032 [BLOCKED]** Session notification delivery to intended recipients - Real FCM diagnostic registration, permission and targeted delivery passed on the dedicated QA emulator. Production session-change-to-push workflow is intentionally disconnected; announcement opt-in/intended production session recipients are not established by the diagnostic.

### Usability and end to end journey

- **FNF-17-001 [FAIL]** Home dashboard - Home displayed "Hi, !" instead of a useful fallback. BUG-002; reconfirmed on final main. Environment: Live Firebase project.
- **FNF-17-012 [NOT TESTED]** All additional screens present in the final application - Not executed for this specific acceptance condition; source presence is not a pass.
- **FNF-17-013 [FAIL]** Navigation - Private panel remained on spinner; reopening restored it. Reproduced on live Android 16 and observed on local Android 17. BUG-003. Environment: Live Firebase project.
- **FNF-17-021 [NOT TESTED]** Text overflow - Not executed for this specific acceptance condition; source presence is not a pass.
- **FNF-17-024 [FAIL]** Basic accessibility and readability - Remove button has empty text and empty content-desc; source IconButton has no tooltip. BUG-005. TalkBack spoken output and full accessibility audit not executed. Environment: Live Firebase project.
- **FNF-17-025 [NOT TESTED]** Repeated button presses - Not executed for this specific acceptance condition; source presence is not a pass.
- **FNF-17-026 [NOT TESTED]** Unexpected crashes - Not executed for this specific acceptance condition; source presence is not a pass.

### Android release

- **FNF-18-007 [NOT TESTED]** Important feature verification - Core release flows exercised; exhaustive important-feature acceptance has explicit remaining gaps in this RTM.
