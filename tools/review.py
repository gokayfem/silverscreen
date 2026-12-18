from playwright.sync_api import sync_playwright
from pathlib import Path
from PIL import Image,ImageStat,ImageChops
import sys,base64,io,json,hashlib,time
root=Path('.review');root.mkdir(exist_ok=True)
items=json.loads(Path('src/films.json').read_text())
with sync_playwright() as pw:
 b=pw.chromium.launch(channel='chrome')
 p=b.new_page()
 p.on('pageerror',lambda e: print(str(e)[:500],flush=True))
 p.goto('http://127.0.0.1:8097/tools/test.html')
 p.evaluate("""async()=>{let c=document.createElement('canvas');window.canvasTest=c;window.rt=await (await import('/build/engine.js')).engine(c)}""")
 failures=[]
 for row in items:
  k=row['id']
  if len(sys.argv)>1 and k not in sys.argv:continue
  f=Path('films',k+'.glsl')
  sha=hashlib.sha256(f.read_bytes()+Path('build/common.js').read_bytes()).hexdigest()
  if 'shotIndex' not in f.read_text(encoding='utf-8-sig') and 'filmTime' not in f.read_text(encoding='utf-8-sig'):continue
  stamp=root/(k+'.sha')
  if stamp.exists() and stamp.read_text()==sha:continue
  try:
   start=time.time()
   p.evaluate('async film=>await rt.load(film)',row)
   strip=Image.new('RGB',(1280,180))
   seq=[]
   for i,t in enumerate([2,10,17.5,27,0,6.95,13.92,20.95,29.95]):
    frame=p.evaluate("""t=>{rt.draw(t,640,360,1);return canvasTest.toDataURL('image/jpeg',.94).split(',')[1]}""",t)
    a=Image.open(io.BytesIO(base64.b64decode(frame))).convert('RGB')
    if i<4:strip.paste(a.resize((320,180)),(320*i,0))
    seq.append(a.convert('L').resize((160,90)))
   strip.save(root/(k+'.jpg'),quality=94)
   print(k,round(time.time()-start,1),[round(ImageStat.Stat(x).stddev[0],1) for x in seq],flush=True)
   stamp.write_text(sha)
  except Exception as e:failures.append(k);print(k,'FAIL',str(e)[:500],flush=True)
 b.close()
 if failures:sys.exit(1)
