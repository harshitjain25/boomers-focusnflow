"""Render every final PDF and create labeled contact sheets for visual inspection."""
import pathlib,subprocess,json,math
from PIL import Image,ImageOps,ImageDraw
E=pathlib.Path(r'C:\MAD\proj02\boomers-focusnflow\evidence');D=E/'20_final_documents';O=E/'_support/render_qa/final';O.mkdir(parents=True,exist_ok=True)
pop=pathlib.Path(r'C:\Users\parsh\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\poppler\Library\bin')
pages=[]
for pdf in sorted(D.glob('*.pdf')):
 folder=O/pdf.stem;folder.mkdir(exist_ok=True)
 subprocess.run([str(pop/'pdftoppm.exe'),'-r','110','-png',str(pdf),str(folder/'page')],check=True,capture_output=True)
 for p in sorted(folder.glob('page-*.png'),key=lambda p:int(p.stem.split('-')[-1])):pages.append((p,pdf.stem[:2]+' page '+p.stem.split('-')[-1]))
def contacts(items,stem,cell=(650,960),cols=3,per=6):
 results=[]
 for start in range(0,len(items),per):
  block=items[start:start+per];out=Image.new('RGB',(cols*cell[0],math.ceil(len(block)/cols)*cell[1]),'#e0e5eb');draw=ImageDraw.Draw(out)
  for j,(p,label) in enumerate(block):
   im=Image.open(p).convert('RGB');im.thumbnail((cell[0]-16,cell[1]-42));x=(j%cols)*cell[0]+(cell[0]-im.width)//2;y=(j//cols)*cell[1]+32;out.paste(im,(x,y));draw.text(((j%cols)*cell[0]+8,(j//cols)*cell[1]+8),label,fill='#102b48')
  p=O/f'{stem}_{start//per+1:02}.png';out.save(p);results.append(p.relative_to(E).as_posix())
 return results
pdfcontacts=contacts(pages,'pdf_contacts')
X=json.loads((D/'screenshot_index.json').read_text());seen=set();images=[]
prefixes=['FCM-','ANALYTICS-004','ANALYTICS-005','ANALYTICS-006','ANALYTICS-007','PROFILE-007','PROFILE-008','PROFILE-009','PLANNER-007','ADV-008','ADV-009','GROUP-008','GROUP-010','CHAT-010','UI-004','UI-005','UI-006','UI-007','ROOM-008','ROOM-009','BUG-002']
for x in X:
 if x['Pixel SHA256'] in seen or x['Distribution'].startswith('PRIVATE') or not any(x['Screenshot ID'].startswith(v) for v in prefixes):continue
 seen.add(x['Pixel SHA256']);images.append((E/x['Relative path'],x['Screenshot ID'][:50]))
shotcontacts=contacts(images,'new_screenshot_contacts',cell=(520,1200),cols=4,per=8)
workbook=[(p,p.stem) for p in sorted((E/'_support/render_qa/workbooks').glob('*.png'))]
workbookcontacts=contacts(workbook,'workbook_contacts',cell=(1000,640),cols=2,per=6)
manifest={'pdfPagesRendered':len(pages),'pdfContacts':pdfcontacts,'newDistinctScreenshotsReviewed':len(images),'screenshotContacts':shotcontacts,'workbookRenderPanels':len(workbook),'workbookContacts':workbookcontacts,'review':'Pending visual inspection by Codex; update after viewing all contact sheets and detail panels.'}
(O/'visual_review_manifest.json').write_text(json.dumps(manifest,indent=2));print(json.dumps(manifest,indent=2))
