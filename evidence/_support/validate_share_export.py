"""Validate authentic exported bytes and explain deliberate sharing-only changes."""
import pathlib,subprocess,json,re,urllib.parse,datetime
R=pathlib.Path(__file__).resolve().parents[2];S=pathlib.Path(r'C:\MAD\proj02\boomers-focusnflow');changed=[];broken=[];images=0;pdfs=0;books=0;compared=0;volatile=[]
staged=[p.decode() for p in subprocess.check_output(['git','ls-files','-z'],cwd=R).split(b'\0') if p]
allowed={'evidence/README.md','evidence/18_release_build/README.md','evidence/11_shared_focus_timer/synchronization/README.md'}
for rel in staged:
 b=subprocess.check_output(['git','show',':'+rel],cwd=R);p=R/rel
 if b!=p.read_bytes():raise RuntimeError('Staged bytes differ from export file: '+rel)
 if rel.startswith('evidence/') and (S/rel).exists():
  compared+=1;original=(S/rel).read_bytes()
  if b!=original and rel not in allowed:
   if rel=='evidence/00_project_requirements/qa_android17_emulator_stdout.txt' and original.startswith(b):volatile.append({'file':rel,'scope':'Authentic prefix snapshot; running emulator appended stdout after export'})
   else:changed.append(rel)
 if p.suffix.lower() in ['.png','.jpg','.jpeg'] and '_support' not in p.parts:images+=1
 if p.suffix=='.pdf':pdfs+=1
 if p.suffix=='.xlsx':books+=1
 if p.suffix=='.md':
  for target in re.findall(r'\]\(([^)]+)\)',p.read_text(encoding='utf-8-sig')):
   if re.match(r'^[a-zA-Z]+://|^#',target):continue
   if not (p.parent/urllib.parse.unquote(target.strip('<> ').split('#',1)[0])).exists():broken.append(rel+':'+target)
result={'checkedAt':datetime.datetime.now(datetime.timezone.utc).isoformat(),'stagedFileCountBeforeThisReportRefresh':len(staged),'sourceEvidenceFilesCompared':compared,'unexpectedByteChanges':changed,'allowedSharingOnlyChanges':sorted(allowed),'volatileLogSnapshots':volatile,'portableLinkErrors':broken,'publicImageFiles':images,'pdfReports':pdfs,'xlsxRegisters':books,'lineEndingPreservation':'Git attributes disable text conversion; staged bytes match export files. All screenshots/PDFs/workbooks retain original bytes. Root README/git settings/hooks are new sharing metadata.','result':'PASS' if not changed and not broken else 'FAIL'}
(R/'evidence/00_project_requirements/share_export_validation.json').write_text(json.dumps(result,indent=2));print(json.dumps(result,indent=2))
if changed or broken:raise SystemExit(1)
