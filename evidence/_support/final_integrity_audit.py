"""Non-secret final source/device provenance and portable-link audit."""
import pathlib,subprocess,json,hashlib,datetime,re,urllib.parse
R=pathlib.Path(r'C:\MAD\proj02\boomers-focusnflow');E=R/'evidence';Q=pathlib.Path(r'C:\Users\parsh\AppData\Local\Temp\focusnflow-final-qa-20261211')
def git(cwd,*args):return subprocess.check_output(['git',*args],cwd=cwd,text=True,stderr=subprocess.PIPE).rstrip()
baseline=json.loads((E/'00_project_requirements/original_worktree_hashes.json').read_text(encoding='utf-8-sig'))
changed=[];missing=[]
for item in baseline:
 p=R/item['path']
 if not p.exists():missing.append(item['path'])
 elif hashlib.sha256(p.read_bytes()).hexdigest().lower()!=item['sha256'].lower():changed.append(item['path'])
initial=(E/'00_project_requirements/initial_git_status.txt').read_text().splitlines()
status=git(R,'status','--porcelain=v1','--untracked-files=normal').splitlines()
tracked=[x for x in status if not x.startswith('??')]
expected='ba2c4b64cbb272f30ff76642f231fad7ac7834d4';remote=git(Q,'rev-parse','origin/main');head=git(Q,'rev-parse','HEAD')
fact={'checkedAt':datetime.datetime.now(datetime.timezone.utc).isoformat(),'originalHead':git(R,'rev-parse','HEAD'),'expectedOriginalHead':'55b12073f8fc4d7d26178afd2c7d73d255898ec8','originalBranch':git(R,'branch','--show-current'),'originalTrackedFileBaselineCount':len(baseline),'trackedFileHashChanges':changed,'missingTrackedFiles':missing,'initialTrackedStatus':initial,'finalTrackedStatus':tracked,'trackedStatusPreserved':sorted(initial)==sorted(tracked),'finalUntrackedStatus':[x for x in status if x.startswith('??')],'isolatedHead':head,'lastFetchedOriginMain':remote,'finalMainMatchesTestedCommit':head==remote==expected,'isolatedStatus':git(Q,'status','--porcelain=v1'),'actions':'Latest main pulled with fast-forward in isolated checkout; final fetch only. No app edits, commits, pushes, merges, rule deployments or billing changes performed by QA agent.','scope':'Comparison covers every original tracked baseline file; new permanent QA deliverables are under evidence.'}
(E/'00_project_requirements/final_integrity_audit.json').write_text(json.dumps(fact,indent=2))
print(json.dumps({k:fact[k] for k in ['originalTrackedFileBaselineCount','trackedFileHashChanges','missingTrackedFiles','trackedStatusPreserved','finalUntrackedStatus','finalMainMatchesTestedCommit','isolatedStatus']}))
if changed or missing or not fact['trackedStatusPreserved'] or not fact['finalMainMatchesTestedCommit']:raise SystemExit('Integrity condition requires review')
