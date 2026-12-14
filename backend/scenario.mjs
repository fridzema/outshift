// Mission VI vertical slice: three independent drivers under the bound starter policy. Disposable cluster only.
import assert from 'node:assert/strict'
import {spawn} from 'node:child_process'
import {once} from 'node:events'
import {setTimeout as wait} from 'node:timers/promises'
import {randomUUID as uid} from 'node:crypto'
import fs from 'node:fs'
import pg from 'pg'
const schema='slice_'+uid().replaceAll('-','')
const pool=new pg.Pool(process.env.DATABASE_URL?{connectionString:process.env.DATABASE_URL}:{host:'127.0.0.1',port:55437,user:'postgres',database:'postgres',password:fs.readFileSync('.data/key','utf8')})
await pool.query('CREATE SCHEMA '+schema)
const sql=async(t,a=[])=>{const c=await pool.connect();try{await c.query(`SET search_path TO ${schema}`);return (await c.query(t,a)).rows}finally{c.release()}}
let server
async function start(){
 const env={...process.env,NODE_ENV:'test',PORT:'4195',REGISTER_LIMIT:'50',PGOPTIONS:'-c search_path='+schema};delete env.GRANT_POLICY
 server=spawn(process.execPath,['server.mjs'],{env,stdio:['ignore','pipe','inherit']})
 assert.match(String((await once(server.stdout,'data',{signal:AbortSignal.timeout(8000)}))[0]),/Network ready/)
}
async function stop(){if(server.exitCode===null){server.kill();await once(server,'exit')}}
async function api(route,token,body,status=200,headers={}){
 const res=await fetch('http://127.0.0.1:4195/api/v1/'+route,{method:body?'POST':'GET',headers:{'X-Outshift':'1','Content-Type':'application/json',Authorization:'Bearer '+token,...headers},body:JSON.stringify(body)})
 const s=await res.json()
 if(status)assert.equal(res.status,status,route+' '+(body?.op||'')+' '+(s.error||''))
 return s
}
const act=(p,op,args={},status=200,key=uid())=>api('action',p.token,{key,op,...args},status)
const read=p=>api('state',p.token)
try{
 await start()
 const tag=Date.now()%1e6
 const [A,B,C]=await Promise.all(['Forge','Restorer','Hauler'].map(n=>api('register','',{name:n+tag,password:uid(),native:true})))
 // Onboarding: each new driver earns transferable cash only through verified NPC work.
 const onboard=async p=>{await act(p,'supply',{model:'alloy'});await act(p,'supply',{model:'alloy'});await act(p,'craft',{model:'sport'});return act(p,'contract')}
 for(const p of [A,C])assert.equal(((s)=>s.balance-s.bound)(await onboard(p)),5000)
 // Crew: A founds, invites C.
 const crew=(await act(A,'found',{name:'Slice '+tag})).crew.id
 await act(A,'invite',{name:C.name});await act(C,'join',{crew})
 // Player A: earned alloy into the press, offline across a backend restart, collected exactly once.
 for(let i=0;i<3;i++)await act(A,'supply',{model:'alloy'})
 let a=await act(A,'manufacture')
 assert.equal(a.boundMaterials,0)
 const job=a.jobs[0].id
 await stop();await wait(3200);await start()
 const collectKey=uid()
 const twice=await Promise.all([act(A,'collect',{job},0,collectKey),act(A,'collect',{job},0)])
 assert.equal(twice.filter(r=>!r.error).length,1)
 a=await read(A)
 const boxes=a.assets.filter(x=>x.model==='close6')
 assert.equal(boxes.length,1);assert.ok(!boxes[0].bound)
 const listing=(await act(A,'list',{asset:boxes[0].id,price:15000})).listings.find(l=>l.asset===boxes[0].id).id
 // Player B: damaged project, wins a competing purchase of A's gearbox, installs and restores under the same VIN.
 const kestrel=(await act(B,'project')).assets.find(x=>x.model==='kestrel')
 assert.deepEqual([kestrel.hp,kestrel.km],[36,184252])
 const race=await Promise.all([act(B,'buy',{listing},0),act(C,'buy',{listing},0)])
 assert.equal(race.filter(r=>!r.error).length,1)
 if(race[0].error){
  // The rival won; it resells the same UUID to B, which keeps the slice deterministic.
  const again=(await act(C,'list',{asset:boxes[0].id,price:15000})).listings.find(l=>l.asset===boxes[0].id).id
  await act(B,'buy',{listing:again})
 }
 await act(B,'install',{asset:boxes[0].id,vehicle:kestrel.id})
 let b=await act(B,'restore',{vehicle:kestrel.id})
 const car=b.assets.find(x=>x.id===kestrel.id)
 assert.equal(car.hp,92)
 assert.ok(b.assets.some(x=>x.id===boxes[0].id&&x.vehicle===kestrel.id))
 const vin=await read(B).then(s=>s.assets.filter(x=>x.id===kestrel.id||x.vehicle===kestrel.id).map(x=>x.model).sort())
 assert.deepEqual(vin,['close6','factory','kestrel','road'])
 // Player B commissions two rubber; Player C accepts and delivers earned rubber. The reply is dropped and retried.
 const order=(await act(B,'commission',{item:'rubber',quantity:2,price:2000})).orders.find(o=>o.item==='rubber').id
 await act(C,'accept',{order})
 for(let i=0;i<2;i++)await act(C,'buyResource',{model:'rubber'})
 const before=await read(C)
 const key=uid()
 await assert.rejects(api('action',C.token,{key,op:'deliver',order},0,{'X-Drop':'1'}))
 const receipt=await api('receipt?key='+key,C.token)
 assert.equal(receipt.status,'committed')
 const after=await act(C,'deliver',{order},200,key)
 assert.equal(after.balance-before.balance,2000)
 await act(C,'deliver',{order},409)
 assert.equal((await read(B)).resources.rubber.qty,2)
 // Social: crew contributions are permanent events; showcase is public, balances are private.
 await act(B,'showcase',{vehicle:kestrel.id})
 const view=await read(A)
 assert.equal(view.crews.find(c=>c.id===crew).score,2)
 assert.ok(view.shows.some(s=>s.id===kestrel.id&&s.hp===92))
 for(const p of view.players)assert.deepEqual(Object.keys(p).sort(),['cars','name','xp'])
 assert.ok(!JSON.stringify(view.shows).includes('balance'))
 // Structured provenance: the gearbox's life across three owners, and the restored car's estimate.
 const gear=(await api('provenance?asset='+boxes[0].id,A.token)).events.map(e=>e.kind).reverse()
 assert.deepEqual(gear.filter(k=>k!=='transferred'),['created','installed'])
 assert.ok(gear.filter(k=>k==='transferred').length>=1)
 const life=(await api('provenance?asset='+kestrel.id,C.token)).events
 assert.ok(life.some(e=>e.kind==='restored'&&e.detail.from===36&&e.detail.to===92&&e.actor===B.name&&e.op==='restore'))
 assert.ok(life.some(e=>e.kind==='installed'&&e.part===boxes[0].id&&e.op==='install'))
 assert.ok(!JSON.stringify(life).includes('balance'))
 const est=(await read(B)).assets.find(x=>x.id===kestrel.id)
 const parts=(await read(B)).assets.filter(x=>x.vehicle===kestrel.id).reduce((n,x)=>n+x.value,0)
 assert.ok(est.estimate&&est.value>parts)
 assert.equal(est.value-parts,Math.round(80000*(0.25+0.75*0.92)*Math.max(0.4,1-184252/400000)))
 await api('provenance?asset=nope',A.token,undefined,400)
 // Reconcile: wallets equal ledgers, escrow held matches, every part is owned with its vehicle, receipts settled once.
 assert.equal((await sql('SELECT id FROM players p WHERE balance<>(SELECT coalesce(sum(amount),0) FROM entries WHERE player=p.id) OR bound>balance')).length,0)
 assert.equal((await sql('SELECT id FROM escrow_held WHERE held<>CASE WHEN settled_at IS NULL THEN price ELSE 0 END')).length,0)
 assert.equal((await sql('SELECT c.id FROM assets c JOIN assets v ON v.id=c.vehicle WHERE c.owner<>v.owner OR c.consumed<>v.consumed')).length,0)
 assert.equal((await sql("SELECT count(*)::int n FROM transfers WHERE memo='Fulfilled '||$1",[order]))[0].n,1)
 assert.equal((await sql("SELECT count(*)::int n FROM production_jobs WHERE id=$1 AND output IS NOT NULL",[job]))[0].n,1)
 const skills=Object.fromEntries((await sql('SELECT p.name,array_agg(s.skill ORDER BY s.skill) k FROM skills s JOIN players p ON p.id=s.player GROUP BY p.name')).map(r=>[r.name,r.k]))
 assert.deepEqual([skills[A.name],skills[B.name]],[['manufacturing','trading'],['restoration']])
 assert.ok(skills[C.name].includes('logistics'))
 console.log('SLICE PASS onboarding, press across restart collected once, competing purchase, install, restoration under VIN, rubber contract, dropped reply recovered once, crew events, structured provenance, condition estimate, public showcase, private balances, ledger, escrow, bundles, skills')
}finally{await stop().catch(()=>{});await pool.query(`DROP SCHEMA ${schema} CASCADE`);await pool.end()}
