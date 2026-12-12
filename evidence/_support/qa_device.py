"""ADB evidence helper. Screenshots remain unaltered device PNG bytes."""
import argparse, json, pathlib, subprocess, xml.etree.ElementTree as ET, secrets, datetime
ADB = r'C:\Users\parsh\AppData\Local\Android\sdk\platform-tools\adb.exe'
SERIAL = 'RFCYA0KK83X'
ROOT=pathlib.Path(r'C:\MAD\proj02\boomers-focusnflow\evidence')
def adb(*args):
    return subprocess.check_output([ADB, '-s', SERIAL, *args], stderr=subprocess.PIPE)
def screen(path):
    p=pathlib.Path(path)
    if p.exists(): raise RuntimeError('Refusing to overwrite screenshot')
    foreground=adb('shell','dumpsys','activity','activities').decode(errors='replace')
    resumed=[x for x in foreground.splitlines() if 'mResumedActivity' in x or 'topResumedActivity' in x]
    if ROOT in p.parents and not any('com.example.focus_n_flow' in x for x in resumed) and not (QA_SYSTEM_SCREEN and SERIAL=='emulator-5554' and EXPECT):
        raise RuntimeError('FocusNFlow is not foreground; evidence screenshot withheld. Reobserve the device.')
    if EXPECT:
        adb('shell','uiautomator','dump','/sdcard/focusnflow_qa_expect.xml')
        ui=adb('shell','cat','/sdcard/focusnflow_qa_expect.xml').decode(errors='replace')
        if EXPECT not in ui:raise RuntimeError('Expected UI state is not visible; evidence screenshot withheld.')
    p.write_bytes(adb('exec-out','screencap','-p'))
    print(json.dumps({'screenshot':str(p),'bytes':p.stat().st_size}))
    if ROOT in p.parents:
        record={'id':p.stem,'testCaseId':p.stem.split('_')[0],'description':p.stem.split('_',1)[-1].replace('_',' '),'device':'Device A Samsung SM-S938U1' if SERIAL=='RFCYA0KK83X' else 'Device B Android emulator','serial':SERIAL,'capturedAt':datetime.datetime.now().astimezone().isoformat(),'path':str(p.relative_to(ROOT)).replace('\\','/'),'environment':ENVIRONMENT,'mode':MODE,'provenance':'New authentic unaltered ADB screencap PNG'}
        record['commit']=COMMIT
        with (ROOT/'_support/screenshots.jsonl').open('a',encoding='utf8') as f:f.write(json.dumps(record)+'\n')
def dump():
    adb('shell','uiautomator','dump','/sdcard/focusnflow_qa_window.xml')
    raw=adb('shell','cat','/sdcard/focusnflow_qa_window.xml')
    root=ET.fromstring(raw)
    for n in root.iter('node'):
        a=n.attrib
        if a.get('text') or a.get('content-desc') or a.get('class')=='android.widget.EditText':
            safe={k:a[k] for k in ['text','content-desc','class','bounds','clickable','focused','password'] if k in a}
            if a.get('password')=='true':safe['text']='[password hidden]'
            print(json.dumps(safe))
def init_accounts():
    p=ROOT/'_support/private/test_accounts.json';p.parent.mkdir(exist_ok=True)
    if not p.exists():
        suffix=secrets.token_hex(3)
        p.write_text(json.dumps({a:{'email':f'fnf.qa.{a.lower()}.{suffix}@example.test','password':secrets.token_urlsafe(18)} for a in ['A','B','C']},indent=2))
    print('Dedicated fictional account data prepared in ignored private artifact. Values withheld.')
def fill_account(alias,field):
    data=json.loads((ROOT/'_support/private/test_accounts.json').read_text())
    try:adb('shell','input','text',data[alias][field])
    except Exception:raise RuntimeError('Private input failed; credentials withheld') from None
    print('Entered dedicated test '+field+'; value withheld.')
def tap_target(label):
    adb('shell','uiautomator','dump','/sdcard/focusnflow_qa_window.xml')
    root=ET.fromstring(adb('shell','cat','/sdcard/focusnflow_qa_window.xml'))
    nodes=[n for n in root.iter('node') if (n.attrib.get('content-desc')==label or n.attrib.get('text')==label) and n.attrib.get('clickable')=='true']
    if label.startswith('input:'):nodes=[n for n in root.iter('node') if n.attrib.get('class')=='android.widget.EditText'][int(label[6:]):int(label[6:])+1]
    if len(nodes)!=1:raise RuntimeError(f'Expected unique live target {label}; found {len(nodes)}')
    import re
    x1,y1,x2,y2=map(int,re.findall(r'\d+',nodes[0].attrib['bounds']))
    y=int(y1+(y2-y1)*0.28) if '\nTab ' in label else (y1+y2)//2
    adb('shell','input','tap',str((x1+x2)//2),str(y))
    print('Tapped live UI target '+label)
if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('action',choices=['screen','dump','init-accounts','fill-email','fill-password','tap','set-text']); p.add_argument('path',nargs='?');p.add_argument('--serial',default=SERIAL);p.add_argument('--environment',default='Live Firebase project');p.add_argument('--mode',default='release');p.add_argument('--expect');p.add_argument('--commit',default='d3b31d81f98c55f9de91844ea0cd4e9839402195');p.add_argument('--qa-system-screen',action='store_true'); a=p.parse_args();SERIAL=a.serial;ENVIRONMENT=a.environment;MODE=a.mode;EXPECT=a.expect;COMMIT=a.commit;QA_SYSTEM_SCREEN=a.qa_system_screen
    if a.action=='screen':screen(a.path)
    elif a.action=='dump':dump()
    elif a.action=='init-accounts':init_accounts()
    elif a.action=='fill-email':fill_account(a.path,'email')
    elif a.action=='tap':tap_target(a.path)
    elif a.action=='set-text':
        index,value=a.path.split(':',1);tap_target('input:'+index)
        root=ET.fromstring(adb('shell','cat','/sdcard/focusnflow_qa_window.xml'))
        inputs=[n for n in root.iter('node') if n.attrib.get('class')=='android.widget.EditText']
        count=len(inputs[int(index)].attrib.get('text',''))
        adb('shell','input','keyevent','123',*(['67']*(count+3)))
        if value:adb('shell','input','text',value.replace(' ','%s'))
        print('Entered public fictional test text.' if value else 'Cleared input.')
    else:fill_account(a.path,'password')
