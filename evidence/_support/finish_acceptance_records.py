"""Add completed final-main scenarios and exact automated-assertion mappings."""
import json,pathlib
E=pathlib.Path(r'C:\MAD\proj02\boomers-focusnflow\evidence');D=E/'20_final_documents'
p=D/'additional_device_cases.json';rows=json.loads(p.read_text());commit='ba2c4b64cbb272f30ff76642f231fad7ac7834d4'
def add(name,feature,requirements,prefixes,steps,actual,**kw):
 if any(x['name']==name for x in rows):return
 rows.append(dict(name=name,feature=feature,requirements=requirements,prefixes=prefixes,steps=steps,actual=actual,commit=commit,**kw))
add('Availability can be removed and restored','User profile','FNF-07-006 FNF-10-007','PROFILE-008,PROFILE-009,PLANNER-007','Remove the QA Saturday availability; save; Generate; restore Saturday09:00-11:00 and save','Planner showed missing-availability guidance after removal; restored saved availability returned to the profile. Fictional QA settings only.')
add('Availability end before start is rejected','User profile','FNF-07-010','PROFILE-007','Try Monday09:00 start and08:00 end','Visible end-after-start validation prevented invalid availability.')
add('Planner recommendation opens course groups','Advanced planner','FNF-10-015 FNF-12-003','ADV-009,GROUP-008','Use Browse course groups from planner; switch MAD to Computer Vision; search QA group','Course-specific list changed; the existing QA group was found under Computer Vision. No recommendation-ranking accuracy beyond course navigation claimed.')
add('Live group and chat persist after final-main restart','Course groups and chat','FNF-12-016 FNF-13-014','GROUP-008,CHAT-010','Restart final-main phone; reopen CV QA group and its chat','QA group still existed with1/5 membership; prior fictional offline message003 and soft-deletion placeholders remained.')
add('Long task list preserves all25 rows while scrolling','Study tasks','FNF-17-031 FNF-17-019','UI-004,UI-005','Create25 authenticated create-only QA C fixtures, then inspect overlapping scrolls through the Android planner','All25 task numbers observed across5 scrolls; top/bottom captured. Fixture preparation used REST, not UI creation; no large-input planning latency claimed.')
add('Room cached data is marked unverified offline','Room discovery','FNF-11-015 FNF-11-016 FNF-17-027 FNF-17-028','ROOM-008','Disable only QA emulator Wi-Fi/data; inspect Rooms; restore both','Cached list remained with Showing cached or unconfirmed data and Current availability is unverified. Restored network; no error injection beyond disconnection.')
add('GSU reservations button hands off public URL','Room discovery','FNF-11-017','ROOM-009','Tap Open GSU Reservations; use signed-out emulator Chrome','Chrome address bar showed rooms.library.gsu.edu/reserve/atlanta over secure connection. Booking, campus login and external service availability not tested.')
add('Independent nonmember C cannot enter private timer','Shared Focus Timer','FNF-15-003','GROUP-010','Open ownerA QA group as fictional C without joining','Only public capacity and Join Group shown; private details/group activities gated. No unauthorized timer content or controls shown.')
if (E/'16_ui_and_usability/long_group_list_results.json').exists():
 result=json.loads((E/'16_ui_and_usability/long_group_list_results.json').read_text())
 if result['result']=='PASS':add('Large local group list preserves all25 filtered rows','Course groups','FNF-17-032 FNF-17-019','UI-006,UI-007','Seed25 local-only Admin fixtures; search QA Stress Group; inspect overlapping Android scrolls','All25 fictional groups observed in filtered local list; top/bottom captured. Does not verify UI group creation or production scale.',env='Local Firebase emulator debug build')
add('Availability removal has an accessible label','Accessibility','FNF-17-024','PROFILE-008','Inspect Android accessibility node for profile availability remove button','Remove button has empty text and empty content-desc; source IconButton has no tooltip. BUG-005. TalkBack spoken output and full accessibility audit not executed.',status='FAIL',severity='Low')
p.write_text(json.dumps(rows,indent=2),encoding='utf8')
# Each mapping is bounded by assertions already executed in final-main machine logs.
m={}
def mapto(rids,ids,scope):
 for rid in rids.split():m[rid]={'ids':ids.split(),'scope':scope}
mapto('FNF-08-007 FNF-08-012 FNF-08-013 FNF-10-004','AUTO-QA-005','Supplemental pure-Dart scheduler scenarios exercised multiple prerequisites, overdue inputs, circular dependencies and unscheduled reason records. This is calculation evidence, not Android input-boundary acceptance.')
mapto('FNF-10-001 FNF-10-002 FNF-10-003','AUTO-FL-034','Existing unit assertions identify overdue, tight and other deadline-risk warnings. Android warning appearance was not separately captured.')
mapto('FNF-10-020','AUTO-FB-037','Local Firebase integration asserts only the owner can read/replace the current saved plan. No deployed production-rule parity claim.')
mapto('FNF-11-006','AUTO-FL-133','Room widget asserts fresh available status/free seats using test fixtures; observed live rooms remained stale/unknown.')
mapto('FNF-11-007','AUTO-FL-153','Room widget asserts full-room status using a fixture; not a fresh live occupancy observation.')
mapto('FNF-12-007','AUTO-FB-025','Local integration asserts duplicate membership cannot increase count.')
mapto('FNF-12-008','AUTO-FB-026 AUTO-FB-035 AUTO-FL-144','Local backend and widget assert full/over-capacity rejection; no live final-seat race performed.')
mapto('FNF-12-009','AUTO-FB-027','Local concurrent last-seat test permits exactly one successful join.')
mapto('FNF-12-011','AUTO-FB-028 AUTO-FB-029 AUTO-FB-030 AUTO-FB-031','Local rules deny count manipulation, standalone memberships, self-promotion and member removal by a member.')
mapto('FNF-13-003','AUTO-FL-017 AUTO-FL-018 AUTO-FB-007','Model and local integration verify stable timestamp/ID ordering and pending-after-confirmed ordering.')
mapto('FNF-13-006','AUTO-FL-010','Existing model test rejects empty/whitespace messages; no separate Android keyboard-boundary capture.')
mapto('FNF-13-007','AUTO-FL-011 AUTO-FL-012 AUTO-FB-005','Exact accepted length and oversized rejection tested in model/local rules; not a long Android typing session.')
mapto('FNF-13-013','AUTO-FL-016 AUTO-FB-009 AUTO-FB-010','Model/local rules deny deletion of another sender message and hard delete/restore.')
mapto('FNF-13-022','AUTO-FL-002 AUTO-FB-056 AUTO-FB-057','Model and local Storage rules verify exact5MiB boundary and oversized denial.')
mapto('FNF-13-023','AUTO-FL-003 AUTO-FL-004 AUTO-FL-005 AUTO-FB-055','Model/local Storage assertions allow PNG/JPEG and reject unsupported/non-image data.')
mapto('FNF-13-024','AUTO-FB-058 AUTO-FB-059 AUTO-FB-060 AUTO-FB-062 AUTO-FB-063 AUTO-FB-064','Local Storage rules deny wrong-user, nonmember, signed-out, unlinked and removed-member image access.')
mapto('FNF-13-026','AUTO-FB-065 AUTO-FB-067','Soft-deleted attachment becomes inaccessible; direct file deletion is denied by local rules. This is supported soft-deletion semantics, not a physical object-erasure feature.')
mapto('FNF-14-009','AUTO-FL-141 AUTO-FL-142 AUTO-FL-143 AUTO-FL-145 AUTO-FL-146 AUTO-FL-147','Session model verifies end-before-start, zero/min/max duration boundaries. Android date/time picker editing remains separate.')
mapto('FNF-14-011','AUTO-FB-041','Local integration permits adjacent back-to-back sessions without overlap.')
mapto('FNF-14-013','AUTO-FB-040','Local concurrent overlapping acceptance test permits only one successful reservation.')
mapto('FNF-14-014','AUTO-FB-042 AUTO-FB-046','Local integration verifies repeated acceptance does not duplicate reservations and processed requests are immutable.')
mapto('FNF-14-015','AUTO-FL-195','Widget can check a pending request without resubmission; broader transport-failure retries not certified.')
mapto('FNF-14-016 FNF-14-018','AUTO-FB-044 AUTO-FB-045','Local integration denies nonmember/direct session mutations and revising another owner session.')
mapto('FNF-14-017','AUTO-FL-195 AUTO-FL-198','Widget exercises pending-request check and hides cached unverified private data; offline Android request submission was not performed.')
mapto('FNF-16-031','AUTO-FB-012 AUTO-FB-014 AUTO-FB-032 AUTO-FB-064 AUTO-QA-004','Local tests assert removed-member loss of chat/storage/timer access; live Android owner removal also gated group/chat. No production push-token revocation claim.')
(D/'precise_automated_mappings.json').write_text(json.dumps(m,indent=2),encoding='utf8')
print(json.dumps({'additionalInteractiveCases':len(rows),'preciseRequirementMappings':len(m)}))
