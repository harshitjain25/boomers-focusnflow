"""Fail closed on secrets/private artifacts in staged content and published history."""
import pathlib,subprocess,sys,os,shutil,tempfile,json,re,io,zipfile,datetime
ROOT=pathlib.Path(__file__).resolve().parents[2]
def git(*a,check=True):return subprocess.run(['git',*a],cwd=ROOT,capture_output=True,check=check).stdout
scanner=os.environ.get('FNF_GITLEAKS_BIN') or shutil.which('gitleaks')
if not scanner:raise SystemExit('Install Gitleaks or set FNF_GITLEAKS_BIN before committing/pushing.')
out=pathlib.Path(tempfile.mkdtemp(prefix='fnf-redacted-publication-scan-'))
patterns={'firebase_client_key':re.compile(rb'AIza[0-9A-Za-z_-]{35}'),'private_key':re.compile(rb'-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----'),'github_token':re.compile(rb'(?:ghp_|github_pat_)[0-9A-Za-z_]{30,}'),'jwt':re.compile(rb'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+')}
known=[]
def collect(v,k=''):
 if isinstance(v,dict):
  for a,b in v.items():collect(b,a)
 elif isinstance(v,list):
  for a in v:collect(a,k)
 elif isinstance(v,str) and ('password' in k.lower() or len(v)>70):known.append(v.encode())
if os.environ.get('FNF_PRIVATE_SCAN_ROOT'):
 for p in pathlib.Path(os.environ['FNF_PRIVATE_SCAN_ROOT']).glob('*.json'):
  try:collect(json.loads(p.read_text(encoding='utf-8-sig')))
  except (ValueError,OSError):raise SystemExit('Cannot load private exact-value scan input; values withheld.')
findings=[];seen=set();inspected=0
def inspect(path,data,scope):
 global inspected
 key=(path,__import__('hashlib').sha256(data).hexdigest())
 if key in seen:return
 seen.add(key);inspected+=1
 if any(p in path.split('/') for p in ['private','node_modules','render_qa']) or path.endswith(('.apk','.aab','.mp4')) or 'SESSION-002_local_accepted.png' in path:findings.append({'path':path,'kind':'forbidden private artifact','scope':scope})
 parts=[data]
 if path.endswith('.pdf'):
  try:
   from pypdf import PdfReader
   parts.append('\n'.join(p.extract_text() or '' for p in PdfReader(io.BytesIO(data)).pages).encode())
  except Exception:raise SystemExit('PDF extraction failed: '+path)
 if path.endswith(('.xlsx','.docx','.zip')):
  try:
   with zipfile.ZipFile(io.BytesIO(data)) as z:parts.extend(z.read(n) for n in z.namelist() if n.endswith(('.xml','.txt','.json','.rels')))
  except Exception:raise SystemExit('Archive extraction failed: '+path)
 for label,pat in patterns.items():
  if any(pat.search(b) for b in parts):findings.append({'path':path,'kind':label,'scope':scope})
 if any(v and any(v in b for b in parts) for v in known):findings.append({'path':path,'kind':'exact ignored private value','scope':scope})
paths=[x.decode('utf8') for x in git('diff','--cached','--name-only','--diff-filter=ACMR','-z').split(b'\0') if x]
for p in paths:inspect(p,git('show',':'+p),'staged')
refs=[]
if len(sys.argv)>1 and sys.argv[1]=='pre-push' and not sys.stdin.isatty():
 for line in sys.stdin.read().splitlines():
  fields=line.split()
  if len(fields)==4 and fields[1]!='0'*40:refs.append(fields[1])
if not refs and subprocess.run(['git','rev-parse','--verify','HEAD'],cwd=ROOT,capture_output=True).returncode==0:refs=['HEAD']
commits=[]
for ref in refs:
 for c in git('rev-list',ref).decode().splitlines():
  if c not in commits:commits.append(c)
for c in commits:
 for p in [x.decode('utf8') for x in git('ls-tree','-rz','--name-only',c).split(b'\0') if x]:inspect(p,git('show',c+':'+p),'published history')
scans=[]
def gitleaks(label,extra):
 report=out/(label+'.json')
 args=[scanner,'git',str(ROOT),'--redact=100','--no-banner','--no-color','--log-level','error','--ignore-gitleaks-allow','--max-archive-depth','2','--report-format','json','--report-path',str(report),*extra]
 r=subprocess.run(args,capture_output=True)
 (out/(label+'.redacted.log')).write_bytes(r.stdout+r.stderr)
 hits=json.loads(report.read_text()) if report.exists() else []
 scans.append({'scope':label,'exitCode':r.returncode,'findings':len(hits)})
 for h in hits:findings.append({'path':h.get('File'),'kind':h.get('RuleID'),'scope':label,'line':h.get('StartLine')})
 if r.returncode and not hits:findings.append({'path':'scanner','kind':'Scanner execution failed; redacted log retained','scope':label})
gitleaks('staged',['--staged'])
for i,ref in enumerate(refs):gitleaks('history-'+str(i),['--log-opts='+ref])
result={'checkedAt':datetime.datetime.now(datetime.timezone.utc).isoformat(),'scannerVersion':subprocess.check_output([scanner,'version'],text=True).strip(),'stagedPaths':len(paths),'publishedHistoryCommits':len(commits),'distinctPathBlobsInspected':inspected,'expandedArtifacts':'PDF text and XML-bearing Office/ZIP artifacts; binary patterns; exact ignored QA values when available','scans':scans,'findings':findings,'result':'FAIL' if findings else 'PASS','matchedValues':'Never printed; Gitleaks reports100% redacted'}
(out/'summary.json').write_text(json.dumps(result,indent=2));print(json.dumps(result,indent=2));print('Redacted local scan reports:',out)
if findings:raise SystemExit(1)
