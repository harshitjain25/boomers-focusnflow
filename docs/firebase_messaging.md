
# Firebase Cloud Messaging and Secure Deep Linking

**Project:** FocusNFlow
**Team:** Boomers
**Developer:** Parsh Jadon

## 1. Overview

FocusNFlow integrates Firebase Cloud Messaging (FCM)
for Android push notifications and secure navigation
to group study sessions.

Real Firebase push delivery and local emulator-based
session management are separated to keep the project
on the Firebase Spark plan without enabling billing.

## 2. Implemented Features

- Android Firebase Messaging registration.
- Runtime notification permission handling.
- Foreground notification handling.
- Background notification interaction handling.
- Terminated-state notification handling.
- Structured notification payload validation.
- Duplicate notification detection.
- Server-backed membership verification.
- Secure study session deep linking.
- Live authentication and membership monitoring.
- Session version validation.
- Local notification payload testing interface.

## 3. Implementation Components

| File | Responsibility |
|---|---|
| main_fcm_demo.dart | Android FCM diagnostic application |
| session_push_payload.dart | Notification payload validation |
| push_event_deduplicator.dart | Duplicate event protection |
| session_link_guard.dart | Session access authorization |
| firebase_session_link_guard.dart | Firestore-backed access verification |
| linked_session_screen.dart | Secure session details interface |
| session_link_button.dart | Navigation and repeated-tap protection |
| session_link_demo_screen.dart | Local notification payload tester |
| notifications_screen.dart | Notification inbox integration |

## 4. Notification Payload

Each structured notification contains the following fields:

| Field | Description |
|---|---|
| type | Session proposed, accepted or revised |
| eventId | Unique logical notification identifier |
| groupId | Associated study group |
| sessionId | Target study session |
| sessionVersion | Version of the associated session |

Example:

```json
{
  "type": "SESSION_PROPOSED",
  "eventId": "demo_event_001",
  "groupId": "demo_group_001",
  "sessionId": "demo_session_001",
  "sessionVersion": "1"
}
```

## 5. Security and Access Control

The notification implementation includes:

- Validation of incoming notification payloads.
- Authentication checks before session navigation.
- Server-backed group membership verification.
- Session existence and version checks.
- Duplicate event detection.
- Repeated navigation attempt protection.
- Rejection of malformed notification identifiers.
- Protection against unauthorized session access.
- Hiding cached or unverified private session data.
- Live membership and authentication monitoring.

Notification payloads do not grant access to private
study sessions. Firestore security rules remain the
authoritative access control mechanism.

## 6. FCM and Deep-Link Automated Testing

| Test Category | Tests | Passed | Failed |
|---|---:|---:|---:|
| Notification payload validation | 8 | 8 | 0 |
| Event deduplication | 5 | 5 | 0 |
| Session link authorization | 8 | 8 | 0 |
| Navigation widget behavior | 3 | 3 | 0 |
| **Total** | **24** | **24** | **0** |

The authorization unit tests verify:

- Valid member access.
- Signed-out user rejection.
- Nonmember access rejection.
- Missing session rejection.
- Membership removal during verification.
- Account changes during verification.
- Connection failure handling.
- Invalid payload rejection.

## 7. Complete Project Regression Testing

| Test Suite | Total | Passed | Failed |
|---|---:|---:|---:|
| Flutter unit and widget tests | 190 | 190 | 0 |
| Firestore security tests | 34 | 34 | 0 |
| Session Scheduling integration tests | 9 | 9 | 0 |
| Session Notifications integration tests | 6 | 6 | 0 |
| Cloud Storage integration tests | 21 | 21 | 0 |
| **Total** | **260** | **260** | **0** |

**Overall automated test success rate: 100%**

Results are based on the developer's reported successful
regression runs and recorded test suite counts.

The 24 FCM and deep-link tests are included in the
190 Flutter tests and are not counted twice.

## 8. Android Acceptance Testing

The following scenarios are included in the manual
Android acceptance testing procedure:

- Firebase Messaging device registration.
- Foreground notification delivery.
- Background notification delivery.
- Notification tap handling.
- Terminated-state notification handling.
- Duplicate notification rejection.
- Invalid payload rejection.
- Notification permission denial handling.
- Opening a valid linked study session.
- Rejecting a nonexistent session.
- Opening the latest revised session version.
- Rejecting access after membership removal.
- Blocking navigation when server verification fails.

Manual acceptance testing is tracked separately from
the 260 automated tests. Supporting device screenshots
and observed results should be retained as evidence.

## 9. Test Execution

### Flutter Tests

```powershell
flutter analyze
flutter test
```

### FCM Payload and Authorization Tests

```powershell
flutter test test/session_push_notification_test.dart
```

### Navigation Widget Tests

```powershell
flutter test test/session_link_button_test.dart
```

### Firestore Security Tests

```powershell
firebase emulators:exec --only firestore --project demo-focusnflow --config firebase.groups-emulator.json "npm --prefix test/firestore_rules test"
```

### Session Scheduling Tests

```powershell
firebase emulators:exec --only firestore,functions --project demo-focusnflow --config firebase.sessions-emulator.json "node --test test/firestore_rules/session_integration.mjs"
```

### Session Notification Tests

```powershell
firebase emulators:exec --only firestore,functions --project demo-focusnflow --config firebase.sessions-emulator.json "node --test test/firestore_rules/session_notifications_integration.mjs"
```

### Cloud Storage Tests

```powershell
firebase emulators:exec --only firestore,storage --project demo-focusnflow --config firebase.storage-emulator.json "node --test --test-concurrency=1 test/firestore_rules/storage_rules_integration.mjs"
```

## 10. Running the Demonstrations

### Real Firebase Cloud Messaging

```powershell
flutter run -t lib/main_fcm_demo.dart
```

This entry point connects to the shared Firebase project
for real Android push notification testing.

### Local Session Deep Linking

Start the Firebase emulators:

```powershell
firebase emulators:start --only auth,firestore,functions,storage --project demo-focusnflow --config firebase.storage-emulator.json
```

Configure Android port forwarding:

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"

& $adb reverse tcp:9099 tcp:9099
& $adb reverse tcp:8080 tcp:8080
& $adb reverse tcp:9199 tcp:9199
```

Launch the local demonstration:

```powershell
flutter run -t lib/main_demo.dart --dart-define=EMULATOR_HOST=127.0.0.1
```

## 11. Known Limitations

- Real FCM delivery and local session navigation are
  implemented as separate demonstration flows.
- Automatic remote push delivery from session-change
  Cloud Functions is not connected.
- Duplicate event tracking is bounded and stored
  in memory.
- Processed event history does not persist across
  application restarts.
- Local session navigation requires running emulators.
- Membership revocation depends on receiving updated
  server state.
- Previously viewed information cannot be remotely erased.
- Cloud Functions and Cloud Storage are emulator-based.

## 12. Firebase Cost Management

The project uses the Firebase Spark plan.

| Firebase Service | Environment |
|---|---|
| Authentication | Real Firebase and local emulator |
| Cloud Firestore | Real Firebase and local emulator |
| Cloud Messaging | Real Firebase |
| Cloud Functions | Local emulator |
| Cloud Storage | Local emulator |

No Firebase billing upgrade or production Cloud
Functions deployment is required for the demonstration.

Service account keys, registration identifiers,
private credentials and emulator exports are excluded
from source control.

## 13. Conclusion

The notification implementation provides structured
payload handling, duplicate event protection and secure
study session navigation.

The complete project regression suite contains 260
automated tests with a reported 100% passing rate.

The implementation demonstrates Firebase Messaging
capabilities and secure notification-based navigation
while maintaining the project's free-tier constraints.
