"""Build factual result metadata without revealing secret values."""
import collections, csv, json, pathlib, re, subprocess
ROOT=pathlib.Path(r'C:\MAD\proj02\boomers-focusnflow\evidence')
QA=pathlib.Path(r'C:\Users\parsh\AppData\Local\Temp\focusnflow-final-qa-20261211')
def read(p):return p.read_text(encoding='utf-8-sig',errors='replace')
events=[]
for line in read(ROOT/'01_automated_testing/flutter/flutter_test_ba2c4b6.machine.jsonl').splitlines():
    if line.startswith('{'):
        try: events.append(json.loads(line))
        except json.JSONDecodeError: pass
starts={e['test']['id']:e['test'] for e in events if e['type']=='testStart'}
ends=[e for e in events if e['type']=='testDone' and not e.get('hidden')]
flutter=[]
for i,e in enumerate(ends,1):
    t=starts[e['testID']]
    flutter.append({'id':f'AUTO-FL-{i:03}','name':t['name'],'file':t.get('root_url',t.get('url','')).split('/test/')[-1],'status':'PASS' if e['result']=='success' and not e.get('skipped') else ('NOT TESTED' if e.get('skipped') else 'FAIL'),'log':'01_automated_testing/flutter/flutter_test_ba2c4b6.machine.jsonl'})
fbtext=read(ROOT/'01_automated_testing/firebase_all_suites_ba2c4b6.txt')
names=re.findall(r'^✔ (.+?) \(([\d.]+)ms\)\s*$',fbtext,re.M)
files=list((QA/'test/firestore_rules').glob('*.mjs'))
firebase=[]
for i,(name,ms) in enumerate(names,1):
    source=next((f.name for f in files if name in read(f)),'unresolved')
    firebase.append({'id':f'AUTO-FB-{i:03}','name':name,'file':source,'durationMilliseconds':float(ms),'status':'PASS','log':'01_automated_testing/firebase_all_suites_ba2c4b6.txt'})
summary={'commit':'ba2c4b64cbb272f30ff76642f231fad7ac7834d4','date':'2026-12-11','flutterCount':len(flutter),'firebaseCount':len(firebase),'existingUniqueAutomatedTests':len(flutter)+len(firebase),'existingPass':sum(x['status']=='PASS' for x in flutter+firebase),'existingFail':sum(x['status']=='FAIL' for x in flutter+firebase),'flutterByFile':dict(collections.Counter(x['file'] for x in flutter)),'firebaseByFile':dict(collections.Counter(x['file'] for x in firebase)),'nodeRuntimeCaveat':'Functions declare Node 22; Firebase emulator used host Node 24.22.1. No source/runtime configuration changed.'}
(ROOT/'01_automated_testing/automated_cases.json').write_text(json.dumps(flutter+firebase,indent=2),encoding='utf8')
(ROOT/'01_automated_testing/result_summary.json').write_text(json.dumps(summary,indent=2),encoding='utf8')
patterns={'firebase_client_key':re.compile(rb'AIza[0-9A-Za-z_-]{35}'),'private_key_header':re.compile(rb'-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----'),'github_token':re.compile(rb'(?:ghp_|github_pat_)[0-9A-Za-z_]{30,}'),'jwt':re.compile(rb'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+')}
findings=[]
tracked=subprocess.check_output(['git','ls-files'],cwd=QA,text=True).splitlines()
for rel in tracked:
    f=QA/rel
    if not f.is_file():continue
    if f.suffix.lower() not in ['.dart','.json','.xml','.plist','.properties','.yaml','.yml','.js','.mjs','.rules','.txt','.md']:continue
    data=f.read_bytes()
    for label,pattern in patterns.items():
        hits=list(pattern.finditer(data))
        if hits:
            fictional=f.name=='firebase_environment.dart'
            findings.append({'file':str(f.relative_to(QA)).replace('\\','/'),'pattern':label,'matchCount':len(hits),'classification':'explicit fictional emulator identifier' if fictional else 'review required; values withheld'})
(ROOT/'14_security_testing/credential_pattern_findings.json').write_text(json.dumps(findings,indent=2),encoding='utf8')
print(json.dumps(summary,indent=2));print('Credential pattern report records paths and counts only:',len(findings))
