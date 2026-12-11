
# FocusNFlow — Software Testing Report

## Project Information

- Project: FocusNFlow
- Team: Boomers
- Developer: Parsh Jadon
- Team Member: Harshit Jain
- University: Georgia State University
- Semester: Fall 2026

## 1. Testing Objectives

The purpose of testing was to verify the functionality,
reliability, security and usability of FocusNFlow.

Testing focused on:

- Functional correctness.
- User interface behavior.
- Firebase security rules.
- Concurrent membership operations.
- Study session conflict prevention.
- Real-time communication.
- Image attachment validation.
- Notification processing.
- Unauthorized access prevention.

## 2. Testing Environment

| Component | Environment |
|---|---|
| Operating System | Windows |
| Framework | Flutter |
| Programming Language | Dart |
| Mobile Platform | Android |
| Backend | Firebase |
| Functions Runtime | Node.js 22 target |
| Local Node.js Version | Node.js 24 |
| Database | Cloud Firestore |
| Testing Framework | Flutter Test |
| Backend Testing | Node.js Test Runner |
| Security Testing | Firebase Rules Unit Testing |
| Backend Environment | Firebase Emulator Suite |
| Version Control | Git and GitHub |

Physical Android device testing was used alongside
automated testing during development.

## 3. Automated Testing Summary

| Test Suite | Total | Passed | Failed |
|---|---:|---:|---:|
| Flutter unit and widget tests | 190 | 190 | 0 |
| Firestore security tests | 34 | 34 | 0 |
| Session Scheduling integration | 9 | 9 | 0 |
| Session Notifications integration | 6 | 6 | 0 |
| Cloud Storage integration | 21 | 21 | 0 |
| Total | 260 | 260 | 0 |

Reported automated test success rate: 100%.

The results are based on recorded suite counts and
developer-reported successful regression runs.

Final clean-repository verification should be
associated with the tested Git commit and terminal logs.

## 4. Functional Testing

### 4.1 Room Discovery

Testing scenarios:

- Valid room information parsing.
- Room availability calculation.
- Full room detection.
- Stale occupancy detection.
- Unknown occupancy handling.
- Capacity filtering.
- Amenity filtering.
- Room search.
- Reservation link availability.
- Accessible occupancy labels.

### 4.2 Course Groups

Testing scenarios:

- Course discovery.
- Group creation.
- Group membership validation.
- Duplicate membership prevention.
- Group capacity enforcement.
- Concurrent attempts to join the last available seat.
- Member removal.
- Unauthorized membership modification.
- Private group information protection.
- Prevention of owner-role escalation.

### 4.3 Group Chat

Testing scenarios:

- Text message validation.
- Chronological message ordering.
- Pending message handling.
- Real-time message updates.
- Sender identity verification.
- Soft deletion.
- Deleted message placeholders.
- Offline queued message authorization.
- Unauthorized message access.
- Membership removal protection.

### 4.4 Study Session Scheduling

The scheduling integration suite contains nine tests.

Coverage includes:

- Valid session proposals.
- Cross-group scheduling conflicts.
- Concurrent conflicting acceptance requests.
- Back-to-back session acceptance.
- Duplicate acceptance handling.
- Session revision and reservation release.
- Unauthorized session modification.
- Revision authorization.
- Request immutability.

Session conflict detection uses:

    startA < endB AND endA > startB

This allows adjacent sessions while preventing
overlapping accepted reservations for the same user.

### 4.5 Session Notifications

The notification integration suite contains six tests.

| ID | Test Scenario | Reported Result |
|---|---|---|
| NOT-01 | Proposal notifies other members | Pass |
| NOT-02 | Acceptance notifies current members | Pass |
| NOT-03 | Revision generates a new version notification | Pass |
| NOT-04 | Private inbox permissions are enforced | Pass |
| NOT-05 | Repeated events do not duplicate notifications | Pass |
| NOT-06 | Events with zero recipients are deduplicated | Pass |

### 4.6 Cloud Storage

The Storage integration suite contains 21 tests.

Testing coverage includes:

- Valid PNG uploads.
- Allowed JPEG content-type metadata.
- Unsupported MIME type rejection.
- Maximum file size boundary.
- Oversized file rejection.
- Sender impersonation prevention.
- Unauthorized upload rejection.
- Unauthenticated upload rejection.
- Member attachment retrieval.
- Unlinked attachment protection.
- Nonmember attachment rejection.
- Membership removal protection.
- Deleted attachment protection.
- Object overwrite prevention.
- Unauthorized object deletion.
- Object listing restrictions.
- Invalid attachment paths.
- Unauthorized image message creation.
- File metadata consistency.
- Image metadata modification restrictions.
- Unlinked object overwrite prevention.

Storage security tests validate declared MIME types
and metadata. They do not constitute full image
binary content validation.

### 4.7 FCM and Secure Deep Linking

| Category | Tests |
|---|---:|
| Notification payload validation | 8 |
| Duplicate-event protection | 5 |
| Session authorization | 8 |
| Navigation button behavior | 3 |
| Total | 24 |

These tests are included in the Flutter test total
and are not counted separately in the overall
260-test result.

The authorization unit tests use injected callbacks
to simulate membership and session verification.

## 5. Boundary and Negative Testing

| Scenario | Expected Behavior |
|---|---|
| Group reaches maximum capacity | Additional joins rejected |
| User joins the same group twice | Duplicate membership prevented |
| Two users attempt to claim the last seat | Capacity remains valid |
| Message exceeds length limit | Message rejected |
| Image exceeds 5 MiB | Upload rejected |
| Unsupported image MIME type | Upload rejected |
| Two accepted sessions overlap | Conflicting acceptance rejected |
| Sessions are adjacent | Acceptance permitted |
| Notification event is repeated | Duplicate processing prevented |
| Notification payload is malformed | Navigation blocked |
| User is removed from a group | Private access denied |
| Server verification fails | Session navigation blocked |

## 6. Bug and Defect Tracking

### BUG-01 — Room Accessibility Issue

Problem:
An occupancy value was incorrectly exposed through
the Flutter accessibility semantics configuration.

Resolution:
Updated the accessibility label to correctly
describe room occupancy.

### BUG-02 — Chat Timestamp Comparison

Problem:
Timestamp conversion caused inconsistent date
comparisons between local and UTC values.

Resolution:
Normalized parsed chat timestamps to UTC.

### BUG-03 — Firestore Rule Compilation

Problem:
New image attachment rules were inserted into an
incorrect security rule scope.

Resolution:
Corrected the rule structure while preserving
existing membership and chat permissions.

### BUG-04 — Storage Object Overwrite

Problem:
An existing attachment object could potentially
be overwritten during an upload attempt.

Resolution:
Added explicit existing-object validation and
immutable attachment permissions.

### BUG-05 — Storage Test Isolation

Problem:
Repeated Storage tests reused object paths,
causing interference between test cases.

Resolution:
Introduced unique group identifiers for individual
integration tests.

### BUG-06 — Notification Permission Denial

Problem:
All six notification integration tests initially
failed with Firestore permission-denied errors.

Resolution:
Restored the private notification inbox rules
and reran the integration suite.

Reported result:
All six notification tests passed.

### BUG-07 — Flutter AppBar Syntax Error

Problem:
A conditional widget was inserted inside an
existing IconButton constructor.

Resolution:
Moved the collection-if expression directly
into the AppBar actions list.


## 7. Regression Test Commands

### Flutter

```powershell
flutter analyze
flutter test
```

### Firestore Security

```powershell
firebase emulators:exec --only firestore --project demo-focusnflow --config firebase.groups-emulator.json "npm --prefix test/firestore_rules test"
```

### Session Scheduling

```powershell
firebase emulators:exec --only firestore,functions --project demo-focusnflow --config firebase.sessions-emulator.json "node --test test/firestore_rules/session_integration.mjs"
```

### Session Notifications

```powershell
firebase emulators:exec --only firestore,functions --project demo-focusnflow --config firebase.sessions-emulator.json "node --test test/firestore_rules/session_notifications_integration.mjs"
```

### Cloud Storage

```powershell
firebase emulators:exec --only firestore,storage --project demo-focusnflow --config firebase.storage-emulator.json "node --test --test-concurrency=1 test/firestore_rules/storage_rules_integration.mjs"
```

## 8. Known Testing Limitations

- Cloud Functions and Cloud Storage were tested
  using Firebase emulators.
- Room occupancy uses simulated data.
- Real FCM delivery and local session navigation
  are demonstrated separately.
- Automatic session-triggered remote FCM delivery
  is not connected.
- Notification deduplication does not persist
  across application restarts.
- Automated tests do not cover every Android
  device or operating system configuration.
- Firebase production behavior is not fully
  established by emulator tests alone.

## 9. Conclusion

FocusNFlow was tested using unit tests,
widget tests, security tests and backend
integration tests.

The recorded regression suite contains 260
automated tests with a reported passing rate
of 100%.

Testing helped identify and resolve functional,
security and integration issues throughout
the development process.
