"""Read diagnostic UI while keeping installation/registration identifiers private."""
import subprocess,xml.etree.ElementTree as ET,re,pathlib,json,datetime
A=r'C:\Users\parsh\AppData\Local\Android\sdk\platform-tools\adb.exe';S='emulator-5554'
E=pathlib.Path(r'C:\MAD\proj02\boomers-focusnflow\evidence')
def adb(*a):return subprocess.check_output([A,'-s',S,*a],stderr=subprocess.PIPE)
adb('shell','uiautomator','dump','/sdcard/qa_fcm_status.xml')
root=ET.fromstring(adb('shell','cat','/sdcard/qa_fcm_status.xml'))
texts=[n.attrib.get('text','') or n.attrib.get('content-desc','') for n in root.iter('node')]
identifiers=set(re.findall(r'(?<![A-Za-z0-9_])[A-Za-z0-9_:-]{19,}', '\n'.join(texts))) - {'boomers-focusnflow-82bff'}
private=E/'_support/private/fcm_identifiers.json'
if identifiers:private.write_text(json.dumps(sorted(identifiers)))
safe=[]
for t in texts:
 if not t:continue
 for value in identifiers:t=t.replace(value,'[PRIVATE IDENTIFIER WITHHELD]')
 safe.append(t)
record={'at':datetime.datetime.now(datetime.timezone.utc).isoformat(),'device':'QA Android17 emulator','environment':'Real Firebase diagnostic','commit':'ba2c4b64cbb272f30ff76642f231fad7ac7834d4','privateIdentifierPresentOnScreen':bool(identifiers),'ui':safe}
with (E/'12_firebase/cloud_messaging/registration_status_redacted.jsonl').open('a') as f:f.write(json.dumps(record)+'\n')
print(json.dumps(record))
