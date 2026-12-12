"""Create bounded fictional fixtures only in dedicated QA C's own task collection.
All authorization material is kept private; no existing documents are overwritten.
"""
import pathlib,json,re,urllib.request,urllib.error,datetime,secrets,sys
E=pathlib.Path(r'C:\MAD\proj02\boomers-focusnflow\evidence')
QA=pathlib.Path(r'C:\Users\parsh\AppData\Local\Temp\focusnflow-final-qa-20261211')
PROJECT='boomers-focusnflow-82bff'
def request(url,data,token=None):
 headers={'Content-Type':'application/json'}
 if token:headers['Authorization']='Bearer '+token
 req=urllib.request.Request(url,data=json.dumps(data).encode(),headers=headers,method='POST')
 with urllib.request.urlopen(req,timeout=30) as r:return json.load(r)
def main():
 credentials=json.loads((E/'_support/private/test_accounts.json').read_text())['C']
 assert credentials['email'].startswith('fnf.qa.c.') and credentials['email'].endswith('@example.test')
 config=(QA/'lib/firebase_options.dart').read_text();assert PROJECT in config
 key=re.search(r"apiKey:\s*['\"](AIza[0-9A-Za-z_-]{35})['\"]",config).group(1)
 base='https://identitytoolkit.googleapis.com/v1/accounts:'
 try:auth=request(base+'signUp?key='+key,{**credentials,'returnSecureToken':True})
 except urllib.error.HTTPError as err:
  code=json.loads(err.read()).get('error',{}).get('message','')
  if code!='EMAIL_EXISTS':raise RuntimeError('QA auth preparation failed') from None
  auth=request(base+'signInWithPassword?key='+key,{**credentials,'returnSecureToken':True})
 uid=auth['localId'];token=auth['idToken'];prefix='qa-load-20261211-'+secrets.token_hex(3)
 (E/'_support/private/live_c_auth.json').write_text(json.dumps({'uid':uid,'idToken':token,'fixturePrefix':prefix}))
 def v(x):
  if isinstance(x,bool):return {'booleanValue':x}
  if isinstance(x,int):return {'integerValue':str(x)}
  if isinstance(x,list):return {'arrayValue':{'values':[v(y) for y in x]}}
  return {'stringValue':x}
 writes=[]
 for i in range(1,26):
  fields={k:v(x) for k,x in {'title':f'QA Load {i:02}','durationMinutes':15,'completed':False,'importance':2,'difficulty':2,'prerequisiteIds':[]}.items()}
  fields['dueAt']={'timestampValue':'2026-12-14T04:59:00Z'}
  writes.append({'update':{'name':f'projects/{PROJECT}/databases/(default)/documents/users/{uid}/tasks/{prefix}-{i:02}','fields':fields},'currentDocument':{'exists':False}})
 response=request(f'https://firestore.googleapis.com/v1/projects/{PROJECT}/databases/(default)/documents:commit',{'writes':writes},token)
 assert len(response.get('writeResults',[]))==25
 manifest={'environment':'Live Firebase project','account':'Dedicated fictional QA C only','collection':'users/{QA_C_UID}/tasks','fixtureCount':25,'fixturePrefix':prefix,'titles':'QA Load 01 through QA Load 25','durationMinutes':15,'deadlineLocal':'2026-12-13 23:59 America/New_York','setup':'Authenticated REST fixture preparation, not UI task-creation evidence','safety':'No existing documents overwritten or deleted; create-only preconditions applied to every write','createdAt':datetime.datetime.now(datetime.timezone.utc).isoformat()}
 (E/'00_project_requirements/live_qa_c_long_list_manifest.json').write_text(json.dumps(manifest,indent=2))
 print('Prepared 25 create-only fictional task fixtures in dedicated QA C account; credential and UID values withheld.')
if __name__=='__main__':
 try:main()
 except Exception:
  print('QA fixture preparation failed; request details and credentials withheld.');sys.exit(1)
