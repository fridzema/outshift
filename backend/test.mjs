// Run only against a disposable cluster. A new schema isolates each run.
import assert from 'node:assert/strict'
import {spawn} from 'node:child_process'
import {once} from 'node:events'
import {randomUUID as uid} from 'node:crypto'
import fs from 'node:fs'
import pg from 'pg'
import contract from './contract.json' with {type:'json'}
const schema='test_'+uid().replaceAll('-','')
const pool=new pg.Pool(process.env.DATABASE_URL?{connectionString:process.env.DATABASE_URL}:{host:'127.0.0.1',port:55437,user:'postgres',database:'postgres',password:fs.readFileSync('.data/key','utf8')})
const db=await pool.connect()
await db.query('CREATE SCHEMA '+schema)
await db.query('SET search_path TO '+schema)
let server
async function start(){
 server=spawn(process.execPath,['server.mjs'],{env:{...process.env,PORT:'4188',PGOPTIONS:'-c search_path='+schema},stdio:['ignore','pipe','inherit']})
 assert.match(String((await once(server.stdout,'data',{signal:AbortSignal.timeout(8000)}))[0]),/Network ready/)
}
async function stop(){
 if(server?.exitCode===null){server.kill();await once(server,'exit')}
}
async function api(route,token,body,status=200){
 const res=await fetch('http://127.0.0.1:4188/api/v1/'+route,{method:body?'POST':'GET',headers:{'X-Outshift':'1','Content-Type':'application/json',Authorization:'Bearer '+token},body:JSON.stringify(body)})
 const state=await res.json()
 if(status)assert.equal(res.status,status,route+' '+(body?.op||'')+' '+(state.error||''))
 if(!res.ok){assert.ok(state.error);return res.status}
 if(route!=='logout'){
  assert.equal(state.version,contract.version)
  for(const k of contract.state)assert.ok(k in state)
  for(const a of state.assets)for(const k of contract.asset)assert.ok(k in a)
  for(const p of state.players)assert.deepEqual(Object.keys(p).sort(),['cars','name','xp'])
 }
 return state
}
const act=(p,op,args={},status,key=uid())=>api('action',p.token,{key,op,...args},status)
const read=p=>api('state',p.token)
const credentials=name=>({name,password:uid(),native:true})
try{
 await start()
 const login=credentials('Alice')
 const [a,b,c]=await Promise.all([login,credentials('Bruno'),credentials('Cara')].map(data=>api('register','',data)))
 assert.equal(a.balance,100000)
 assert.equal(a.assets.length,4)
 assert.equal(a.ledger.length,1)
 await api('register','',login,409)
 await api('login','',credentials('Alice'),401)
 await api('state','',undefined,401)
 await act(a,'contract',{reward:500},400)
 await act(a,'craft',{model:'sport'},409)
 const supply=(p,model)=>act(p,'supply',{model})
 const car=p=>p.assets.find(x=>x.kind==='vehicle').id
 const vehicle=car(a)
 await act(b,'list',{asset:vehicle,price:1},409)
 await act(a,'list',{asset:vehicle,price:-1},400)
 await act(a,'list',{asset:vehicle,price:1e15},400)
 const rs=(await supply(a,'rs')).assets.find(x=>x.model==='rs').id
 await act(a,'install',{asset:rs,vehicle},409)
 for(let i=0;i<3;i++)await supply(a,'alloy')
 const asset=(await act(a,'craft',{model:'close6'})).assets.find(x=>x.model==='close6').id
 const listing=(await act(a,'list',{asset,price:9900})).listings[0].id
 await act(a,'install',{asset,vehicle},409)
 await act(b,'cancel',{listing},409)
 await api('logout',a.token,{})
 await api('state',a.token,undefined,401)
 const key=uid()
 const results=await Promise.all([b,c].map(p=>act(p,'buy',{listing},0,key)))
 assert.equal(results.filter(x=>x===409).length,1)
 const winner=results[0]===409?c:b
 const v=car(winner)
 await act(winner,'install',{asset,vehicle:v})
 await stop()
 await start()
 const replay=await act(winner,'buy',{listing},200,key)
 assert.equal(replay.balance,90100)
 assert.equal(replay.assets.find(x=>x.id===asset).vehicle,v)
 await act(winner,'buy',{listing},409)
 await act(winner,'supply',{model:'alloy'},409,key)
 const seller=await api('login','',login)
 assert.equal(seller.balance,83900)
 assert.equal(seller.notifications.length,1)
 assert.ok(!seller.assets.some(x=>x.id===asset))
 console.log('PASS auth, scoped profiles, ownership, forgery, escrow, competing buyers, API restart and replay')
 const offer=async price=>(await act(seller,'list',{asset:vehicle,price})).listings[0].id
 const expensive=await offer(100000)
 await act(winner,'buy',{listing:expensive},409)
 await act(seller,'remove',{asset:a.assets.find(x=>x.vehicle).id},409)
 await act(seller,'cancel',{listing:expensive})
 const fleet=await act(winner,'buy',{listing:await offer(1000)})
 assert.equal(fleet.assets.filter(x=>x.model==='vela').length,2)
 assert.equal(fleet.assets.filter(x=>x.vehicle===vehicle).length,3)
 await act(winner,'remove',{asset})
 await supply(seller,'alloy')
 const material=(await act(seller,'list',{asset:'alloy',price:1000})).listings[0].id
 assert.equal((await act(winner,'buy',{listing:material})).materials,1)
 for(let i=0;i<4;i++){
  await supply(seller,'alloy')
  await supply(seller,'alloy')
  await act(seller,'craft',{model:'sport'})
  await act(seller,'contract',{},i===3?409:200)
 }
 assert.equal((await read(seller)).xp,30)
 assert.equal((await db.query('SELECT id FROM players p WHERE balance<>(SELECT sum(amount) FROM entries WHERE player=p.id)')).rowCount,0)
 assert.equal((await db.query('SELECT id FROM entries GROUP BY id HAVING sum(amount)<>0')).rowCount,0)
 assert.equal((await db.query("SELECT id FROM listings WHERE status='sold'")).rowCount,3)
 // Seed a large garage and material board only in this isolated test schema.
 await db.query(`WITH cars AS (
 INSERT INTO assets(owner,kind,model,history) SELECT $1,'vehicle','vela','{}' FROM generate_series(1,60) RETURNING id,owner)
 INSERT INTO assets(owner,kind,model,history,slot,vehicle) SELECT owner,'component','road','{}','tires',id FROM cars`,[winner.id])
 await db.query("INSERT INTO listings(seller,price) SELECT $1,100 FROM generate_series(1,58)",[seller.id])
 const full=await read(winner)
 const page=async suffix=>(await fetch('http://127.0.0.1:4188/api/v1/state'+suffix,{headers:{Authorization:'Bearer '+winner.token,'X-Window':'1'}})).json()
 const first=await page('')
 assert.equal(first.fleetSize,62)
 for(const kind of ['assets','listings']){
  let current=first
  const ids=[]
  do{
   const rows=current[kind]
   assert.ok(rows.length<= (kind==='assets'?96:24))
   if(kind==='assets')for(const row of rows)if(row.vehicle)assert.ok(rows.some(x=>x.id===row.vehicle))
   ids.push(...rows.map(x=>x.id))
   if(!current.next[kind])break
   current=await page('?more='+kind+'&after='+current.next[kind])
  }while(true)
  assert.deepEqual(ids.sort(),full[kind].map(x=>x.id).sort())
 }
 console.log('PASS 62 vehicles and 58 listings, complete bundles, byte counts',JSON.stringify(first).length,JSON.stringify(full).length)
 console.log('PASS vehicle bundle, materials, cancellation, insufficient funds, contract cap, balanced ledger')
 console.log((await db.query('SELECT sum(amount) FILTER(WHERE payer IS NULL) minted,sum(amount) FILTER(WHERE payee IS NULL) sunk,sum(amount) FILTER(WHERE payer IS NOT NULL AND payee IS NOT NULL) traded FROM transfers')).rows[0])
}finally{
 await stop()
 await db.query('DROP SCHEMA '+schema+' CASCADE')
 db.release()
 await pool.end()
}
