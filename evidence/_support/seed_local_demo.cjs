// Fictional test fixtures for the existing local demo only. Never deploys.
const fs=require('node:fs');
const {createRequire}=require('node:module');
if(process.env.FIRESTORE_EMULATOR_HOST!=='127.0.0.1:8080'||process.env.FIREBASE_AUTH_EMULATOR_HOST!=='127.0.0.1:9099')throw new Error('Explicit localhost emulator endpoints required');
const req=createRequire('C:/Users/parsh/AppData/Local/Temp/focusnflow-final-qa-20261211/functions_sessions/package.json');
const {initializeApp}=req('firebase-admin/app');
const {getFirestore,FieldValue}=req('firebase-admin/firestore');
const {getAuth}=req('firebase-admin/auth');
initializeApp({projectId:'demo-focusnflow'});
const db=getFirestore(),auth=getAuth();
const root='C:/MAD/proj02/boomers-focusnflow/evidence';
const credentials=JSON.parse(fs.readFileSync(root+'/_support/private/test_accounts.json','utf8'));
async function main(){
 const users={};
 for(const alias of ['A','B','C']){
  try{users[alias]=await auth.createUser({email:credentials[alias].email,password:credentials[alias].password,displayName:'QA '+alias});}
  catch(e){if(e.code!=='auth/email-already-exists')throw new Error('Local auth fixture creation failed; credential details withheld');users[alias]=await auth.getUserByEmail(credentials[alias].email);}
 }
 await db.doc('courses/qa-cv').set({code:'QA CSC 8830',name:'Fictional Computer Vision',semester:'Fall 2026'});
 const group=db.doc('groups/qa-session-group');
 if(!(await group.get()).exists){
  const batch=db.batch();
  batch.set(group,{courseId:'qa-cv',name:'QA Local Session Group',capacity:2,memberCount:1,membershipVersion:0,createdAt:FieldValue.serverTimestamp()});
  batch.set(group.collection('private').doc('details'),{ownerId:users.A.uid,description:'Fictional local-only final acceptance fixture. Account A owns, B joins, C remains outsider.'});
  batch.set(group.collection('members').doc(users.A.uid),{role:'owner',joinedAt:FieldValue.serverTimestamp()});
  await batch.commit();
 }
 fs.writeFileSync(root+'/_support/private/local_aliases.json',JSON.stringify(Object.fromEntries(Object.entries(users).map(([a,u])=>[a,u.uid])),null,2));
 fs.writeFileSync(root+'/00_project_requirements/local_test_data_manifest.json',JSON.stringify({environment:'Local Firebase emulator',project:'demo-focusnflow',group:'qa-session-group',name:'QA Local Session Group',capacity:2,courseId:'qa-cv',accounts:{A:'owner',B:'joining member',C:'nonmember'},fixtureOrigin:'Local Admin SDK seeding; does not count as UI creation verification'},null,2));
 console.log('Seeded local-only fictional course, three account aliases and QA group. Credential and UID values withheld.');
}
main().catch(()=>{console.error('Local fixture setup failed; sensitive details withheld.');process.exitCode=1;});
