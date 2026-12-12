import fs from 'node:fs/promises';
import {Workbook,SpreadsheetFile} from '@oai/artifact-tool';
const root='C:/MAD/proj02/boomers-focusnflow/evidence';
const out=root+'/20_final_documents';
const summary=JSON.parse(await fs.readFile(out+'/qa_summary.json','utf8'));
const specs=[
 ['02_Test_Case_Register','Test cases','test_cases.json','Status'],
 ['03_Requirements_Traceability_Matrix','Requirements','requirements.json','Verification status'],
 ['07_Bug_and_Issue_Register','Issues','issues.json','Severity'],
];
const col=(i)=>{let s='';for(i++;i;i=Math.floor((i-1)/26))s=String.fromCharCode(65+(i-1)%26)+s;return s;};
await fs.mkdir(root+'/_support/render_qa/workbooks',{recursive:true});
for(const [name,sheetName,file,statusField] of specs) {
 const records=JSON.parse(await fs.readFile(out+'/'+file,'utf8'));
 const headers=Object.keys(records[0]);
 const wb=Workbook.create();
 const front=wb.worksheets.add('Overview');
 front.showGridLines=false;
 front.getRange('B2').values=[[name.replace(/^\d+_/,'').replaceAll('_',' ')]];
 front.getRange('B2').format.font={name:'Arial',size:15,bold:true};
 front.getRange('B4:C10').values=[['Verified commit',summary.commit.slice(0,7)],['Execution date','2026-12-11'],['Existing unique tests',summary.existingUniqueAutomatedTests],['Supplemental QA tests',5],['Unique automated tests',summary.totalUniqueAutomatedTests],['Android device cases executed',summary.manualDeviceTestsExecuted],['Distinct captures',summary.newScreenshotCount]];
 front.getRange('B4:C10').format.font={name:'Arial',size:11};
 front.getRange('B4:B10').format.columnWidth=30;
 front.getRange('C4:C10').format.columnWidth=24;
 front.getRange('B12:C12').values=[['Status','Record count']];
 front.getRange('B12:C12').format.fill='#17365D';front.getRange('B12:C12').format.font={name:'Arial',size:11,bold:true,color:'#FFFFFF'};
 const statuses= name.startsWith('07')?['Critical','High','Medium','Low']:['PASS','FAIL','BLOCKED','NOT TESTED','NOT IMPLEMENTED','NOT APPLICABLE'];
 const sheet=wb.worksheets.add(sheetName);sheet.showGridLines=false;
 const last=col(headers.length-1),end=records.length+4;
 sheet.getRange('A2').values=[[name.replace(/^\d+_/,'').replaceAll('_',' ')]];
 sheet.getRange('A2').format.font={name:'Arial',size:15,bold:true};
 sheet.getRange('A4:'+last+end).values=[headers,...records.map(r=>headers.map(h=>r[h]??''))];
 const grid=sheet.getRange('A4:'+last+end);grid.format.font={name:'Arial',size:10};grid.format.verticalAlignment='top';grid.format.wrapText=true;
 grid.format.columnWidth=38;
 sheet.getRange('A4:A'+end).format.columnWidth=22;
 sheet.getRange('B4:B'+end).format.columnWidth=24;
 sheet.getRange('A4:'+last+'4').format.fill='#17365D';
 sheet.getRange('A4:'+last+'4').format.font={name:'Arial',size:10,bold:true,color:'#FFFFFF'};
 sheet.getRange('A4:'+last+'4').format.horizontalAlignment='center';sheet.getRange('A4:'+last+'4').format.rowHeight=44;
 sheet.getRange('A5:'+last+end).format.autofitRows();
 for(let i=0;i<headers.length;i++){
   if(/Description|description|Actual|Remaining|Remarks|steps|Expected|Preconditions/.test(headers[i]))sheet.getRange(col(i)+'4:'+col(i)+end).format.columnWidth=65;
   if(/Status|Severity|Tester|date|Category|category/.test(headers[i]))sheet.getRange(col(i)+'4:'+col(i)+end).format.columnWidth=24;
 }
 sheet.getRange('A5:'+last+end).format.autofitRows();
 sheet.freezePanes.freezeRows(4);sheet.freezePanes.freezeColumns(2);
 const table=sheet.tables.add('A4:'+last+end,true,name.slice(3).replaceAll('_','')+'Table');table.showFilterButton=true;
 const si=headers.indexOf(statusField),sc=col(si);
 sheet.getRange(sc+'5:'+sc+end).dataValidation={rule:{type:'list',values:statuses}};
 for(const s of statuses){
   if(['FAIL','BLOCKED','NOT IMPLEMENTED','High','Critical'].includes(s))sheet.getRange(sc+'5:'+sc+end).conditionalFormats.add('containsText',{text:s,format:{fill:s==='BLOCKED'?'#FFF2CC':'#FCE4D6',font:{color:'#9C0006'}}});
 }
 for(let i=0;i<statuses.length;i++){
   const row=13+i;front.getRange('B'+row).values=[[statuses[i]]];
   front.getRange('C'+row).formulas=[[`=COUNTIFS('${sheetName}'!${sc}5:${sc}${end},B${row})`]];
 }
 front.getRange('B22').values=[['Counts include the recorded acceptance scope.']];
 front.getRange('B23').values=[['Linked acceptance rows do not add unique automated tests.']];
 front.getRange('B24').values=[['Source: machine logs, measured JSON and the verification brief.']];
 front.getRange('B22').format.columnWidth=66;front.getRange('B22:B24').format.font={name:'Arial',size:10,italic:true};
 wb.recalculate();
 const scan=await wb.inspect({kind:'match',searchTerm:'#REF!|#DIV/0!|#VALUE!|#NAME\\?|#NUM!|#NULL!',options:{useRegex:true,maxResults:20},summary:'Final formula scan'});
 await fs.writeFile(root+'/_support/render_qa/workbooks/'+name+'_inspection.json',scan.ndjson);
 const output=await SpreadsheetFile.exportXlsx(wb);await output.save(out+'/'+name+'.xlsx');
 const ranges=[['Overview','A1:D20'],[sheetName,'A2:F9'],[sheetName,`${col(Math.min(6,headers.length-1))}4:${last}7`]];
 for(let i=0;i<ranges.length;i++){
   const [sn,range]=ranges[i];const img=await wb.render({sheetName:sn,range,scale:1.25,format:'png'});
   await fs.writeFile(root+'/_support/render_qa/workbooks/'+name+'_'+i+'.png',new Uint8Array(await img.arrayBuffer()));
 }
 console.log(name+': exported '+records.length+' records with filter, frozen identifiers and validated statuses');
}
