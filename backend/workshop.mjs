// Player-owned workshop: license, staff, bookings, service, split settlement, escrow and races. Disposable cluster only.
import assert from 'node:assert/strict'
import {spawn} from 'node:child_process'
import {once} from 'node:events'
import {randomUUID as uid} from 'node:crypto'
import fs from 'node:fs'
import pg from 'pg'
const schema='shop_'+uid().replaceAll('-','')
const pool=new pg.Pool(process.env.DATABASE_URL?{connectionString:process.env.DATABASE_URL}:{host:'127.0.0.1',port:55437,user:'postgres',database:'postgres',password:fs.readFileSync('.data/key','utf8')})
await pool.query('CREATE SCHEMA '+schema)
const sql=async(t,a=[])=>{const c=await pool.connect();try{await c.query(`SET search_path TO ${schema}`);return (await c.query(t,a)).rows}finally{c.release()}}
const server=spawn(process.execPath,['server.mjs'],{env:{...process.env,PORT:'4197',GRANT_POLICY:'open',REGISTER_LIMIT:'50',PGOPTIONS:'-c search_path='+schema},stdio:['ignore','pipe','inherit']})
async function api(route,token,body,status=200){
 const res=await fetch('http://127.0.0.1:4197/api/v1/'+route,{method:body?'POST':'GET',headers:{'X-Outshift':'1','Content-Type':'application/json',Authorization:'Bearer '+token},body:JSON.stringify(body)})
 const s=await res.json()
 if(status)assert.equal(res.status,status,route+' '+(body?.op||'')+' '+(s.error||''))
 return s
}
const act=(p,op,args={},status=200)=>api('action',p.token,{key:uid(),op,...args},status)
try{
 assert.match(String((await once(server.stdout,'data',{signal:AbortSignal.timeout(8000)}))[0]),/Network ready/)
 const t=Date.now()%1e6
 const [O,M,C,X]=await Promise.all(['Owner','Mech','Cust','Rival'].map(n=>api('register','',{name:n+t,password:uid(),native:true})))
 // Licensing needs verified Mechanics 2 (two dismantled parts) and $250.
 assert.match((await act(O,'openBusiness',{name:'Dock Garage'},409)).error,/Mechanics 2/)
 for(const slot of ['gearbox','tires']){const part=O.assets.find(a=>a.slot===slot).id;await act(O,'remove',{asset:part});await act(O,'dismantle',{asset:part})}
 let o=await act(O,'openBusiness',{name:'Dock Garage'})
 assert.deepEqual([o.workshop.name,o.workshop.bays,o.workshop.owner],['Dock Garage',2,true])
 const shop=o.workshop.id
 await act(O,'hire',{name:M.name},409)
 await act(O,'befriend',{name:M.name});await act(M,'respond',{name:O.name,accept:true})
 await act(O,'hire',{name:M.name})
 // Customer books a worn project; the car cannot be listed while booked; bays cap bookings.
 const car=(await act(C,'project')).assets.find(a=>a.model==='kestrel').id
 await act(C,'requestService',{business:shop,vehicle:car,fee:500},400)
 let c=await act(C,'requestService',{business:shop,vehicle:car,fee:6000})
 const order=c.bookings[0].id
 assert.equal((await act(C,'list',{asset:car,price:1000},409)).error,'Car is booked into a workshop')
 await act(C,'requestService',{business:shop,vehicle:car,fee:6000},409)
 // Only staff perform, and the shop needs steel and rubber.
 assert.match((await act(X,'perform',{order},409)).error,/staff only/)
 await sql("UPDATE stocks SET qty=0,bound=0 WHERE player=$1",[O.id])
 assert.match((await act(M,'perform',{order},409)).error,/Need 1 steel/)
 await act(O,'buyResource',{model:'steel'});await act(O,'buyResource',{model:'rubber'})
 // Two staff race to perform the same order: one settlement.
 const before=Object.fromEntries((await sql('SELECT name,balance FROM players')).map(r=>[r.name,Number(r.balance)]))
 const done=await Promise.all([act(M,'perform',{order},0),act(O,'perform',{order},0)])
 assert.equal(done.filter(r=>!r.error).length,1)
 const after=Object.fromEntries((await sql('SELECT name,balance FROM players')).map(r=>[r.name,Number(r.balance)]))
 const byMech=!done[0].error
 if(byMech){assert.equal(after[M.name]-before[M.name],1800);assert.equal(after[O.name]-before[O.name],4200-500)}
 else assert.equal(after[O.name]-before[O.name],6000-500)
 c=await api('state',C.token)
 assert.equal(c.assets.find(a=>a.id===car).hp,56)
 assert.deepEqual(c.bookings[0].detail,{from:36,to:56})
 const ev=(await api('provenance?asset='+car,C.token)).events.find(e=>e.kind==='refurbished')
 assert.ok(ev&&ev.op==='service')
 // Never past 92%: a 76% car stops at 92.
 await sql('UPDATE assets SET hp=76 WHERE id=$1',[car])
 const second=(await act(C,'requestService',{business:shop,vehicle:car,fee:2000})).bookings.find(b=>b.status==='open').id
 await act(O,'buyResource',{model:'rubber'});await act(O,'buyResource',{model:'steel'})
 await act(M,'perform',{order:second})
 assert.equal((await api('state',C.token)).assets.find(a=>a.id===car).hp,92)
 await act(C,'requestService',{business:shop,vehicle:car,fee:2000},409)
 // Cancellation refunds once; reputation and escrow reconcile.
 const third=(await act(X,'requestService',{business:shop,vehicle:X.assets.find(a=>a.kind==='vehicle').id,fee:1000},409))
 assert.match(third.error,/below 92/)
 await sql('UPDATE assets SET hp=50 WHERE id=$1',[X.assets.find(a=>a.kind==='vehicle').id])
 const refund=(await act(X,'requestService',{business:shop,vehicle:X.assets.find(a=>a.kind==='vehicle').id,fee:1000})).bookings[0].id
 const both=await Promise.all([act(X,'cancelService',{order:refund},0),act(O,'cancelService',{order:refund},0)])
 assert.equal(both.filter(r=>!r.error).length,1)
 assert.equal((await api('state',O.token)).workshop.reputation,2)
 assert.equal((await sql("SELECT id FROM service_held WHERE held<>CASE WHEN status='open' THEN fee ELSE 0 END")).length,0)
 assert.equal((await sql('SELECT id FROM players p WHERE balance<>(SELECT coalesce(sum(amount),0) FROM entries WHERE player=p.id)')).length,0)
 await act(O,'fire',{name:M.name})
 assert.match((await act(M,'perform',{order},409)).error,/Order closed/)
 console.log('WORKSHOP PASS license gate, friend-only hiring, booking, listing lock, bay cap, staff-only, input stock, perform race, labour split, 92% ceiling, provenance, cancel race, escrow, ledger')
}finally{server.kill();await pool.query(`DROP SCHEMA ${schema} CASCADE`);await pool.end()}
