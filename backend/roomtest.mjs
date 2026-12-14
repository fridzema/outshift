// Room admission and presence with real WebSocket clients against the room process. Disposable cluster only.
import assert from 'node:assert/strict'
import {spawn} from 'node:child_process'
import {once} from 'node:events'
import {setTimeout as wait} from 'node:timers/promises'
import {randomUUID as uid} from 'node:crypto'
import fs from 'node:fs'
import pg from 'pg'
const schema='room_'+uid().replaceAll('-','')
const pool=new pg.Pool(process.env.DATABASE_URL?{connectionString:process.env.DATABASE_URL}:{host:'127.0.0.1',port:55437,user:'postgres',database:'postgres',password:fs.readFileSync('.data/key','utf8')})
await pool.query('CREATE SCHEMA '+schema)
const env={...process.env,PORT:'4198',ROOM_PORT:'4199',GRANT_POLICY:'open',REGISTER_LIMIT:'50',PGOPTIONS:'-c search_path='+schema}
const api_=spawn(process.execPath,['server.mjs'],{env,stdio:['ignore','pipe','inherit']})
assert.match(String((await once(api_.stdout,'data'))[0]),/Network ready/)
const room=spawn(process.execPath,['room.mjs'],{env,stdio:['ignore','pipe','inherit']})
assert.match(String((await once(room.stdout,'data'))[0]),/Room ready/)
async function api(route,token,body,status=200){
 const res=await fetch('http://127.0.0.1:4198/api/v1/'+route,{method:body?'POST':'GET',headers:{'X-Outshift':'1','Content-Type':'application/json',Authorization:'Bearer '+token},body:JSON.stringify(body)})
 const s=await res.json()
 if(status)assert.equal(res.status,status,route+' '+(body?.op||'')+' '+(s.error||''))
 return s
}
function join(ticket){
 const ws=new WebSocket('ws://127.0.0.1:4199/room'),inbox=[]
 const closed=new Promise(r=>ws.addEventListener('close',e=>r({code:e.code,reason:e.reason})))
 ws.addEventListener('message',e=>inbox.push(JSON.parse(e.data)))
 const opened=new Promise(r=>ws.addEventListener('open',r))
 const until=async(f,ms=3000)=>{const end=Date.now()+ms;while(Date.now()<end){const m=inbox.findLast(f);if(m)return m;await wait(20)}throw new Error('timeout')}
 return {ws,inbox,closed,until,ready:opened.then(()=>ws.send(JSON.stringify({t:'hello',ticket}))),send:m=>ws.send(JSON.stringify(m))}
}
try{
 const t=Date.now()%1e6
 const P=await Promise.all(['Ava','Ben','Cyd','Dee','Eli','Fay'].map(n=>api('register','',{name:n+t,password:uid(),native:true})))
 const [A,B]=P
 const vin=A.assets.find(a=>a.kind==='vehicle').id
 const ticket=async(p,extra={})=>(await api('ticket',p.token,{room:'harbor',...extra})).ticket
 await api('ticket',A.token,{room:'harbor',vehicle:B.assets.find(a=>a.kind==='vehicle').id},409)
 await api('ticket',A.token,{room:'mall'},400)
 const ta=await ticket(A,{vehicle:vin})
 const a=join(ta);await a.ready
 const tb=await ticket(B)
 const b=join(tb);await b.ready
 // Both see each other; A's showcase is the verified configuration from PostgreSQL.
 const seen=await b.until(m=>m.t==='state'&&m.players.length===2)
 const shown=seen.players.find(p=>p.name===A.name).car
 assert.deepEqual([shown.id,shown.model,shown.parts.length],[vin,'vela',3])
 // Movement is validated for bounds and speed, then replicated.
 a.send({t:'move',x:0.5,z:0})
 await b.until(m=>m.t==='state'&&m.players.some(p=>p.name===A.name&&p.x===0.5))
 a.send({t:'move',x:50,z:0});assert.equal((await a.until(m=>m.t==='reject')).reason,'Out of bounds')
 a.send({t:'move',x:0.6,z:0});a.send({t:'move',x:-11,z:11});assert.equal((await a.until(m=>m.t==='reject'&&m.reason==='Too fast')).x,0.6)
 a.send({t:'emote',k:'wave'});await b.until(m=>m.t==='emote'&&m.name===A.name)
 // Replayed and forged tickets are refused.
 const replay=join(tb);await replay.ready;assert.equal((await replay.closed).code,4001)
 const forged=join('f'.repeat(64));await forged.ready;assert.equal((await forged.closed).code,4001)
 const stale=await ticket(B)
 await pool.query(`UPDATE ${schema}.room_tickets SET expires=now()-interval '1 second' WHERE used_at IS NULL`)
 const late=join(stale);await late.ready;assert.equal((await late.closed).code,4001)
 // B disconnects: presence clears. B reconnects with a fresh ticket.
 b.ws.close();await b.closed
 await a.until(m=>m.t==='state'&&m.players.length===1)
 const b2=join(await ticket(B));await b2.ready
 await a.until(m=>m.t==='state'&&m.players.length===2)
 // Blocked pairs cannot share the room.
 const [,,C,D,E,F]=P
 await api('action',C.token,{key:uid(),op:'block',name:A.name})
 const c=join(await ticket(C));await c.ready;assert.equal((await c.closed).reason,'Unavailable')
 // Capacity: four players, the fifth is refused.
 const d=join(await ticket(D));await d.ready;const e=join(await ticket(E));await e.ready
 await a.until(m=>m.t==='state'&&m.players.length===4)
 const f=join(await ticket(F));await f.ready;assert.equal((await f.closed).reason,'Room full')
 // Flooding is cut off; persistent state never changes.
 const before=(await pool.query(`SELECT sum(balance)::bigint s,count(*) n FROM ${schema}.players`)).rows[0]
 for(let i=0;i<40;i++)d.send({t:'ping'})
 assert.equal((await d.closed).code,4008)
 const after=(await pool.query(`SELECT sum(balance)::bigint s,count(*) n FROM ${schema}.players`)).rows[0]
 assert.deepEqual(after,before)
 for(const x of [a,b2,e])x.ws.close()
 // Two native Godot clients meet in the same room.
 const pw=[uid(),uid()],names=['Gia'+t,'Hal'+t]
 for(let i=0;i<2;i++)await api('register','',{name:names[i],password:pw[i],native:true})
 const godot=(role,i)=>new Promise(r=>{const g=spawn('./run.sh',['--headless','--script','room_test.gd'],{cwd:'..',env:{...process.env,NETWORK_URL:'http://127.0.0.1:4198',ROOM_URL:'ws://127.0.0.1:4199/room',ROOM_ROLE:role,ROOM_NAME:names[i],ROOM_PASSWORD:pw[i],ROOM_OTHER:names[1-i]},stdio:['ignore','pipe','pipe']});let out='';g.stdout.on('data',d=>out+=d);g.stderr.on('data',d=>out+=d);g.on('exit',code=>r({code,out}))})
 const runs=await Promise.all([godot('a',0),godot('b',1)])
 for(const r of runs){assert.equal(r.code,0,r.out);assert.match(r.out,/ROOM NATIVE PASS/);assert.doesNotMatch(r.out,/SCRIPT ERROR|ERROR:/)}
 for(const r of runs)console.log(r.out.match(/ROOM NATIVE PASS.*/)[0])
 // The full game client renders the room and meets a second native process. Graphical when CAPTURE_DIR is set.
 const vw=[uid(),uid()],vn=['Ivy'+t,'Jon'+t]
 for(let i=0;i<2;i++)await api('register','',{name:vn[i],password:vw[i],native:true})
 const flags=process.env.CAPTURE_DIR?['--audio-driver','Dummy','--resolution','1280x720']:['--headless']
 const proc=(script,role,i)=>new Promise(r=>{const g=spawn('./run.sh',[...flags,'--script',script],{cwd:'..',env:{...process.env,NETWORK_URL:'http://127.0.0.1:4198',ROOM_URL:'ws://127.0.0.1:4199/room',ROOM_ROLE:role,ROOM_NAME:vn[i],ROOM_PASSWORD:vw[i],ROOM_OTHER:vn[1-i]},stdio:['ignore','pipe','pipe']});let out='';g.stdout.on('data',d=>out+=d);g.stderr.on('data',d=>out+=d);g.on('exit',code=>r({code,out}))})
 const views=await Promise.all([proc('room_view_test.gd','a',0),new Promise(r=>setTimeout(r,1500)).then(()=>proc('room_test.gd','b',1))])
 for(const r of views){assert.equal(r.code,0,r.out);assert.doesNotMatch(r.out,/SCRIPT ERROR/)}
 console.log(views[0].out.match(/ROOM VIEW PASS.*/)[0])
 assert.match(views[0].out,/ROOM STATION PASS Service -> Works/)
 console.log(views[0].out.match(/ROOM STATION PASS.*/)[0])
 console.log('ROOM PASS ticket ownership, presence, verified showcase, bounds, speed, emote, replay, forged and expired tickets, disconnect, reconnect, block, capacity 4, flood cut-off, persistent state unchanged, two native Godot clients, rendered game client, walk-up station')
}finally{api_.kill();room.kill();await pool.query(`DROP SCHEMA ${schema} CASCADE`);await pool.end()}
