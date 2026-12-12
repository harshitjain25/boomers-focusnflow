# Release Build Verification

FocusNFlow | Team Boomers | 11 December 2026 (America/New_York)
Tested main: `ba2c4b64cbb272f30ff76642f231fad7ac7834d4`

## Artifact identity

| Property | Verified value |
| --- | --- |
| Commit | ba2c4b64cbb272f30ff76642f231fad7ac7834d4 |
| Package / version | com.example.focus_n_flow / 1.0.0+1 |
| Release file | FocusNFlow_ba2c4b6_release_PRIVATE.apk |
| Release size | 57,696,278 bytes |
| SHA256 | 8CA6441A533588B01941188663E8C5014985F9654483E0D33D1E26D0A98BE9EF |
| Build result | Debug PASS (14.057s); release PASS (79.046s); local-demo debug PASS (10.131s). See final-main execution metadata. |
| Signing | Existing release uses debug signing configuration; not a store signing certification. |

## Installation and smoke coverage

Final-main release installed successfully on Samsung Android17 and Android17 emulator. Earlier unchanged live collaboration flows used main d3b31d8 on the phone and Android16 emulator, then were carried forward after the five-file PR #27 diff review. Fresh ba2c4b6 planner/profile/tasks/room/outsider/list checks supplemented those flows. Release was restored after local-demo testing and QA Owner A profile persisted.

Local-demo APK is a separate debug build with a different entrypoint, sharing the package ID. Do not confuse its session/storage behavior with production release. All APKs are ignored/private because compiled client configuration remains inside them. Do not upload APKs to GitHub.

## Limits and handoff

No Play distribution, release keystore setup, clean external grader device installation, iOS build or broad Android vendor matrix was performed. Existing source/signing files were deliberately unchanged. The private course-portal handoff is separate from public publication.

## Release installation screenshot

![Final main ba2c4b6 installed on phone; persisted QA profile visible.](../18_release_build/BUILD-002_ba2c4b6_release_installed.png)

Final main ba2c4b6 installed on phone; persisted QA profile visible.
