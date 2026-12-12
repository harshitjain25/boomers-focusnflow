import csv,json,pathlib,re,collections
E=pathlib.Path(r'C:\MAD\proj02\boomers-focusnflow\evidence')
D=E/'20_final_documents'
def load(p):return json.loads((E/p).read_text(encoding='utf-8-sig'))
def save(p,v):p.write_text(json.dumps(v,indent=2),encoding='utf8')
def csvwrite(path,rows,fields):
    with path.open('w',newline='',encoding='utf-8-sig') as f:
        w=csv.DictWriter(f,fieldnames=fields,extrasaction='ignore');w.writeheader();w.writerows(rows)
auto=load('01_automated_testing/automated_cases.json')
for i,n in enumerate(['QA profile private data is isolated between owner, second account and signed-out client','QA task private data and modifications are isolated between accounts','QA rooms require sign-in and reject occupancy modification by ordinary clients','QA timer data stays separate across groups and removed members lose access'],1):
    auto.append({'id':f'AUTO-QA-{i:03}','name':n,'file':'additional_security.test.mjs','status':'PASS','log':'14_security_testing/additional_security_ba2c4b6.txt'})
benchpath=E/'05_scheduling_algorithms/benchmark_results/measured_results.json'
bench=json.loads(benchpath.read_text()) if benchpath.exists() else []
if bench:auto.append({'id':'AUTO-QA-005','name':'Reproducible scheduler audit and applicable scheduling invariants','file':'scheduler_audit_test.dart','status':'PASS','log':'05_scheduling_algorithms/benchmark_results/scheduler_execution_ba2c4b6.txt'})
feature_names={6:'Authentication',7:'User profile',8:'Study tasks',9:'Graduate scheduling',10:'Advanced planner',11:'Room discovery',12:'Course groups',13:'Group chat and attachments',14:'Study sessions',15:'Shared Focus Timer',16:'Firebase services',17:'Usability and end to end journey',18:'Android release'}
components={6:'lib/screens/auth_screen.dart; lib/services/auth_service.dart',7:'lib/screens/profile_screen.dart; lib/models/user_profile.dart',8:'lib/screens/study_planner_screen.dart; lib/services/study_task_service.dart',9:'lib/services/earliest_deadline_scheduler.dart',10:'lib/screens/study_planner_screen.dart; lib/services/study_history.dart; lib/services/saved_plan_service.dart',11:'lib/models/study_room.dart; lib/screens/room_discovery_screen.dart',12:'lib/services/course_group_service.dart; lib/screens/course_groups_screen.dart',13:'lib/services/group_chat_service.dart; lib/services/chat_attachment_service.dart',14:'lib/services/study_session_service.dart; functions_sessions/index.js',15:'lib/models/focus_timer.dart; lib/services/focus_timer_service.dart; lib/screens/focus_timer_screen.dart',16:'lib/config/firebase_environment.dart; lib/services/app_insights.dart; docs/firebase_messaging.md',17:'lib/screens/',18:'android/app/build.gradle.kts'}
req=[];section=0;sub='';c=collections.Counter()
text=(E/'00_project_requirements/verification_brief.txt').read_text(encoding='utf-8-sig')
for line in text.splitlines():
    m=re.match(r'## (\d+)\.',line)
    if m:section=int(m[1]);sub=''
    if line.startswith('### '):sub=line[4:]
    if section not in feature_names:continue
    m=re.match(r'(?:- |\d+\. )(.+)',line)
    if not m:continue
    desc=m[1].strip().rstrip('.')
    c[section]+=1;rid=f'FNF-{section:02}-{c[section]:03}'
    req.append({'Requirement ID':rid,'Requirement description':desc,'Category':'Graduate-track verification brief' if section in [9,10] else 'Project verification brief; official classification unavailable','Feature':feature_names[section],'Subsection':sub,'Responsible developer':'Harshit Jain' if section in [6,7,8,9,10,15] else ('Parsh Jadon' if section in [11,12,13,14] else 'Team Boomers; confirm official allocation'),'Relevant application component':components[section],'Implementation status':'Source implementation present; individual behavior needs verification','Associated test cases':'','Automated test evidence':'','Screenshot evidence':'BLOCKED: Android device disconnected before capture; no emulator configured','Relevant GitHub pull request':'#25 / #26' if section in [7,8,9,10,15] else ('#12 / #14 / #15 / #17 / #19 / #23 / #24 (feature dependent)' if section in [11,12,13,14,16] else 'See commit_history.txt'),'Verification status':'BLOCKED','Remaining limitations':'Device acceptance unavailable. Source presence is not a passing result.','Source':'User supplied Final End-to-End Testing and Project Verification brief. Original proposal and official rubric unavailable.'})
def mark(r,ids,log,note):
    r['Verification status']='PASS';r['Associated test cases']='; '.join(ids);r['Automated test evidence']=log;r['Remaining limitations']=note
def matching(pattern):return [x['id'] for x in auto if re.search(pattern,x['name'],re.I)]
for r in req:
    s=int(r['Requirement ID'].split('-')[1]);d=r['Requirement description'].lower()
    if 'maximum daily study' in d or 'daily study limit' in d:
        r.update({'Implementation status':'NOT IMPLEMENTED: no daily-cap field or constraint found','Verification status':'NOT IMPLEMENTED','Remaining limitations':'Conditional brief item. Cannot establish whether the absent official proposal promised this feature.'})
    elif 'placement explanation' in d or 'algorithm-specific explanations' in d:
        r.update({'Implementation status':'Successful placement explanations absent; unscheduled reasons are implemented','Verification status':'NOT IMPLEMENTED','Remaining limitations':'Source inspection only. Treat as a potential implementation gap pending original proposal.'})
    elif s==14 and ('cancellation' in d or 'declining' in d):
        r.update({'Implementation status':'NOT IMPLEMENTED: request actions are propose, accept and revise','Verification status':'NOT IMPLEMENTED','Remaining limitations':'Confirm requirement against official specification. No cancellation/decline UI or processor action found.'})
    elif s==16 and ('complete session-change' in d or 'eight' in d):pass
    elif s==6 and any(x in d for x in ['empty input validation','invalid email formats']):
        ids=matching('Invalid login displays validation errors');mark(r,ids,'01_automated_testing/flutter/flutter_test_ba2c4b6.machine.jsonl','Widget validation verified. Live authentication requests and Android screenshots remain blocked.')
    elif (s in [6,7,8,16]) and any(x in d for x in ['private data isolation','unauthorized access to another','private profile','isolation of tasks','private user documents']):
        ids=['AUTO-QA-001','AUTO-QA-002'];mark(r,ids,'14_security_testing/additional_security_ba2c4b6.txt','Local emulator security verification. Not production rules or device-account verification.')
    elif s==11 and ('unauthorized occupancy' in d):mark(r,['AUTO-QA-003'],'14_security_testing/additional_security_ba2c4b6.txt','Local Firestore emulator authorization verified. No real campus sensor data used.')
    elif s==11 and any(x in d for x in ['stale occupancy','unknown occupancy','capacity and amenity filters']):
        ids=[x['id'] for x in auto if x['file'] in ['study_room_test.dart','room_service_test.dart']];mark(r,ids,'01_automated_testing/flutter/flutter_test_ba2c4b6.machine.jsonl','Model and parsing tests verify these semantics. Physical Android appearance remains blocked.')
    elif s==15 and 'different study groups' in d:mark(r,['AUTO-QA-004'],'14_security_testing/additional_security_ba2c4b6.txt','Backend group isolation and access revocation verified. Two-device acceptance remains blocked.')
    elif s==15 and any(x in d for x in ['regular members cannot','nonmembers cannot']):
        mark(r,[x['id'] for x in auto if x['file']=='focus_timer_rules.test.mjs'],'01_automated_testing/firebase_all_suites_ba2c4b6.txt','Emulator access-control tests only. Device controls and synchronization remain blocked.')
    elif s==9 and bench:
        # Scenario and metric requirements verified by measured data, not screenshots.
        if 'original graduate project proposal' in d or 'research' in d:continue
        mark(r,['AUTO-QA-005'],'05_scheduling_algorithms/benchmark_results/measured_results.json','Measured in Flutter test debug runtime. See scenario_inputs.json. Original proposal unavailable. EDF/Slack intentionally do not enforce prerequisites or breaks. Missing estimates are invoked in Slack by QA harness although UI disables that comparison. No daily cap exists.')
        if 'maximum daily study' in d:r['Verification status']='NOT IMPLEMENTED'
    elif s==10 and any(x in d for x in ['sensitivity analysis','20% shorter','20% longer','20% less','insufficient study history','history-adjusted duration']):
        ids=[x['id'] for x in auto if x['file']=='study_history_test.dart' or 'sensitivity analysis compares' in x['name']];mark(r,ids,'01_automated_testing/flutter/flutter_test_ba2c4b6.machine.jsonl','Pure calculation and immutability tests. Android UI and saved profile persistence remain blocked.')
    elif s==18 and any(x in d for x in ['debug build verification','release apk build verification','build results','application version','apk filename','apk size','build mode','signing']):
        mark(r,['BUILD-DEBUG','BUILD-RELEASE'],'18_release_build/apk_metadata.json','Build verified. Existing debug signing retained. Installation and release smoke tests blocked by disconnected device.')
    elif s==16 and any(x in d for x in ['security rules','transaction behavior','idempotency','duplicate event handling','conflict prevention','session request processing','session-change notification generation','invalid payload rejection','secure deep-link navigation','ownership','membership verification']):
        ids=[x['id'] for x in auto if x['file'] in ['session_integration.mjs','session_notifications_integration.mjs','session_push_notification_test.dart','session_link_button_test.dart']];mark(r,ids,'01_automated_testing/firebase_all_suites_ba2c4b6.txt; 01_automated_testing/flutter/flutter_test_ba2c4b6.machine.jsonl','Local emulator / unit-widget verification only. Production automatic push workflow is disconnected.')
    if s in [13,14] or (s==16 and r['Subsection'] in ['Cloud Storage','Cloud Functions']):
        r['Remaining limitations']+=' Attachments, session coordination and notification inboxes require the local demo entry point.'
req.insert(0,{'Requirement ID':'OFFICIAL-001','Requirement description':'Original proposal, official project brief, grading rubric and graduate-topic questions','Category':'Original official requirements unavailable','Feature':'Requirements provenance','Subsection':'','Responsible developer':'Team Boomers','Relevant application component':'Not supplied','Implementation status':'Cannot assess against unavailable originals','Associated test cases':'','Automated test evidence':'','Screenshot evidence':'Not applicable','Relevant GitHub pull request':'','Verification status':'BLOCKED','Remaining limitations':'Provide originals before claiming complete rubric compliance or individual assignment of every requirement.','Source':'Repository inventory and attached verification brief'})
fields=['Test case ID','Requirement ID','Feature','Test category','Test environment','Device','Preconditions','Test data','Execution steps','Expected result','Actual result','Status','Severity','Screenshot reference','Log reference','Tester','Execution date','Remarks']
cases=[]
for a in auto:
    cases.append(dict(zip(fields,[a['id'],'See RTM mappings',a['file'],'Automated existing suite' if a['id'].startswith(('AUTO-FL','AUTO-FB')) else 'Supplemental QA','Automated unit/widget test' if a['id'].startswith('AUTO-FL') or a['id']=='AUTO-QA-005' else 'Local Firebase emulator','Host test runtime','Locked dependencies; verified main; local emulators where required','Repository fixtures or fictional QA data',a['name'],'All assertions in the identified unchanged test pass','Assertions completed successfully',a['status'],'','No Android screenshot; machine log is primary evidence',a['log'],'Codex QA execution','2026-12-11','Repeated benchmark invocations are measurements, not additional unique tests.'])))
for r in req:
    cases.append(dict(zip(fields,[r['Requirement ID'].replace('FNF','ACCEPT'),' '+r['Requirement ID'],r['Feature'],'Requirement acceptance',('Automated unit/widget test / local Firebase emulator' if r['Verification status']=='PASS' else 'Required Android / live Firebase acceptance'),'Host' if r['Verification status']=='PASS' else 'Device A disconnected; Device B unavailable','Dedicated accounts A owner, B member, C outsider; verified final main','Fictional academic data and QA groups','Verify '+r['Requirement description'],r['Requirement description']+' behaves as specified',('Automated evidence supports the stated scope. '+r['Remaining limitations']) if r['Verification status']=='PASS' else r['Remaining limitations'],r['Verification status'],'',r['Screenshot evidence'],r['Automated test evidence'],'Codex QA audit','2026-12-11','Acceptance rows link to automated evidence and are NOT added to unique automated test totals. Source: '+r['Source']])))
save(D/'test_cases.json',cases);save(D/'requirements.json',req)
csvwrite(D/'02_Test_Case_Register.csv',cases,fields)
csvwrite(D/'03_Requirements_Traceability_Matrix.csv',req,list(req[0]))
summary=load('01_automated_testing/result_summary.json')
summary.update({'supplementalSecurityTests':4,'supplementalSchedulerTests':int(bool(bench)),'totalUniqueAutomatedTests':len(auto),'totalAutomatedPass':sum(a['status']=='PASS' for a in auto),'totalAutomatedFail':sum(a['status']=='FAIL' for a in auto),'manualDeviceTestsExecuted':0,'manualDevicePass':0,'manualDeviceFail':0,'requirementsInRegister':len(req),'requirementsByStatus':dict(collections.Counter(r['Verification status'] for r in req)),'requirementsVerifiedInStatedScope':sum(r['Verification status']=='PASS' for r in req),'acceptanceCasesBlocked':sum(r['Verification status']=='BLOCKED' for r in req),'acceptanceCasesNotTested':sum(r['Verification status']=='NOT TESTED' for r in req),'schedulerScenarioCount':len(bench)//4,'schedulerMeasurementCount':len(bench),'newScreenshotCount':0})
save(D/'qa_summary.json',summary)
if bench:
    csvwrite(E/'05_scheduling_algorithms/benchmark_results/algorithm_comparison.csv',bench,['scenario','algorithm','eligibleTasks','scheduledBeforeDeadline','deadlineCompletionPercent','unscheduledCount','unscheduledMinutes','busiestDayMinutes','dailyWorkload','overlaps','deadlineViolations','prerequisiteViolations','runtimeMedianMicroseconds','searchLimitReached'])
print(json.dumps({k:summary[k] for k in ['totalUniqueAutomatedTests','requirementsInRegister','requirementsByStatus','schedulerScenarioCount']},indent=2))
