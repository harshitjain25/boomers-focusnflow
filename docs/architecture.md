
# FocusNFlow — System Architecture

## Project Information

- Project Name: FocusNFlow
- Team Name: Boomers
- Developers: Parsh Jadon and Harshit Jain
- Semester: Fall 2026
- University: Georgia State University
- Course: Mobile Application Development

## 1. Project Overview

FocusNFlow is a mobile application designed to help
university students organize their academic activities,
discover study rooms, collaborate with classmates,
schedule group study sessions and communicate in
real time.

The application combines personal productivity
features with collaborative study tools in a
centralized mobile platform.

## 2. Technology Stack

| Technology | Purpose |
|---|---|
| Flutter | Mobile application development |
| Dart | Application programming language |
| Firebase Authentication | User authentication |
| Cloud Firestore | Real-time database |
| Firebase Cloud Functions | Backend event processing |
| Firebase Cloud Storage | Image attachments |
| Firebase Cloud Messaging | Android push notifications |
| Node.js | Cloud Functions runtime |
| Firebase Emulator Suite | Local backend development and testing |
| Git and GitHub | Version control and collaboration |
| Flutter Test | Unit and widget testing |
| Firebase Rules Unit Testing | Security integration testing |

## 3. High-Level Architecture

```mermaid
flowchart TD
    A[Flutter Mobile Application]
    A --> B[Authentication Layer]
    A --> C[Presentation Layer]
    C --> D[Service Layer]
    D --> E[Firebase Authentication]
    D --> F[Cloud Firestore]
    D --> G[Cloud Storage Emulator]
    F --> H[Cloud Functions Emulator]
    H --> F
    I[Firebase Cloud Messaging] --> J[Android FCM Demo]
    F --> K[Notification Inbox]
    K --> L[Secure Session Navigation]
```

The application separates presentation, business
logic, data models and Firebase service interactions.

Cloud Functions and Cloud Storage operate through
local emulators. Real FCM delivery is demonstrated
through a separate Android diagnostic entry point.

## 4. Application Layers

### Presentation Layer

Contains Flutter screens and reusable widgets
responsible for user interaction.

Examples:

- Room discovery screen
- Course groups screen
- Group details screen
- Group chat screen
- Study sessions screen
- Notification inbox
- Linked session screen
- Image attachment viewer

### Model Layer

Contains structured Dart models representing
application entities.

Examples:

- StudyRoom
- StudyCourse
- StudyGroup
- ChatMessage
- ChatAttachment
- StudySession
- SessionNotification
- SessionPushPayload

### Service Layer

Handles business logic, Firebase communication,
validation and access control.

Examples:

- RoomService
- CourseGroupService
- GroupChatService
- ChatAttachmentService
- StudySessionService
- NotificationService
- SessionLinkGuard
- PushEventDeduplicator

### Backend Layer

Cloud Functions handle operations requiring
trusted backend processing.

The two implemented Firestore-triggered functions are:

1. processSessionRequest
2. notifySessionChange

These functions are demonstrated locally using
the Firebase Emulator Suite.

## 5. Feature Architecture

### 5.1 Room Discovery

The room discovery module retrieves room
information using Firestore listeners.

Features include:

- Room search and filtering.
- Capacity and amenity filtering.
- Available and full room indicators.
- Simulated occupancy information.
- Stale and unknown occupancy detection.
- External university reservation links.

Occupancy information older than five minutes
is treated as stale.

Normal users cannot modify room occupancy records.

### 5.2 Course Groups

Students can discover study groups associated
with their courses.

Group membership operations use Firestore
transactions to maintain consistency.

Supported operations:

- Create study groups.
- Discover course-specific groups.
- Join groups.
- Leave groups.
- Remove members as a group owner.
- Enforce group capacity.
- Prevent duplicate membership.

Private group information is restricted to
current members.

### 5.3 Real-Time Group Chat

Group chat uses Firestore snapshot listeners
to retrieve and display messages.

The implementation supports:

- Real-time text messaging.
- Chronological message ordering.
- Pending message indicators.
- Offline text message handling.
- Soft deletion.
- Membership-based access control.
- Image attachments.

Deleted messages display a placeholder instead
of their original content.

### 5.4 Study Session Scheduling

Group members can propose, accept and revise
study sessions.

The scheduling backend prevents an individual
student from accepting overlapping sessions,
including sessions belonging to different groups.

Two sessions conflict when:

    startA < endB AND endA > startB

Adjacent sessions are permitted.

Proposed sessions do not reserve an attendee's time
until accepted.

Revising a session clears its previous acceptances
and releases the corresponding reservations.

### 5.5 Session Request Processing

The first Cloud Function processes study session
requests using Firestore transactions.

```mermaid
flowchart TD
    A[Student submits session request]
    A --> B[Firestore sessionRequests]
    B --> C[processSessionRequest]
    C --> D{Validate request}
    D -->|Invalid| E[Reject request]
    D -->|Valid| F[Check membership and conflicts]
    F --> G{Operation permitted?}
    G -->|No| E
    G -->|Yes| H[Update session and calendar]
    H --> I[Mark request applied]
```

The function validates:

- Request identity.
- Current group membership.
- Session version.
- Valid time ranges.
- Attendee scheduling conflicts.
- Revision authorization.
- Duplicate acceptance requests.

Session calendars are managed exclusively
by the trusted backend.

### 5.6 Session Notifications

The second Cloud Function detects study
session changes and generates private
notification inbox records.

Supported notification types:

- SESSION_PROPOSED
- SESSION_ACCEPTED
- SESSION_REVISED

Stable logical notification identifiers are
used to prevent duplicate notification records.

Recipients are selected from current group
members at processing time, excluding the actor.

The session notification inbox supports
marking notifications as read.

### 5.7 Cloud Storage Attachments

Group members can share JPEG and PNG images
through the group chat.

Attachment validation includes:

- Maximum file size of 5 MiB.
- Supported image format validation.
- Basic client-side image signature checks.
- Current group membership verification.
- Sender identity validation.
- Immutable Storage object paths.

Upload progress is displayed in the chat interface.

The uploaded image is linked to a Firestore
chat message containing its Storage path
and metadata.

The application retrieves attachments using
authenticated Storage requests instead of
public download URLs.

### 5.8 Firebase Cloud Messaging

The Android FCM demonstration supports:

- Device registration.
- Notification permission handling.
- Foreground message handling.
- Background notification interaction.
- Terminated-state notification interaction.
- Structured payload validation.
- Bounded duplicate-event tracking.

Secure session navigation is demonstrated
through the local notification inbox and
a debug notification payload tester.

Real FCM delivery and local session navigation
are separate demonstration flows.

## 6. Firestore Database Structure

```text
Firestore
|
|-- users/{userId}
|   |-- tasks/{taskId}
|
|-- rooms/{roomId}
|
|-- courses/{courseId}
|
|-- groups/{groupId}
|   |-- private/details
|   |-- members/{userId}
|   |-- membershipOps/current
|   |-- messages/{messageId}
|   |-- sessions/{sessionId}
|   |-- sessionRequests/{requestId}
|   |-- sessionNotificationEvents/{eventId}
|   |-- sessionInboxes/{userId}
|       |-- items/{notificationId}
|
|-- sessionCalendars/{userId}
```

### Collection Responsibilities

| Collection | Responsibility |
|---|---|
| users | User profile information |
| tasks | Personal study tasks |
| rooms | Study room information |
| courses | Available academic courses |
| groups | Discoverable study group summaries |
| private | Restricted group details |
| members | Group membership and roles |
| membershipOps | Transaction validation records |
| messages | Group chat messages |
| sessions | Group study sessions |
| sessionRequests | Scheduling operation requests |
| sessionCalendars | Cross-group attendee reservations |
| sessionNotificationEvents | Notification deduplication records |
| sessionInboxes | Private user notifications |

## 7. Cloud Storage Structure

```text
groups/
  {groupId}/
    chatImages/
      {senderId}/
        {messageId}
```

Each attachment is associated with a specific
group, sender and chat message.

Storage rules restrict authenticated retrieval
to current members when a matching, nondeleted
image message exists.

## 8. Security Architecture

Security is enforced through Firebase security
rules, trusted backend processing and client-side
validation.

| Resource | Access Policy |
|---|---|
| User profile | Own account only |
| Personal tasks | Own account only |
| Study rooms | Authenticated read access |
| Courses | Authenticated read access |
| Group summaries | Authenticated read access |
| Private group details | Current members only |
| Chat messages | Current members only |
| Image attachments | Authorized current members |
| Study sessions | Current members only |
| Session requests | Current members submit requests |
| Session calendars | Trusted backend only |
| Notification inbox | Intended recipient and current member |
| Notification event records | Trusted backend only |

Additional security measures include:

- Transactional membership enforcement.
- Sender identity validation.
- Server-generated timestamps.
- Soft deletion of chat messages.
- Server-backed session authorization.
- Rejection of unverified cached session data.
- Exclusion of credentials from version control.

## 9. Application Entry Points

| Entry Point | Purpose |
|---|---|
| lib/main.dart | Main Firebase-connected application |
| lib/main_demo.dart | Local Firebase emulator demonstration |
| lib/main_fcm_demo.dart | Real Android FCM diagnostic demo |

The emulator entry point explicitly uses local
Firebase dependencies to isolate demonstration
data from production data.

## 10. Testing Architecture

The project uses multiple testing levels:

- Dart unit tests.
- Flutter widget tests.
- Firestore security rule tests.
- Cloud Functions integration tests.
- Cloud Storage security integration tests.
- Manual Android acceptance testing.

### Reported Automated Test Results

| Test Suite | Passed | Failed |
|---|---:|---:|
| Flutter unit and widget tests | 190 | 0 |
| Firestore security tests | 34 | 0 |
| Session Scheduling integration | 9 | 0 |
| Session Notifications integration | 6 | 0 |
| Cloud Storage integration | 21 | 0 |
| Total | 260 | 0 |

Reported success rate: 100%.

These counts are based on the developer's reported
regression results and recorded suite counts.

Manual Android testing is recorded separately.

## 11. Deployment and Cost Management

FocusNFlow uses the Firebase Spark plan.

| Service | Environment |
|---|---|
| Firebase Authentication | Real Firebase and emulator |
| Cloud Firestore | Real Firebase and emulator |
| Cloud Functions | Local emulator |
| Cloud Storage | Local emulator |
| Firebase Cloud Messaging | Real Firebase |

The local demonstration does not require
enabling Firebase billing.

## 12. Known Limitations

- Cloud Functions and Storage features require
  local emulators for the current demonstration.
- Room occupancy is simulated rather than
  connected to physical occupancy sensors.
- Automatic session-triggered remote FCM delivery
  is not implemented.
- FCM event deduplication is stored in memory.
- Automatic orphan attachment cleanup is absent.
- Storage rules validate declared MIME types,
  not the full binary content of uploaded files.
- Shareable Storage download tokens may present
  an additional access-control risk.
- Membership removal does not automatically
  release existing session reservations.
- Automatic recovery of failed Cloud Function
  processing is not implemented.
- Live access revocation depends on receiving
  updated server state.
- Previously viewed information cannot be
  remotely erased.

## 13. Conclusion

FocusNFlow demonstrates a modular mobile application
architecture using Flutter and Firebase.

The system combines real-time collaboration,
transactional scheduling, secure group communication,
image attachments and structured notification
handling while maintaining free-tier constraints.

The architecture supports future improvements
without requiring major changes to the existing
application structure.
