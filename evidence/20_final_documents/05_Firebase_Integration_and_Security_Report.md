# Firebase Integration and Security

FocusNFlow | Team Boomers | 11 December 2026 (America/New_York)
Tested main: `ba2c4b64cbb272f30ff76642f231fad7ac7834d4`

## Service inventory and verified environments

| Service | Actual scope and evidence |
| --- | --- |
| Authentication | Live QA A/B email-password flows and local A/B emulator authentication. Google and mailbox reset round trips blocked. |
| Cloud Firestore | Live profile/tasks/groups/chat/timer/saved-plan UI; 73 existing Firebase tests +4 supplemental security tests across emulator services. Production rule parity not exported. |
| Cloud Storage | 21 existing integration tests; Android17 local upload and owner/member download of fictional PNG. Production attachment UI is guarded off. |
| Cloud Functions | Local session transactions and notification materialization tested; Node22 declared, Node24 emulator runtime used. No production deployment. |
| Cloud Messaging | Payload/deduplication/authentication/link guard unit/widget tests executed. QA Android17 real targeted delivery passed foreground, background/tap and killed-process/terminated tap; invalid/duplicate payloads and permission denial/grant passed. Production private-session push bridge remains disconnected. |
| Analytics | Fresh planner_opened18:51:32, plan_generated18:51:35 and plan_saved18:51:37 correlated with the explicit final-main phone trigger window. |
| Remote Config | Console version5 planner_tips_enabled=true and source default=true. Shared live flag left unchanged; false state/fresh fetch not established. |
| Crashlytics | SDK source present; existing controlled test event at Dec11 14:23:15, Pixel6a Android17,1.0.0(1). Unknown commit provenance; no fresh crash triggered. |

## Authorization and transaction model

Private user profiles/tasks/plans are owner-scoped. Public group metadata is readable by authenticated users; private details, members, messages, sessions and timer reads require membership. Timer writes require owner. Room updates are denied to ordinary clients.

Session clients submit append-only requests. Local Functions validate membership/ownership and version, use transactions and private per-user calendars to prevent attendee overlaps, and materialize idempotent outcomes. Clients cannot directly mutate sessions, notification events or reservation calendars. Inbox owners may mark their own items read.

Storage authorization uses membership and attachment metadata constraints; type/size, nonmember, removed-member and unauthorized paths are covered by existing integration assertions. This is local emulator evidence, not a live Storage deployment audit.

## Live versus local distinctions

main.dart is the production release. main_demo.dart uses a named app and demo-focusnflow with fictional accounts, local Auth/Firestore/Storage and emulator-only session/inbox/attachment services. main_fcm_demo.dart is a separate real-FCM diagnostic. Its real registration, permission, foreground/duplicate/invalid, background/tap and terminated/tap flows passed on the dedicated Android17 QA emulator.

The complete production session-change-to-FCM workflow is disconnected by design; do not describe local inbox updates as push notifications. Firebase remained Spark and no billing change, service deployment or rule publication was made.

## Credential handling and publishing

Redacted source pattern inspection found literal Firebase client key-like values in firebase_options.dart and android/app/google-services.json. These conflict with the user standing GitHub publishing policy even if classified as client configuration by Firebase. Validity or prior public exposure was not established.

No credential values are included in reports or output. Dedicated QA passwords are stored only in ignored private support files. Both APKs carry build-time client configuration and are ignored/private. No commit/push occurred; no rotation or published-history rewrite was performed under this verification-only task.

## Real FCM and Analytics acceptance

Existing main_fcm_demo.dart was built unchanged. Six actual targeted Console test messages went only to the registered QA Android17 emulator; none were published or scheduled as campaigns. The foreground count reached1; a repeated logical event incremented duplicate count1 without incrementing valid delivery; missing session data incremented invalid count1. Background notification and tap reached Opened1. A killed-process retest logged Terminated-state notification opened; the final screenshot uses original1080x2400 resolution. Private installation ID was kept offscreen and in ignored private files.

Fresh release Analytics actions were timestamped18:51:29-18:51:37. Console receipt was planner_opened18:51:32, plan_generated18:51:35, plan_saved18:51:37. Earlier unverified observations are retained as context, not the current delivery result.

## Outstanding verification

Repeat FCM vendor/battery behavior on the physical phone, exercise isolated Remote Config true/false, live index reproducibility and official rubric review. Confirm deployed rules independently before a production-security sign-off.

![Local notification opens a session after membership verification.](../13_notifications/INBOX-004_membership_verified_session_link.png)

Local notification opens a session after membership verification.
