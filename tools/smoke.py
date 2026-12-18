from pathlib import Path
from playwright.sync_api import sync_playwright
import sys
Path('.review').mkdir(exist_ok=True)
base=sys.argv[1] if len(sys.argv)>1 else 'http://127.0.0.1:8097/'
with sync_playwright() as pw:
 b=pw.chromium.launch(channel='chrome')
 p=b.new_page(viewport={'width':1366,'height':768})
 p.on('pageerror',lambda e:print('FAIL',str(e)[:350],flush=True))
 p.on('console',lambda m:print(m.text[:450],flush=True) if m.type=='error' else None)
 p.goto(base)
 p.wait_for_selector('main.ready',timeout=120000)
 p.wait_for_timeout(650)
 p.screenshot(path='.review/main.png')
 print('ready',p.title(),flush=True)
 p.click('#play')
 p.wait_for_timeout(2500)
 print('clock',p.locator('time').first.text_content(),flush=True)
 p.keyboard.press('Space')
 p.click('#browse')
 p.wait_for_timeout(500)
 p.screenshot(path='.review/index.png')
 assert p.locator('#grid button').count()==50
 p.click('#grid button:nth-child(2)')
 p.wait_for_selector('main.ready',timeout=120000)
 p.wait_for_timeout(700)
 print('second',p.title(),flush=True)
 p.screenshot(path='.review/second.png')
 p.set_viewport_size({'width':390,'height':844})
 p.wait_for_timeout(700)
 p.screenshot(path='.review/mobile.png')
 print('finished',flush=True)
 b.close()
