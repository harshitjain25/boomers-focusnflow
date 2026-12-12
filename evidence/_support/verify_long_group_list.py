"""Observe the local-only fictional group fixture; never modify app data here."""
import subprocess,sys,pathlib,xml.etree.ElementTree as ET,re,json,datetime
E=pathlib.Path(r'C:\MAD\proj02\boomers-focusnflow\evidence');A=r'C:\Users\parsh\AppData\Local\Android\sdk\platform-tools\adb.exe';S='emulator-5554'
def adb(*args):return subprocess.check_output([A,'-s',S,*args],stderr=subprocess.PIPE)
def capture(name,expect):
 subprocess.check_call([sys.executable,str(E/'_support/qa_device_final.py'),'screen',str(E/'16_ui_and_usability'/name),'--serial',S,'--environment','Local Firebase emulator','--mode','debug','--expect',expect])
seen=set();records=[];started=datetime.datetime.now(datetime.timezone.utc).isoformat()
if not (E/'16_ui_and_usability/UI-006_long_group_list_top_ba2c4b6.png').exists():capture('UI-006_long_group_list_top_ba2c4b6.png','25 groups found')
adb('shell','input','swipe','900','1300','900','2240','400')
for step in range(30):
 adb('shell','uiautomator','dump','/sdcard/qa_long_groups.xml');r=ET.fromstring(adb('shell','cat','/sdcard/qa_long_groups.xml'))
 text='\n'.join(n.attrib.get('text','')+' '+n.attrib.get('content-desc','') for n in r.iter('node'))
 if not re.search(r'QA Stress Group \d{2}',text):raise RuntimeError('Expected fictional group rows not visible; stop scrolling')
 current=set(re.findall(r'QA Stress Group (\d{2})',text));seen.update(current);records.append({'step':step,'visibleFictionalGroupNumbers':sorted(current)})
 if len(seen)==25:break
 adb('shell','input','swipe','900','2210','900','1430','400')
capture('UI-007_long_group_list_bottom_ba2c4b6.png','QA Stress Group 25')
result={'commit':'ba2c4b64cbb272f30ff76642f231fad7ac7834d4','environment':'Local Firebase emulator debug build on Android17 QA emulator','fixturePreparation':'Local Admin SDK create-only, not UI group creation evidence','startedAt':started,'finishedAt':datetime.datetime.now(datetime.timezone.utc).isoformat(),'uniqueGroupRowsObserved':len(seen),'observedNumbers':sorted(seen),'scrollObservations':records,'result':'PASS' if len(seen)==25 else 'FAIL','scope':'25-row filtered list rendering, scrolling and row preservation; no production group data changed'}
(E/'16_ui_and_usability/long_group_list_results.json').write_text(json.dumps(result,indent=2));print(json.dumps({'observed':len(seen),'result':result['result'],'scrolls':len(records)-1}))
if len(seen)!=25:sys.exit(1)
