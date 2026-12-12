import assert from 'node:assert/strict';
import {before,after,test} from 'node:test';
import {readFileSync} from 'node:fs';
import {createRequire} from 'node:module';
const require=createRequire('C:/Users/parsh/AppData/Local/Temp/focusnflow-final-qa-20261211/test/firestore_rules/package.json');
const {initializeTestEnvironment,assertSucceeds,assertFails}=require('@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,updateDoc,deleteDoc}=require('firebase/firestore');
let env;
before(async()=>{
  env=await initializeTestEnvironment({projectId:'demo-focusnflow',firestore:{host:'127.0.0.1',port:8080,rules:readFileSync('C:/Users/parsh/AppData/Local/Temp/focusnflow-final-qa-20261211/firestore.rules','utf8')}});
});
after(async()=>await env?.cleanup());
test('QA profile private data is isolated between owner, second account and signed-out client',async()=>{
  const a=env.authenticatedContext('qa-profile-a').firestore(),b=env.authenticatedContext('qa-profile-b').firestore(),guest=env.unauthenticatedContext().firestore();
  await assertSucceeds(setDoc(doc(a,'users/qa-profile-a'),{displayName:'Fictional QA Owner',availability:[{weekday:1,startMinute:540,endMinute:660}]}));
  await assertSucceeds(getDoc(doc(a,'users/qa-profile-a')));
  await assertFails(getDoc(doc(b,'users/qa-profile-a')));
  await assertFails(updateDoc(doc(b,'users/qa-profile-a'),{displayName:'Blocked'}));
  await assertFails(getDoc(doc(guest,'users/qa-profile-a')));
});
test('QA task private data and modifications are isolated between accounts',async()=>{
  const a=env.authenticatedContext('qa-task-a').firestore(),b=env.authenticatedContext('qa-task-b').firestore();
  await assertSucceeds(setDoc(doc(a,'users/qa-task-a/tasks/fictional'),{title:'Fictional assignment',completed:false,durationMinutes:30}));
  await assertSucceeds(getDoc(doc(a,'users/qa-task-a/tasks/fictional')));
  await assertFails(getDoc(doc(b,'users/qa-task-a/tasks/fictional')));
  await assertFails(updateDoc(doc(b,'users/qa-task-a/tasks/fictional'),{completed:true}));
  await assertFails(setDoc(doc(b,'users/qa-task-a/tasks/forged'),{title:'Blocked'}));
});
test('QA rooms require sign-in and reject occupancy modification by ordinary clients',async()=>{
  await env.withSecurityRulesDisabled(async c=>setDoc(doc(c.firestore(),'rooms/qa-fictional-room'),{name:'QA Simulated Room',capacity:4,occupiedSeats:1}));
  const a=env.authenticatedContext('qa-room-a').firestore(),guest=env.unauthenticatedContext().firestore();
  await assertSucceeds(getDoc(doc(a,'rooms/qa-fictional-room')));
  await assertFails(getDoc(doc(guest,'rooms/qa-fictional-room')));
  await assertFails(updateDoc(doc(a,'rooms/qa-fictional-room'),{occupiedSeats:3}));
  await assertFails(setDoc(doc(a,'rooms/qa-forged-room'),{capacity:4}));
});
test('QA timer data stays separate across groups and removed members lose access',async()=>{
  await env.withSecurityRulesDisabled(async c=>{
    const db=c.firestore();
    for(const g of ['qa-timer-a','qa-timer-b']) {
      await setDoc(doc(db,`groups/${g}/members/qa-owner`),{role:'owner'});
      await setDoc(doc(db,`groups/${g}/timers/focus`),{status:'idle',durationSeconds:g.endsWith('a')?1500:600,remainingSeconds:g.endsWith('a')?1500:600,version:1});
    }
    await setDoc(doc(db,'groups/qa-timer-a/members/qa-member'),{role:'member'});
  });
  const a=env.authenticatedContext('qa-member').firestore();
  assert.equal((await assertSucceeds(getDoc(doc(a,'groups/qa-timer-a/timers/focus')))).data().remainingSeconds,1500);
  await assertFails(getDoc(doc(a,'groups/qa-timer-b/timers/focus')));
  await env.withSecurityRulesDisabled(async c=>deleteDoc(doc(c.firestore(),'groups/qa-timer-a/members/qa-member')));
  await assertFails(getDoc(doc(a,'groups/qa-timer-a/timers/focus')));
});
