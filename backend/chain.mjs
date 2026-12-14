// Production chains, resource provenance and skill gates. Disposable cluster only.
import assert from 'node:assert/strict'
import {spawn} from 'node:child_process'
import {once} from 'node:events'
import {randomUUID as uid} from 'node:crypto'
import fs from 'node:fs'
import pg from 'pg'
const schema='chain_'+uid().replaceAll('-','')
const pool=new pg.Pool(process.env.DATABASE_URL?{connectionString:process.env.DATABASE_URL}:{host:'127.0.0.1',port:55437,user:'postgres',database:'postgres',password:fs.readFileSync('.data/key','utf8')})
await pool.query('CREATE SCHEMA '+schema)
const server=spawn(process.execPath,['server.mjs'],{env:{...process.env,PORT:'4194',REGISTER_LIMIT:'50',PGOPTIONS:'-c search_path='+schema},stdio:['ignore','pipe','inherit']})
async function api(route,token,body,status=200){
 const res=await fetch('http://127.0.0.1:4194/api/v1/'+route,{method:body?'POST':'GET',headers:{'X-Outshift':'1','Content-Type':'application/json',Authorization:'Bearer '+token},body:JSON.stringify(body)})
 const s=await res.json()
 if(status)assert.equal(res.status,status,route+' '+(body?.op||'')+' '+(s.error||''))
 return s
}
const act=(p,op,args={},status=200)=>api('action',p.token,{key:uid(),op,...args},status)
try{
 assert.match(String((await once(server.stdout,'data',{signal:AbortSignal.timeout(8000)}))[0]),/Network ready/)
 const P=await api('register','',{name:'Smith'+Date.now()%1e6,password:uid(),native:true})
 await pool.query(`SET search_path TO ${schema}`)
 // Salvage chain: strip the starter gearbox and tires. Bound parts give bound resources.
 const car=P.assets.find(a=>a.kind==='vehicle').id
 let s
 for(const slot of ['gearbox','tires']){
  const part=P.assets.find(a=>a.slot===slot).id
  await act(P,'remove',{asset:part})
  s=await act(P,'dismantle',{asset:part})
 }
 assert.deepEqual([s.resources.steel,s.resources.rubber],[{qty:2,bound:2},{qty:2,bound:2}])
 assert.equal(s.skills.mechanics,2)
 assert.match((await act(P,'dismantle',{asset:P.assets.find(a=>a.slot==='tires').id},409)).error,/Remove and unlist/)
 // Tire chain with one dealer rubber: bound inputs bind the output.
 await act(P,'buyResource',{model:'rubber'})
 s=await act(P,'fabricate',{model:'slide'})
 const slide=s.assets.find(a=>a.model==='slide')
 assert.ok(slide.bound&&slide.history.some(h=>h.startsWith('Fabricated')))
 assert.equal(s.resources.rubber.qty,0)
 // Drivetrain chain: RS needs Manufacturing 3, unlocked by verified fabrication.
 await act(P,'fabricate',{model:'rs'},409)
 for(let i=0;i<2;i++)await act(P,'buyResource',{model:'steel'})
 await act(P,'supply',{model:'alloy'})
 s=await act(P,'fabricate',{model:'tour6'})
 assert.ok(s.assets.some(a=>a.model==='tour6'))
 assert.equal(s.skills.manufacturing,2)
 for(let i=0;i<5;i++)await act(P,'buyResource',{model:'steel'})
 s=await act(P,'fabricate',{model:'slide'},409)
 assert.match(s.error,/Need 3 rubber/)
 for(let i=0;i<3;i++)await act(P,'buyResource',{model:'rubber'})
 await act(P,'fabricate',{model:'slide'})
 for(let i=0;i<2;i++)await act(P,'buyResource',{model:'electronics'})
 s=await act(P,'fabricate',{model:'rs'})
 assert.equal(s.assets.filter(a=>a.model==='rs').length,1)
 assert.equal(s.resources.electronics.qty,0)
 // Failed fabrication leaves inputs untouched; worn parts return half.
 const before=(await api('state',P.token)).resources
 await act(P,'fabricate',{model:'rs'},409)
 assert.deepEqual((await api('state',P.token)).resources,before)
 const engine=s.assets.find(a=>a.slot==='engine'&&a.vehicle===car).id
 await act(P,'remove',{asset:engine})
 await pool.query('UPDATE assets SET hp=40 WHERE id=$1',[engine])
 s=await act(P,'dismantle',{asset:engine})
 assert.deepEqual([s.resources.steel.qty-before.steel.qty,s.resources.electronics.qty],[1,0])
 await act(P,'fabricate',{model:'nitro'},400)
 await act(P,'buyResource',{model:'gold'},400)
 // Contracts: creator-chosen material and component deliverables, limits, races and escrow.
 const [C,X,Y]=await Promise.all(['Client','Haul','Rival'].map(n=>api('register','',{name:n+Date.now()%1e6,password:uid(),native:true})))
 await act(C,'commission',{item:'steel',quantity:21,price:500},400)
 await act(C,'commission',{item:'rs',quantity:2,price:500},400)
 await act(C,'commission',{item:'gold',quantity:1,price:500},400)
 await act(C,'commission',{item:'steel',quantity:3,price:99},400)
 let c=await act(C,'commission',{item:'steel',quantity:3,price:6000})
 const steelOrder=c.orders.find(o=>o.owner===C.id&&o.item==='steel').id
 c=await act(C,'commission',{item:'tour6',quantity:1,price:9000})
 const partOrder=c.orders.find(o=>o.owner===C.id&&o.item==='tour6').id
 await act(C,'commission',{})
 await act(C,'commission',{},409)
 // Two contractors race to accept; exactly one wins.
 const won=await Promise.all([act(X,'accept',{order:steelOrder},0),act(Y,'accept',{order:steelOrder},0)])
 assert.equal(won.filter(r=>!r.error).length,1)
 const winner=won[0].error?Y:X
 for(let i=0;i<3;i++)await act(winner,'buyResource',{model:'steel'})
 assert.match((await act(winner,'deliver',{order:steelOrder},409)).error,/earned steel/)
 await pool.query('UPDATE stocks SET bound=0 WHERE player=$1',[winner.id])
 // Delivery races cancellation by the creator: one settlement only.
 const raced=await Promise.all([act(winner,'deliver',{order:steelOrder},0),act(C,'cancelOrder',{order:steelOrder},0)])
 assert.equal(raced.filter(r=>!r.error).length,1)
 assert.equal((await api('state',C.token)).resources.steel.qty,3)
 assert.equal((await act(winner,'deliver',{order:steelOrder},409)).error,'Order closed')
 // Component contract moves the exact part with history.
 await act(X===winner?Y:X,'accept',{order:partOrder})
 const maker=X===winner?Y:X
 await pool.query('UPDATE players SET materials=1,bound=0,bound_materials=0 WHERE id=$1',[maker.id])
 for(let i=0;i<2;i++)await act(maker,'buyResource',{model:'steel'})
 await pool.query('UPDATE stocks SET bound=0 WHERE player=$1',[maker.id])
 const box=(await act(maker,'fabricate',{model:'tour6'})).assets.find(a=>a.model==='tour6')
 assert.ok(!box.bound)
 c=await act(maker,'deliver',{order:partOrder})
 assert.ok(!c.assets.some(a=>a.id===box.id))
 const got=(await api('state',C.token)).assets.find(a=>a.id===box.id)
 assert.ok(got&&got.history.some(h=>h.startsWith('Delivered under contract')))
 const esc=await pool.query("SELECT id FROM escrow_held WHERE held<>CASE WHEN settled_at IS NULL THEN price ELSE 0 END")
 assert.equal(esc.rowCount,0)
 const bad=await pool.query('SELECT p.id FROM players p WHERE balance<>(SELECT sum(amount) FROM entries WHERE player=p.id)')
 assert.equal(bad.rowCount,0)
 console.log('CHAIN PASS salvage, tire and drivetrain chains, bound resource provenance, skill gate, atomic failure, wear yield, contract terms, accept race, deliver-cancel race, earned-only delivery, component contract, escrow, ledger')
}finally{server.kill();await pool.query(`DROP SCHEMA ${schema} CASCADE`);await pool.end()}
