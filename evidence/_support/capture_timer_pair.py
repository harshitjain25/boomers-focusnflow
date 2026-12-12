import concurrent.futures,datetime,json,pathlib,subprocess,sys,time,xml.etree.ElementTree as ET,re,threading
ROOT=pathlib.Path(r'C:\MAD\proj02\boomers-focusnflow\evidence')
ADB=r'C:\Users\parsh\AppData\Local\Android\sdk\platform-tools\adb.exe'
case,state=sys.argv[1:3]
barrier=threading.Barrier(2)
def capture(device,role):
    path=ROOT/f'11_shared_focus_timer/{role}_device/{case}_{role}_{state}.png'
    if path.exists():raise RuntimeError('Refusing to overwrite screenshot')
    foreground=subprocess.check_output([ADB,'-s',device,'shell','dumpsys','activity','activities']).decode(errors='replace')
    if not any('com.example.focus_n_flow' in x and ('mResumedActivity' in x or 'topResumedActivity' in x) for x in foreground.splitlines()):raise RuntimeError('Timer app is not foreground')
    subprocess.check_output([ADB,'-s',device,'shell','uiautomator','dump','/sdcard/focusnflow_qa_pair.xml'])
    ui=ET.fromstring(subprocess.check_output([ADB,'-s',device,'shell','cat','/sdcard/focusnflow_qa_pair.xml']))
    labels=[n.attrib.get('content-desc','') for n in ui.iter('node')]
    expected='Paused' if state=='paused' else ('Ready to start' if state=='reset' else ('Focus session complete' if state=='expired' else 'Focus time'))
    if expected not in labels:raise RuntimeError(f'{role}: expected {expected} not yet visible. No evidence saved.')
    observed=next((x for x in labels if re.fullmatch(r'\d{2,3}:\d{2}',x)),None)
    barrier.wait(timeout=20)
    began=datetime.datetime.now(datetime.timezone.utc);tick=time.perf_counter()
    data=subprocess.check_output([ADB,'-s',device,'exec-out','screencap','-p'])
    finished=datetime.datetime.now(datetime.timezone.utc)
    path.write_bytes(data)
    return {'id':path.stem,'testCaseId':case,'description':f'{role} timer {state}','device':'Device A Samsung SM-S938U1' if role=='owner' else 'Device B Android emulator','role':role,'capturedAt':began.isoformat(),'captureFinishedAt':finished.isoformat(),'captureDurationSeconds':round(time.perf_counter()-tick,4),'preCaptureAccessibilityTime':observed,'path':str(path.relative_to(ROOT)).replace('\\','/'),'environment':'Live Firebase project','mode':'release','provenance':'New authentic unaltered ADB screencap PNG'}
with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
    futures=[pool.submit(capture,'RFCYA0KK83X','owner'),pool.submit(capture,'emulator-5554','member')]
    records=[f.result() for f in futures]
for r in records:
    with (ROOT/'_support/screenshots.jsonl').open('a',encoding='utf8') as f:f.write(json.dumps(r)+'\n')
pair={'testCaseId':case,'state':state,'captures':records,'captureStartDifferenceSeconds':abs((datetime.datetime.fromisoformat(records[0]['capturedAt'])-datetime.datetime.fromisoformat(records[1]['capturedAt'])).total_seconds()),'observedOwnerTime':None,'observedMemberTime':None,'timerDifferenceSeconds':None,'interpretation':'Read actual PNGs and record display values. Capture time bounds include ADB transport latency.'}
with (ROOT/'11_shared_focus_timer/synchronization/paired_captures.jsonl').open('a',encoding='utf8') as f:f.write(json.dumps(pair)+'\n')
print(json.dumps({'case':case,'state':state,'captureStartDifferenceSeconds':pair['captureStartDifferenceSeconds'],'files':[r['path'] for r in records]}))
