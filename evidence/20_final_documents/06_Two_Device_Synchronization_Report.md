# Two-Device Synchronization Verification

FocusNFlow | Team Boomers | 11 December 2026 (America/New_York)
Tested main: `ba2c4b64cbb272f30ff76642f231fad7ac7834d4`

## Setup

Paired timer captures used main d3b31d8 release: Samsung Android17 phone as ownerA and Android16 emulator as memberB, against live Firebase. Final main ba2c4b6 changed only five planner/explanation/saved-plan/test files; timer, group and chat components were unchanged, so these captures are explicitly carried forward after diff review. Fresh final-main outsider gating and additional UI checks used Android17 emulator. Local attachment/session/inbox follow-up used the phone plus Android17 emulator with the local-demo debug entrypoint.

Paired timer captures launch screencaps from a thread barrier after state guards pass. Capture-start timestamps and transport completion bounds are logged. Display readings were visually read from actual PNGs. One-second UI granularity and transport bounds limit precision: these are sampled display comparisons, not latency measurements or continuous guarantees.

| Case / state | Owner | Member | Difference (s) | Capture start gap (s) |
| --- | --- | --- | --- | --- |
| TIMER-012 / expired | 00:00 | 00:00 | 0 | 0.0 |
| TIMER-014 / running | 24:54 | 24:55 | 1 | 0.0 |
| TIMER-015 / paused | 24:28 | 24:28 | 0 | 0.0 |
| TIMER-016 / resumed | 24:27 | 24:27 | 0 | 0.0 |
| TIMER-018 / app_restarted | 21:21 | 21:22 | 1 | 0.0 |
| TIMER-019 / reset | 25:00 | 25:00 | 0 | 0.0 |

## Timer results

Settled sampled display differences were 0-1 seconds, within the brief two-second target on this stable connection. Pause displayed24:28 on both; resume24:27; reset25:00; expiration00:00; restart recovered21:21/21:22. Member UI had no owner controls. Backend rules separately rejected unauthorized writes.

Offline warning and reconnect recovery were observed. TIMER-011 capture starts differed by2.23 seconds, so it cannot establish a strict simultaneous delta. Earlier TIMER-002 and TIMER-003 were pre-acknowledgement states and are excluded as running/pause proof. Different-group isolation and removed-member denial passed supplemental local backend tests; duplicate rapid owner actions were not exhaustively tested.

## Other live collaboration

Live group membership changes synchronized to owner; text chat delivered both directions; offline message was Pending then Sent and received after reconnect; soft-delete placeholders appeared on both devices; removal revoked private group and chat access. Join/rejoin navigation can stall until Back/reopen (BUG-003).

Local Android17 pair: owner uploaded fictional PNG; member downloaded/viewed it. Member saw revised session version2, accepted it, and owner received local inbox acceptance notification. Mark-read and membership-verified session navigation worked. Overlapping acceptance was rejected. These are not production Storage/Functions/push claims.

## Primary files

See reviewed_pair_measurements.csv/json and paired_captures.jsonl under synchronization/. The two saved MP4 files are supplemental private raw recordings; no full-frame video review or privacy clearance is claimed. Exclude them from public sharing unless reviewed. Screenshot evidence and settled pair measurements are primary.
