// Protocol adapter only. Restrict mutations to the disposable field suite.
import {io} from '../.lab/node_modules/socket.io-client/build/esm-debug/index.js'
import {createInterface} from 'node:readline'
import {readFileSync} from 'node:fs'
import {once} from 'node:events'
import {setTimeout as sleep} from 'node:timers/promises'
import {stripVTControlCharacters} from 'node:util'
const [arm,workspace,services='']=process.argv.slice(2)
if(!['app','ref'].includes(arm)||! /^(raw|ql[bp]\d{3})$/.test(workspace)) throw Error('field workspace')
const ref=arm==='ref',base='.lab/holdout/',url='http://127.0.0.1:'+(ref?49372:49371)
let socket,token
const rev=new Map()
function send(...args){
 return new Promise((resolve,reject)=>socket.timeout(80000).emit(...args,(err,r)=>{
   if(err||!r?.ok) reject(Error(err?'timeout':'denied'))
   else resolve(r)
 }))
}
const agent=(...args)=>send('agent','',...args)
function reason(msg){
 for(const [s,r] of [['Sensitive','sensitive'],['disabled','disabled'],['plain block','syntax'],['simple lowercase','keys'],['short list','list-policy'],['Outside launch','launch-policy'],['Compose rejected','compose-invalid'],['Preflight','preflight'],['Compose failed','compose-failed'],['validation errors','preflight'],['project not found','missing']])
   if(msg.includes(s))return r
 return 'denied'
}
async function api(action,name='',text=''){
 const body={action,name,revision:rev.get(name)||'',text,confirm:name}
 const res=await fetch(url+'/api',{method:'POST',headers:{Origin:url,'X-Quay':token,'Content-Type':'application/json'},body:JSON.stringify(body),signal:AbortSignal.timeout(85000)})
 if(!res.ok)throw Error('http')
 const data=await res.json()
 if(!data.ok)throw Error(reason(data.message))
 return data
}
async function perform(op,name=workspace){
 if(op==='hello')return 'ready'
 if(op==='login'||op==='setup'){
   if(ref){
    let ok=false
    for(let i=0;i<250;i++){try{if((await fetch(url,{signal:AbortSignal.timeout(600)})).ok){ok=true;break}}catch{}await sleep(30)}
    if(!ok)throw Error('unavailable')
    socket=io(url,{transports:['websocket'],reconnection:false})
    await once(socket,'connect',{signal:AbortSignal.timeout(8000)})
    const pass=readFileSync(base+'password','utf8').trim()
    if(op==='setup')await send('setup','fieldtest',pass)
    await send('login',{username:'fieldtest',password:pass})
   }else token=readFileSync(base+'link','utf8').trim().split('#')[1]
   return perform('list')
 }
 if(op==='list'){
   let names
   if(ref){
     const pending=new Promise((resolve,reject)=>{
       const timer=setTimeout(()=>reject(Error('timeout')),30000)
       function recv(event,obj){if(event==='stackList'){socket.off('agent',recv);clearTimeout(timer);resolve(Object.keys(obj.stackList))}}
       socket.on('agent',recv)
     })
     await agent('requestStackList')
     names=await pending
   }else names=(await api('list')).names
   return names.filter(n=>workspace==='raw'?/^qlh\d{3}$/.test(n):n===workspace).sort().join(',')||'empty'
 }
 if(workspace==='raw'?!/^qlh\d{3}$/.test(name):name!==workspace)throw Error('scope')
 if(op==='open'||op==='save'){
   const raw=readFileSync(base+workspace+'/'+name+'/compose.yaml','utf8')
   if(op==='save'){
     if(workspace!=='raw')throw Error('scope')
     if(ref)await agent('saveStack',name,raw,'',false)
     else {const r=await api('save',name,raw); if(r.backend==='editor')return 'saved-editor'; if(r.backend==='managed')return 'saved-managed'}
     return 'saved'
   }
   let text
   if(ref)text=(await agent('getStack',name)).stack.composeYAML
   else {const r=await api('open',name);if(r.backend==='protected')return 'protected';rev.set(name,r.revision);text=r.text}
   return text===raw?'same':'different'
 }
 if(workspace==='raw')throw Error('scope')
 if(op==='status'){
    const ids=services.split(',')
    if(ref){
      const states=(await agent('serviceStatusList',name)).serviceStatusList
      return ids.every(s=>['running','healthy','starting'].includes(states[s]))?'running':'missing'
    }
    const html=(await api(op,name)).html
    return ids.every(s=>html.includes('<b>'+s+'</b></td><td><span class=\'running\''))?'running':'missing'
 }
 if(op==='logs'){
   const r=ref?await agent('terminalJoin','combined--'+name):await api('logs',name)
   const data=stripVTControlCharacters(String(ref?r.buffer:r.text))
   const lines=data.split(/\r?\n/).filter(line=>/^[^|]+\|\s*\S/.test(line))
   return (ref?'terminal':r.message)+(lines.length?'-records':'-empty')
 }
 if(!['start','stop','restart'].includes(op))throw Error('scope')
 if(ref){await agent(op+'Stack',name);return 'compose'}
 return (await api(op,name)).backend
}
for await(const line of createInterface({input:process.stdin})){
 try{console.log(await perform(...line.split(' ')))}
 catch(e){console.log('error-'+(/^[a-z-]+$/.test(e.message)?e.message:'transport'))}
}
socket?.disconnect()
process.exit(0)
