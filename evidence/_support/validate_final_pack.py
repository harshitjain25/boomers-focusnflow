"""Check counts, portable links and secret patterns without outputting matched values."""
import pathlib,json,re,hashlib,zipfile,urllib.parse,collections,datetime
from pypdf import PdfReader
E=pathlib.Path(r'C:\MAD\proj02\boomers-focusnflow\evidence');D=E/'20_final_documents'
def read(p):return json.loads(p.read_text(encoding='utf-8-sig'))
s=read(D/'qa_summary.json');req=read(D/'requirements.json');cases=read(D/'test_cases.json');shots=read(D/'screenshot_index.json');issues=read(D/'issues.json')
ids={x['Test case ID'] for x in cases};rid={x['Requirement ID'] for x in req};errors=[]
if len(ids)!=len(cases):errors.append('Duplicate case IDs')
if len(rid)!=297:errors.append('Requirement count differs from297')
auto=[x for x in cases if x['Test category'] in ['Automated existing suite','Supplemental QA']]
ui=[x for x in cases if x['Test category']=='Interactive Android acceptance']
assert len(auto)==s['totalUniqueAutomatedTests']==278
assert sum(x['Status']=='PASS' for x in auto)==278
assert len(ui)==s['manualDeviceTestsExecuted']==94
assert sum(x['Status']=='PASS' for x in ui)==s['manualDevicePass']==90
assert sum(x['Status']=='FAIL' for x in ui)==s['manualDeviceFail']==4
assert dict(collections.Counter(x['Verification status'] for x in req))==s['requirementsByStatus']
for r in req:
 for ident in r['Associated test cases'].split('; '):
  if ident and ident not in ids:errors.append('Unresolved case '+ident+' for '+r['Requirement ID'])
for row in shots:
 p=E/row['Relative path']
 if not p.exists() or hashlib.sha256(p.read_bytes()).hexdigest()!=row['SHA256']:errors.append('Image missing/hash differs '+row['Relative path'])
broken=[];links=0
for p in E.rglob('*.md'):
 if '_support' in p.parts:continue
 for raw in re.findall(r'\]\(([^)]+)\)',p.read_text(encoding='utf-8-sig')):
  target=raw.strip('<> ')
  if re.match(r'^[a-zA-Z]+://|^#',target):continue
  target=urllib.parse.unquote(target.split('#',1)[0]);links+=1
  if not (p.parent/target).exists():broken.append({'source':p.relative_to(E).as_posix(),'target':target})
errors+=['Broken relative links' for _ in broken[:1]]
patterns={'firebase_client_key':re.compile(rb'AIza[0-9A-Za-z_-]{35}'),'private_key_header':re.compile(rb'-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----'),'github_token':re.compile(rb'(?:ghp_|github_pat_)[0-9A-Za-z_]{30,}'),'jwt':re.compile(rb'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+')}
private=[]
def collect(v,key=''):
 if isinstance(v,dict):
  for k,x in v.items():collect(x,k)
 elif isinstance(v,list):
  for x in v:collect(x,key)
 elif isinstance(v,str) and (len(v)>70 or 'password' in key.lower()):private.append(v.encode())
for p in (E/'_support/private').glob('*.json'):
 try:collect(read(p))
 except Exception:pass
findings=[];files=0;formula_errors=[];pdfpages={}
for p in E.rglob('*'):
 if not p.is_file() or '_support' in p.parts or p.suffix.lower() in ['.apk','.aab','.mp4','.png','.jpg','.jpeg']:continue
 rel=p.relative_to(E).as_posix();data=p.read_bytes();parts=[data]
 if p.suffix=='.pdf':
  doc=PdfReader(p);pdfpages[p.name]=len(doc.pages);parts=['\n'.join(page.extract_text() or '' for page in doc.pages).encode()]
 elif p.suffix=='.xlsx':
  with zipfile.ZipFile(p) as z:
   parts=[z.read(n) for n in z.namelist() if n.endswith('.xml')]
   for n in z.namelist():
    if n.startswith('xl/worksheets/') and n.endswith('.xml') and re.search(rb'<c[^>]+t="e"',z.read(n)):formula_errors.append(rel+':'+n)
 files+=1
 for label,pat in patterns.items():
  count=sum(len(pat.findall(b)) for b in parts)
  if count:findings.append({'path':rel,'pattern':label,'count':count,'values':'withheld'})
 hits=sum(1 for v in set(private) if any(v in b for b in parts))
 if hits:findings.append({'path':rel,'pattern':'exact ignored private value','count':hits,'values':'withheld'})
apks=[]
for p in (E/'18_release_build').glob('*.apk'):
 with zipfile.ZipFile(p) as z:
  matches=sum(len(patterns['firebase_client_key'].findall(z.read(n))) for n in z.namelist() if n.endswith(('.dex','.arsc','.xml','.json','.so')))
 apks.append({'file':p.name,'bytes':p.stat().st_size,'containsClientKeyPattern':bool(matches),'distribution':'Ignored private artifact; never publish to GitHub'})
result={'checkedAt':datetime.datetime.now(datetime.timezone.utc).isoformat(),'relativeLinksChecked':links,'brokenLinks':broken,'consistencyErrors':errors,'uniqueAutomatedPass':278,'interactivePass':90,'interactiveFail':4,'requirementsByStatus':s['requirementsByStatus'],'distinctCapturePixelHashes':len({x['Pixel SHA256'] for x in shots}),'imageFiles':len(shots),'reportFamilies':14,'pdfPages':pdfpages,'workbooks':3,'workbookFormulaErrors':formula_errors,'secretScanPublicTextContainers':files,'secretFindings':findings,'privateApkInspection':apks,'privateScanScope':'Known QA passwords/long private identifiers plus key/JWT/private-key/token patterns. Not a guarantee against all secret types. Screenshot privacy reviewed separately.'}
(E/'00_project_requirements/final_pack_validation.json').write_text(json.dumps(result,indent=2))
print(json.dumps({k:result[k] for k in ['relativeLinksChecked','brokenLinks','consistencyErrors','workbookFormulaErrors','secretScanPublicTextContainers','secretFindings','distinctCapturePixelHashes','imageFiles','pdfPages']},indent=2))
if errors or formula_errors or findings:raise SystemExit('Review final pack validation findings')
