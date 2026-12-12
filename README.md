# FocusNFlow final verification evidence

Shareable QA evidence for Harshit Jain and Parsh Jadon. Tested application main: [`ba2c4b6`](https://github.com/harshitjain25/boomers-focusnflow/commit/ba2c4b64cbb272f30ff76642f231fad7ac7834d4),11 December2026.

- [Evidence master index](evidence/README.md)
- [Executive QA summary](evidence/20_final_documents/14_Executive_QA_Summary.pdf)
- [Remaining hands-on tests](evidence/20_final_documents/MANUAL_TESTS_REMAINING.md)
- [Sharing scope and security checks](evidence/00_project_requirements/sharing_scope.json)

This evidence-only branch has independent history. Existing application history includes tracked Firebase client keys, which the standing publishing instruction prohibits republishing. The branch contains no application code/history, APKs, credentials, raw videos, internal render previews, or the original screenshot with an unrelated phone notification. Those artifacts remain local. Reports describe the preceding QA run; their no-commit/no-push statements refer to that verification period. Evidence publication happens afterward.

Results:278 unique automated PASS;94 agent-operated Android cases(90 PASS,4 FAIL);272 scoped requirement passes;150 original capture records(160 image encodings), including one private original excluded here. Verdict:NOT READY - FIXES REQUIRED. See the registers for scope, provenance and limitations.

For future commits, install Python with pypdf and Gitleaks, then run `git config core.hooksPath .githooks`. Set `FNF_QA_PYTHON`/`FNF_GITLEAKS_BIN` if executables are outside PATH. Hooks check staged content, reachable history and expanded PDF/Office artifacts before commit/push. Hooks fail closed when a required scanner is absent.
