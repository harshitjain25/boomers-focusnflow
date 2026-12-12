# Project Technical Documentation

FocusNFlow | Team Boomers | 11 December 2026 (America/New_York)
Tested main: `ba2c4b64cbb272f30ff76642f231fad7ac7834d4`

## Overview and screen structure

FocusNFlow combines personal study planning with course collaboration. main.dart routes authenticated users through Home, Planner, Rooms and Groups tabs, plus Profile. Group detail opens chat and shared timer in the live environment; local demo additionally enables attachments, study sessions, inbox and secure session links. The FCM diagnostic is a separate entrypoint.

![Architecture derived from existing entrypoints, services, scheduler code and environment guards.](architecture.svg)

## Data model and Firestore layout

| Collection / path | Purpose and access |
| --- | --- |
| users/{uid} | Private profile: displayName, courseIds, availability, classBlocks, break interval, group-contact preference. |
| users/{uid}/tasks/{taskId} | Private task: deadline, estimate, importance/difficulty, prerequisites, completion and actual study duration. |
| users/{uid}/studyPlans/current | Owner-only saved bounded plan snapshot; create/get/update allowed, list/delete denied. |
| rooms/{roomId}; courses/{courseId} | Authenticated read-only room/course reference data; occupancy is simulated in observed fixtures. |
| groups/{groupId} | Authenticated public group metadata: course, name, capacity, count, membership version. |
| groups/.../private/details; members/{uid} | Private owner/description and member roles; transactional join/leave/removal constraints. |
| groups/.../messages/{messageId} | Member text/attachment messages with sender, timestamps and soft-delete tombstone. |
| groups/.../timers/focus | Owner-controlled shared state with duration, running/paused timing fields; member read-only. |
| groups/.../sessionRequests; sessions | Append-only client requests; local Functions process versioned sessions and participant state. |
| sessionCalendars/{uid}; sessionNotificationEvents | Server-only reservations and idempotent notification events. |
| groups/.../sessionInboxes/{uid}/items | Member owner reads and limited mark-read updates; server creates entries. |

## Scheduler architecture

Profile availability is reduced by class blocks. Task filtering/deadline/prerequisite semantics vary by algorithm. Domain services return scheduled blocks, unscheduled reasons and metrics; planner compares four strategies, applies optional history estimates, runs sensitivity variants and persists the selected bounded snapshot. No daily cap exists. Search is synchronous with explicit state/depth bounds; large-input responsiveness remains a measured risk.

## Shared timer synchronization

Owner writes canonical timing state to the focus document; members stream it. Clients derive remaining time rather than treating per-second local ticks as independent shared clocks. Paused/reset/expired rendering is derived from state; read/write rules enforce roles. Actual sampled two-device behavior and capture uncertainty are in report06.

## Session transaction and notification flow

Client UI validates input -> creates a session request -> local Function transaction validates current membership/version and calendar conflicts -> writes request outcome/session/reservations -> notification event materialization creates intended recipients' inbox entries -> client streams inbox and may mark read -> secure session link rechecks authentication, membership, session existence/version.

Payload validation and event deduplication do not grant authorization. Local inbox notifications and real FCM diagnostic transport are separate; no complete production session-change-to-FCM bridge is deployed.

![Local session request and inbox flow; arrows describe existing code, not a deployed production push bridge.](session_data_flow.svg)

## Offline and deployment behavior

Text sends can queue as Pending; reconnect resolves to Sent. Membership-dependent content hides unverified private state while offline. Timer warning/reconnect recovery was observed. Functions/session requests and Storage are local demo boundaries, not guaranteed offline writes.

Only Android was built here. Firebase remained Spark, no deploy occurred, and release uses the existing debug signing. Existing README is unchanged; README_PROPOSED.md supplies a reviewable replacement inside evidence.
