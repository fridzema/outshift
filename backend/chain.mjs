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
 const bad=await pool.query('SELECT p.id FROM players p WHERE balance<>(SELECT sum(amount) FROM entries WHERE player=p.id)')
 assert.equal(bad.rowCount,0)
 console.log('CHAIN PASS salvage, tire and drivetrain chains, bound resource provenance, skill gate, atomic failure, wear yield, ledger')
}finally{server.kill();await pool.query(`DROP SCHEMA ${schema} CASCADE`);await pool.end()}
