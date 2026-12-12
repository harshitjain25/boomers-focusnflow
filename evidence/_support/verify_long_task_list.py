"""Observe every fictional QA load row through Android accessibility, with overlapping scrolls."""
import subprocess,sys,pathlib,xml.etree.ElementTree as ET,re,json,datetime
E=pathlib.Path(r'C:\MAD\proj02\boomers-focusnflow\evidence');A=r'C:\Users\parsh\AppData\Local\Android\sdk\platform-tools\adb.exe';S='emulator-5554'
def adb(*args):return subprocess.check_output([A,'-s',S,*args],stderr=subprocess.PIPE)
def capture(name,expect):
 subprocess.check_call([sys.executable,str(E/'_support/qa_device_final.py'),'screen',str(E/'16_ui_and_usability'/name),'--serial',S,'--expect',expect])
seen=set();records=[];started=datetime.datetime.now(datetime.timezone.utc).isoformat()
capture('UI-004_long_task_list_top_ba2c4b6.png','QA Load 01')
for step in range(14):
 adb('shell','uiautomator','dump','/sdcard/qa_long_tasks.xml');r=ET.fromstring(adb('shell','cat','/sdcard/qa_long_tasks.xml'))
 text='\n'.join(n.attrib.get('text','')+' '+n.attrib.get('content-desc','') for n in r.iter('node'))
 if 'Study Planner' not in text:raise RuntimeError('Planner not visible; stop scrolling')
 current=set(re.findall(r'QA Load (\d{2})',text));seen.update(current);records.append({'step':step,'visibleFictionalTaskNumbers':sorted(current)})
 if len(seen)==25:break
 adb('shell','input','swipe','900','1940','900','820','400')
capture('UI-005_long_task_list_bottom_ba2c4b6.png','QA Load 25')
result={'commit':'ba2c4b64cbb272f30ff76642f231fad7ac7834d4','environment':'Live Firebase release on Android17 QA emulator','account':'Dedicated fictional QA C','fixturePreparation':'Create-only authenticated REST, not UI creation evidence','startedAt':started,'finishedAt':datetime.datetime.now(datetime.timezone.utc).isoformat(),'uniqueTaskRowsObserved':len(seen),'observedNumbers':sorted(seen),'scrollObservations':records,'result':'PASS' if len(seen)==25 else 'FAIL','scope':'25-row list rendering, scrolling and row preservation; no large-input schedule generation in this scenario'}
(E/'16_ui_and_usability/long_task_list_results.json').write_text(json.dumps(result,indent=2));print(json.dumps({'observed':len(seen),'result':result['result'],'scrolls':len(records)-1}))
if len(seen)!=25:sys.exit(1)
