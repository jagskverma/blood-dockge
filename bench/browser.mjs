import {chromium} from '../.lab/node_modules/playwright/index.mjs'
import {readFileSync, writeFileSync,existsSync} from 'node:fs'
import {spawn} from 'node:child_process'
import {openSync} from 'node:fs'
import assert from 'node:assert/strict'
import {homedir} from 'node:os'
const executablePath=process.env.CHROME||homedir()+'/Library/Caches/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-mac-arm64/chrome-headless-shell'
const srv=await chromium.launchServer({executablePath,headless:true})
const browser=await chromium.connect(srv.wsEndpoint())
async function sample(kind){
 const proc=spawn('build/checks',['watch',String(srv.process().pid)],{stdio:['ignore',openSync('results/browser-'+kind+'.rss','w'),'inherit']})
 await p.waitForTimeout(3500)
 proc.kill('SIGTERM')
}
const p=await browser.newPage({viewport:{width:1280,height:800}})
p.setDefaultTimeout(12000)
p.on('pageerror',e=>console.error(e.message))
p.on('dialog',d=>d.accept())
const wait=s=>p.waitForFunction(s)
const click=s=>p.click(s)
const msg=async s=>{await p.waitForFunction(x=>document.querySelector('#notice').textContent.includes(x),s,{timeout:85000}); console.log(s)}
const op=async (id,s)=>{await click('[data-op='+id+']');await msg(s)}
const own=()=>readFileSync('.lab/link','utf8').trim()
try {
 if(process.argv[2]==='ref'){
 await p.goto('http://127.0.0.1:49372')
 await p.locator('input[type=password]').waitFor()
 await p.locator('input').first().fill('localtest')
 await p.locator('input[type=password]').fill(readFileSync('.lab/password','utf8').trim())
 await p.locator('input[type=password]').press('Enter')
 await p.getByText('qlsignal',{exact:true}).first().click()
 await p.waitForTimeout(2200)
 await p.screenshot({path:'results/dockge.png'})
 console.log('Dockge project page',await p.title())
 await sample('ref')
 }else if(process.argv[2]==='app'){
 await p.goto(own())
 await p.waitForSelector('#controls button:enabled')
 await click('#projects [data-stack=qlsignal]')
 await p.waitForSelector('.running')
 await wait(()=>document.querySelector('pre').textContent.includes('ready'))
 await p.evaluate(()=>scrollTo(0,0))
 await p.evaluate(()=>scrollTo(0,0));await p.screenshot({path:'results/project.png'})
 await sample('app')
 await p.setViewportSize({width:390,height:844})
 await p.screenshot({path:'results/mobile.png',fullPage:true})
 }else{
 await p.goto(own())
 await p.waitForSelector('#controls button:enabled')
 await click('#projects [data-stack=qlsignal]');await p.getByRole('heading',{name:'qlsignal'}).waitFor()
 assert.equal(await p.locator('#projects [title*="Check Preflight"]').count(),2)
 assert.equal(await p.locator('#projects [data-stack=qlsignal]').getAttribute('title').then(s=>s.includes('Preflight')),false)
 console.log('Two discovery warnings, clean signal project')
 await op('validate','validation passed')
 await op('start','start complete')
 await p.waitForSelector('.running')
 await wait(()=>document.querySelector('pre').textContent.includes('ready'))
 await p.evaluate(()=>scrollTo(0,0));await p.screenshot({path:'results/project.png'})
 await click('#atlas')
 await wait(()=>document.querySelector('article')?.textContent.includes('49221'))
 await p.screenshot({path:'results/graph.png'})
 await p.waitForSelector('#refresh:enabled');await click('article button')
 await op('start','conflict')
 await click('#projects [data-stack=qlsignal]');await p.getByRole('heading',{name:'qlsignal'}).waitFor()
 await op('restart','restart complete')
 await op('update','update complete')
 await op('stop','stop complete')
 await p.waitForSelector('.exited')
 await click('#add')
 const name='qlui'+Date.now().toString().slice(-8)
 await p.fill('#name',name)
 const example=await p.inputValue('#source')
 await p.fill('#source','services:\n  invalid:\n    image: busybox\n    privileged: true\n')
 await op('validate','disabled')
 await p.fill('#source','services:\n  invalid:\n    image: busybox\n    ports: no\n')
 await op('validate','rejected')
 await p.fill('#source',example)
 await op('save','Saved')
 await p.fill('#source',example.replace('ready','persisted'))
 await op('save','Saved')
 await p.reload();await p.waitForSelector('#controls button:enabled')
 await click('#projects [data-stack='+name+']')
 await p.waitForFunction(()=>document.querySelector('#source').value.includes('persisted'))
 await p.waitForSelector('#refresh:enabled')
 await p.setViewportSize({width:390,height:844})
 await p.screenshot({path:'results/mobile.png',fullPage:true})
 assert(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth))
 const file='.lab/stacks/'+name+'/compose.yaml'
 writeFileSync(file,example)
 await op('save','file changed')
 assert.equal(readFileSync(file,'utf8'),example)
 const endpoint='http://127.0.0.1:49371/api'
 const post=(headers,action,name,text='')=>fetch(endpoint,{method:'POST',headers,body:JSON.stringify({action,name,text,revision:'',confirm:''})})
 const headers={'X-Quay':own().split('#')[1],Origin:'http://127.0.0.1:49371'}
 assert.equal((await post({},'list','')).status,403)
 assert.equal((await post({...headers,Origin:'http://example.invalid'},'list','')).status,403)
 for(const [action,id,text] of [['open','../bad',''],['validate','qlprobe','services:\n  secret: password'],['stop','qlsignal',''],['validate','qlprobe','services:\n  a:\n    image: busybox\n    volumes:\n      - /var/run/docker.sock:/sock']]){
   assert.equal((await (await post(headers,action,id,text)).json()).ok,false)
 }
 console.log('PASS UI, persistence, stale save, origin, token, path, secret, bind and confirmation checks',name)
 }
} catch(e){console.error((await p.locator('body').innerText()).slice(0,700));throw e}
finally{await browser.close();await srv.close()}
