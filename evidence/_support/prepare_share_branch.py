"""Copy only nonignored evidence into a new, independent publication workspace."""
import pathlib,subprocess,json,shutil,re,urllib.parse,datetime
R=pathlib.Path(r'C:\MAD\proj02\boomers-focusnflow');E=R/'evidence';P=pathlib.Path(r'C:\Users\parsh\AppData\Local\Temp\focusnflow-evidence-publish-20261211')
if P.exists():raise SystemExit('Publication workspace already exists; review before reuse.')
P.mkdir();paths=[x.decode() for x in subprocess.check_output(['git','ls-files','--others','--exclude-standard','-z','--','evidence/'],cwd=R).split(b'\0') if x]
copied=[];omitted=[]
for rel in paths:
 if rel.endswith('renderer_probe.docx'):omitted.append({'path':rel,'reason':'Unverified renderer capability probe, not submission evidence'});continue
 p=R/rel;t=P/rel;t.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(p,t);copied.append(rel)
private=[{'path':p.relative_to(R).as_posix(),'reason':'Private binary/credential/notification original or internal preview; Git-ignored'} for p in E.rglob('*') if p.is_file() and p.relative_to(R).as_posix() not in paths]
# Replace links to deliberately omitted private artifacts; leave authentic source data unchanged.
changed=[]
for p in (P/'evidence').rglob('*.md'):
 text=p.read_text(encoding='utf-8-sig');replaced=[]
 def link(m):
  raw=m[2].strip('<> ')
  if re.match(r'^[a-zA-Z]+://|^#',raw):return m[0]
  dest=p.parent/urllib.parse.unquote(raw.split('#',1)[0])
  if dest.exists():return m[0]
  if pathlib.Path(raw).suffix.lower() in ['.apk','.aab','.mp4'] or 'SESSION-002' in raw or 'renderer_probe.docx' in raw:
   replaced.append(raw);return m[1]+' (retained privately; excluded from this share branch)'
  raise RuntimeError('Unexpected missing portable reference in '+p.relative_to(P).as_posix()+': '+raw)
 text=re.sub(r'\[([^\]]*)\]\(([^)]+)\)',link,text)
 if replaced:p.write_text(text,encoding='utf8');changed.append({'file':p.relative_to(P).as_posix(),'privateLinksReplaced':len(replaced)})
(P/'README.md').write_text('''# FocusNFlow final verification evidence

Shareable QA evidence for Harshit Jain and Parsh Jadon. Tested application main: [`ba2c4b6`](https://github.com/harshitjain25/boomers-focusnflow/commit/ba2c4b64cbb272f30ff76642f231fad7ac7834d4),11 December2026.

- [Evidence master index](evidence/README.md)
- [Executive QA summary](evidence/20_final_documents/14_Executive_QA_Summary.pdf)
- [Remaining hands-on tests](evidence/20_final_documents/MANUAL_TESTS_REMAINING.md)
- [Sharing scope and security checks](evidence/00_project_requirements/sharing_scope.json)

This evidence-only branch has independent history. Existing application history includes tracked Firebase client keys, which the standing publishing instruction prohibits republishing. The branch contains no application code/history, APKs, credentials, raw videos, internal render previews, or the original screenshot with an unrelated phone notification. Those artifacts remain local. Reports describe the preceding QA run; their no-commit/no-push statements refer to that verification period. Evidence publication happens afterward.

Results:278 unique automated PASS;94 agent-operated Android cases(90 PASS,4 FAIL);272 scoped requirement passes;150 original capture records(160 image encodings), including one private original excluded here. Verdict:NOT READY - FIXES REQUIRED. See the registers for scope, provenance and limitations.

For future commits, install Python with pypdf and Gitleaks, then run `git config core.hooksPath .githooks`. Set `FNF_QA_PYTHON`/`FNF_GITLEAKS_BIN` if executables are outside PATH. Hooks check staged content, reachable history and expanded PDF/Office artifacts before commit/push. Hooks fail closed when a required scanner is absent.
''',encoding='utf8')
(P/'.githooks').mkdir()
for hook in ['pre-commit','pre-push']:(P/'.githooks'/hook).write_bytes(('#!/bin/sh\nset -eu\nqa_python="${FNF_QA_PYTHON:-python}"\nexec "$qa_python" evidence/_support/publication_guard.py '+hook+'\n').encode())
(P/'.gitattributes').write_bytes(b'* -text\n*.png binary\n*.jpg binary\n*.jpeg binary\n*.pdf binary\n*.xlsx binary\n*.docx binary\n')
(P/'.gitleaks.toml').write_text('''title = "FocusNFlow evidence publication checks"
[extend]
useDefault = true
[[rules]]
id = "firebase-client-key-standing-policy"
description = "Client configuration keys are prohibited by standing user instruction"
regex = '''+"'''AIza[0-9A-Za-z_-]{35}'''"+'''
keywords = ["AIza"]
''',encoding='utf8')
(P/'.gitignore').write_text('*.apk\n*.aab\n*.mp4\n**/private/\n**/render_qa/\n**/node_modules/\n**/__pycache__/\n',encoding='utf8')
scope={'preparedAt':datetime.datetime.now(datetime.timezone.utc).isoformat(),'applicationTestedCommit':'ba2c4b64cbb272f30ff76642f231fad7ac7834d4','branch':'qa/final-verification-evidence-ba2c4b6','history':'Independent evidence-only root commit; no application ancestors','sourceEvidenceFilesCopied':len(copied),'excludedCounts':{'ignoredPrivateOrInternalFiles':len(private),'nonEvidenceProbe':len(omitted)},'exclusions':['All APK/AAB binaries','Ignored QA passwords/tokens/private identifiers','Internal rendering previews/node modules','Two raw videos without full privacy review','SESSION-002_local_accepted.png with unrelated notification','Renderer capability probe'],'authenticEvidence':'Copied screenshots, PDFs, workbooks and logs retain their original bytes; Markdown links to private-only artifacts are replaced with clear exclusion notices.','adjustedMarkdownLinks':changed,'securityChecks':'Gitleaks and staged/history artifact guard must pass before commit and push; redacted results retained separately.','excludedPrivateImageIndexEntry':'Retained in screenshot index as PRIVATE; file intentionally absent from this branch.'}
(P/'evidence/00_project_requirements/sharing_scope.json').write_text(json.dumps(scope,indent=2));print(json.dumps({'publicationWorkspace':str(P),'copiedFiles':len(copied),'omittedPrivateInternalFiles':len(private),'adjustedMarkdownFiles':len(changed)}))
