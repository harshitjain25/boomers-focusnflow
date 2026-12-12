"""Remove superseded draft limitations and reflect final verified evidence."""
from pathlib import Path
p=Path(r'C:\MAD\proj02\boomers-focusnflow\evidence\_support\generate_reports.py');s=p.read_text()
replacements={
 'Local recipient event, read state and verified session link; real FCM delivery unverified.':'Local recipient event, read state and verified session link; separate real FCM diagnostic delivery passed.',
 'Low: new-account greeting may be blank.':'Low: new-account greeting may be blank and the availability remove button lacks an accessible label.',
 'BUG-001 through BUG-004; no fixes authorized':'BUG-001 through BUG-005; no fixes authorized',
 'Complete fresh planner Analytics/Remote Config attribution with the team.':'Fix the unlabelled availability remove action. Planner Analytics passed; isolated Remote Config false/true remains.',
 'Low: newly registered user greeting can be blank.':'Low: newly registered user greeting can be blank; availability remove control has no accessible label.',
 'Harshit: planner performance, greeting and remaining profile/task/planner acceptance.':'Harshit: planner performance, greeting, availability action label and remaining profile/task/planner acceptance.',
 'isolated Remote Config testing and current controlled Crashlytics attribution and private grader-device installation.':'isolated Remote Config testing and private grader-device installation. User selected existing Crashlytics evidence; a new controlled crash is optional, not authorized for this run.',
 'Physical-vendor FCM behavior, correlated final-main Analytics events, isolated Remote Config false state, original rubric and remaining RTM conditions are not certified.':'FCM diagnostic and correlated final-main Analytics events passed. Physical-vendor FCM behavior, isolated Remote Config false state, original rubric and remaining RTM conditions are not certified.',
 'Exercise Remote Config false/true in an isolated flag/project; complete a fresh controlled Crashlytics test only if explicitly authorized.':'Exercise Remote Config false/true in an isolated flag/project. Existing Crashlytics evidence was accepted by the user; no new crash is required by this run.',
 'Confirm whether daily cap, placement explanations or cancel/decline were promised.':'Confirm whether daily cap or session cancel/decline were promised. Placement explanations are implemented and verified.',
 'Backup ADV-002/004/005.':'Backup ADV-002/008/007.',
 'See issue register for performance, greeting, join-route and Android16 local-network findings.':'See issue register for performance, greeting, accessibility, join-route and Android16 local-network findings.',
 "contents=[x for x in p.iterdir() if x.is_file() and x.name!='README.md']":"contents=[x for x in p.iterdir() if x.is_file() and x.name!='README.md' and not x.name.startswith('SESSION-002')]",
 'Fresh final-main screenshots cover explanation accuracy, legacy saved-plan compatibility, save/restart, task editing, room filters and small-screen layouts.':'Fresh final-main screenshots cover explanations, legacy saved-plan compatibility, save/restart, task editing, profile boundaries, room offline guidance, outsider access, 25-task and25-group lists, and small-screen layouts.',
 'No unexpected crash was established during the exercised paths; this is not exhaustive crash-free certification.':'No unexpected crash was observed during exercised paths; this is not exhaustive crash-free certification.',
 'The two saved MP4 files are supplemental raw recordings; no full-frame video review is claimed.':'The two saved MP4 files are supplemental private raw recordings; no full-frame video review or privacy clearance is claimed. Exclude them from public sharing unless reviewed.',
 }
for a,b in replacements.items():s=s.replace(a,b)
p.write_text(s,encoding='utf8')
print('Report wording reconciled with final observations.')
