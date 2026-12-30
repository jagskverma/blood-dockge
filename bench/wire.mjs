// Thin adapter for the two different application protocols. One request per line.
import {io} from '../.lab/node_modules/socket.io-client/build/esm-debug/index.js'
import {createInterface} from 'node:readline'
import {readFileSync} from 'node:fs'
import {once} from 'node:events'
import {setTimeout as sleep} from 'node:timers/promises'
const ref=process.argv[2]==='ref', probe=process.argv[2]==='probe', cycle=process.argv[2]==='cycle', name=cycle?'qlcycleprobe':probe?'qltailprobe':'qlsignal'
const origin='http://127.0.0.1:'+(ref?49372:49371)
let socket,rev,token
function emit(...args){
 return new Promise((resolve,reject)=>socket.timeout(60000).emit(...args,(err,r)=>{
  if(err||!r?.ok)reject(Error(err?.message||r?.msg||'No response'))
  else resolve(r)
 }))
}
const agent=(...args)=>emit('agent','',...args)
async function api(action,confirm=name){
 const r=await fetch(origin+'/api',{method:'POST',headers:{Origin:origin,'X-Quay':token,'Content-Type':'application/json'},body:JSON.stringify({action,name,revision:rev||'',text:'',confirm})})
 if(!r.ok)throw Error('HTTP '+r.status)
 const data=await r.json()
 if(!data.ok)throw Error(data.message)
 return data
}
async function request(op){
 if(op==='hello')return 'ready'
 if(op==='login'||op==='setup'){
   if(ref){
    for(let i=0;i<200;i++){try{if((await fetch(origin,{signal:AbortSignal.timeout(600)})).ok)break}catch{}await sleep(30)}
    socket=io(origin,{transports:['websocket'],reconnection:false})
    await once(socket,'connect',{signal:AbortSignal.timeout(8000)})
    const password=readFileSync('.lab/password','utf8').trim(),username='localtest'
    if(op==='setup')await emit('setup',username,password)
    await emit('login',{username,password})
   }else token=readFileSync('.lab/link','utf8').trim().split('#')[1]
   return request('list')
 }
 if(op==='list'){
  let names
  if(ref){
    const list=new Promise(resolve=>{
     function take(e,obj){if(e==='stackList'){socket.off('agent',take);resolve(Object.keys(obj.stackList))}}
     socket.on('agent',take)
    })
    await agent('requestStackList')
    names=await list
  }else names=(await api(op)).names
  return names.sort().join(',')
 }
 if(op==='open'){
   let yaml
   if(ref)yaml=(await agent('getStack',name)).stack.composeYAML
   else{const a=await api('open');rev=a.revision;yaml=a.text}
   return yaml===readFileSync(cycle?'.lab/cycle-test/qlcycleprobe/compose.yaml':probe?'.lab/stream-test/qltailprobe/compose.yaml':'.lab/stacks/qlsignal/compose.yaml','utf8')?'same':'different'
 }
 if(op==='status'){
   if(ref)return (await agent('serviceStatusList',name)).serviceStatusList.pulse||'missing'
   return (await api(op)).html.includes("class='running'")?'running':'missing'
 }
 if(probe && (op==='tail'||op==='stopped')){
   const data=await api('logs')
   if(op==='stopped')return data.message==='snapshot' && data.text.includes('120')?'snapshot':'missing'
   return data.message==='live'?JSON.stringify(data.text):'missing'
 }
 if(op==='logs'){
   const result=ref?await agent('terminalJoin','combined--'+name):await api(op)
   if(!ref&&result.message!=='live')return 'fallback'
   const buf=ref?result.buffer:result.text
   return buf.includes('ready')?'ready':'missing'
 }
 if(cycle && op.startsWith('deny-')){
   try{await api(op.slice(5),op==='deny-stop'?'':name)}
   catch(e){return e.message}
   return 'allowed'
 }
 if(ref)await agent(op+'Stack',name)
 else return (await api(op)).backend
 return 'ok'
}
for await (const op of createInterface({input:process.stdin})){
 try{console.log(await request(op))}
 catch(e){console.error(op,e.message);console.log('ERROR');break}
}
socket?.disconnect()
process.exit(0)
