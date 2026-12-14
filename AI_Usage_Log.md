# FocusNFlow | AI Usage Log

Georgia State University | Mobile Application Development | Graduate Project 2
Team Boomers: Harshit Jain and Parsh Jadon
Date: December 13, 2026

## Purpose

We used AI tools to help us understand project requirements, learn technical concepts, plan our work, assist with implementation and debugging, and prepare testing and project documentation. We reviewed the suggested changes, checked the results and made the final decisions. Both team members are responsible for understanding, explaining and maintaining the submitted application.

The study scheduler in the app uses deterministic scheduling rules and bounded search. It does not send student tasks or private study preferences to an external language model.

## Harshit Jain

- Tools: ChatGPT and OpenAI Codex.
- Assistance: Summarizing and understanding assignment requirements, discussing scheduling approaches, implementation assistance and debugging, reviewing test failures, preparing project documentation and organizing reproducible evaluation evidence.
- Individual ownership: App foundation, authentication, profiles, tasks, planner, scheduling algorithms, saved plans, explanations, daily limits, study timer and Firebase analytics integrations, as identified in the repository history.
- Examples reviewed: The daily study limit and scheduler explainability, and the final regression changes for scheduling computation, greeting fallback and accessibility labels. The implementation and test results were reviewed using Flutter analysis, automated tests and the Android app.
- Decisions and verification: We retained the simpler scheduling baselines instead of presenting only the bounded search result. We report infeasible input and search limitations, keep prior QA measurements separate from current release tests, and avoid treating host-debug timings as actual phone latency. We did not claim unverified production deployment or medical conclusions from study preferences.

## Parsh Jadon

- Tool: OpenAI Codex assisted with final QA execution, evidence organization, result interpretation and drafting. Flutter, ADB, Firebase CLI, Gitleaks and Git were verification tools.
- Assistance: Codex prepared reproducible fictional inputs, ran the team's tests, checked behavior on the Samsung and emulators, checked saved schedule blocks and organized the QA handoff.
- Individual ownership: Rooms, groups, chat, attachments, study sessions, notification inbox, the FCM diagnostic and final QA evidence, as identified in repository history.
- Decisions reviewed: Parsh approved dedicated QA accounts and a phone/emulator pair. The team verified saved-plan persistence before and after restarting the app. Parsh selected existing Crashlytics evidence instead of triggering a new forced crash and requested private review before publication.
- Verification: Results were checked against exit codes, device screens, server-backed saved-plan records and paired timer readings. The APK was identified by SHA-256, fresh planner events were confirmed in Firebase DebugView, and the published Remote Config flag was reviewed. ZIP contents were verified.
- Responsibility: Parsh defined the QA scope, authorized account use, reviewed results and retains responsibility for his work. Codex executed the recorded technical checks. Earlier development assistance is not attributed to a tool without records.

## Accepted and rejected approaches

We accepted suggestions only where they were consistent with the app requirements and could be checked with code review, tests or application behavior. We rejected unsupported claims about optimal schedules, conversion percentages without processed user-level data, production deployment of emulator-only services, and passing tests that had not been executed. We preserve the actual test outcomes and state their limitations.

## Verification and privacy

We used fictional QA accounts and tasks. We do not include passwords, tokens or service-account credentials in this disclosure. The final verified revision is 9a668c4: Flutter analysis reported no issues, 237 Flutter tests and 73 local Firebase tests passed, and all 28 executed physical or paired-device regression cases passed. The final evidence and remaining limitations are documented separately.

Both team members should confirm these entries accurately represent their own AI use and add any earlier tools, development examples or rejected AI-generated code not covered by the available records before submission.
