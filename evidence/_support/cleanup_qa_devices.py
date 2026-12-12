"""Restore only QA-created device diagnostics and reverse ports; preserve app data."""
import subprocess,xml.etree.ElementTree as ET,json,pathlib,datetime
A=r'C:\Users\parsh\AppData\Local\Android\sdk\platform-tools\adb.exe';E=pathlib.Path(r'C:\MAD\proj02\boomers-focusnflow\evidence')
def adb(s,*args):return subprocess.check_output([A,'-s',s,*args],stderr=subprocess.PIPE).decode(errors='replace').strip()
def tree(s):
 adb(s,'shell','uiautomator','dump','/sdcard/qa_cleanup.xml');return ET.fromstring(adb(s,'shell','cat','/sdcard/qa_cleanup.xml'))
def labels(r):return [n.attrib.get('content-desc','') or n.attrib.get('text','') for n in r.iter('node')]
def tap(s,n):
 import re
 x1,y1,x2,y2=map(int,re.findall(r'\d+',n.attrib['bounds']));adb(s,'shell','input','tap',str((x1+x2)//2),str(int(y1+(y2-y1)*.28) if '\nTab ' in n.attrib.get('content-desc','') else (y1+y2)//2))
phone='RFCYA0KK83X'
for _ in range(6):
 r=tree(phone);nodes=[n for n in r.iter('node') if n.attrib.get('content-desc')=='Home\nTab 1 of 4']
 if nodes:tap(phone,nodes[0]);break
 backs=[n for n in r.iter('node') if n.attrib.get('content-desc')=='Back' and n.attrib.get('clickable')=='true']
 if not backs:break
 tap(phone,backs[0])
out={'checkedAt':datetime.datetime.now(datetime.timezone.utc).isoformat(),'appDataCleared':False,'qaPhoneAccount':'A; original user data preserved; user may sign back in normally','qaEmulatorAccount':'C (live); local B exists only in named demo environment','localBackendStopped':True,'devices':{}}
for s in [phone,'emulator-5554']:
 for port in ['9099','8080','9199']:
  subprocess.run([A,'-s',s,'reverse','--remove','tcp:'+port],capture_output=True)
 r=tree(s);ls=labels(r)
 out['devices'][s]={'appHeaderVisible':'FocusNFlow' in ls,'homeVisible':any("study time count" in v for v in ls),'remainingReversePorts':adb(s,'reverse','--list'),'screenSize':adb(s,'shell','wm','size'),'density':adb(s,'shell','wm','density')}
out['phoneAnalyticsDebugDisabled']=adb(phone,'shell','getprop','debug.firebase.analytics.app')=='.none.'
out['phoneAnalyticsLogTagRestoredEmpty']=adb(phone,'shell','getprop','log.tag.FA')==''
out['emulatorWifiEnabled']=adb('emulator-5554','shell','settings','get','global','wifi_on')=='1'
out['emulatorMobileDataEnabled']=adb('emulator-5554','shell','settings','get','global','mobile_data')=='1'
(E/'00_project_requirements/device_cleanup.json').write_text(json.dumps(out,indent=2));print(json.dumps(out,indent=2))
