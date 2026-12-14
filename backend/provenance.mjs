// Starter grant provenance against a disposable cluster. A new schema isolates each run.
import assert from 'node:assert/strict'
import {spawn} from 'node:child_process'
import {once} from 'node:events'
import {randomUUID as uid} from 'node:crypto'
import fs from 'node:fs'
import pg from 'pg'
const schema='grant_'+uid().replaceAll('-','')
const pool=new pg.Pool(process.env.DATABASE_URL?{connectionString:process.env.DATABASE_URL}:{host:'127.0.0.1',port:55437,user:'postgres',database:'postgres',password:fs.readFileSync('.data/key','utf8')})
await pool.query('CREATE SCHEMA '+schema)
const sql=async(text,args)=>(await pool.query(`SET search_path TO ${schema};`+text.replace(/\$(\d)/g,(m,n)=>`'${args[n-1]}'`))).at(-1).rows
const env={...process.env,PORT:'4189',REGISTER_LIMIT:'3',PGOPTIONS:'-c search_path='+schema}
delete env.GRANT_POLICY
const server=spawn(process.execPath,['server.mjs'],{env,stdio:['ignore','pipe','inherit']})
async function api(route,token,body,status=200){
 const res=await fetch('http://127.0.0.1:4189/api/v1/'+route,{method:body?'POST':'GET',headers:{'X-Outshift':'1','Content-Type':'application/json',Authorization:'Bearer '+token},body:JSON.stringify(body)})
 const state=await res.json()
 assert.equal(res.status,status,route+' '+(body?.op||'')+' '+(state.error||''))
 return state
}
const act=(p,op,args={},status)=>api('action',p.token,{key:uid(),op,...args},status)
try{
 assert.match(String((await once(server.stdout,'data',{signal:AbortSignal.timeout(8000)}))[0]),/Network ready/)
 const reg=name=>api('register','',{name,password:uid(),native:true})
 const [alt,main,third]=await Promise.all(['Alt'+Date.now()%1e6,'Main'+Date.now()%1e6,'Cara'+Date.now()%1e6].map(reg))
 assert.equal((await api('register','',{name:'Extra'+Date.now()%1e6,password:uid(),native:true},429)).error,'Registration limit reached')
 assert.equal(alt.bound,100000)
 const vela=alt.assets.find(a=>a.kind==='vehicle').id
 assert.ok(alt.assets.every(a=>a.bound))
 assert.match((await act(alt,'list',{asset:vela,price:1},409)).error,/Starter-grant/)
 const engine=alt.assets.find(a=>a.slot==='engine').id
 await act(alt,'remove',{asset:engine})
 assert.match((await act(alt,'list',{asset:engine,price:1},409)).error,/Starter-grant/)
 // Alloy bought with starter cents is bound and cannot be listed or delivered to another driver.
 for(let i=0;i<5;i++)await act(alt,'supply',{model:'alloy'})
 let s=await act(alt,'supply',{model:'alloy'})
 assert.equal(s.boundMaterials,6)
 assert.match((await act(alt,'list',{asset:'alloy',price:1},409)).error,/Starter alloy/)
 // Crafted output inherits provenance.
 s=await act(alt,'craft',{model:'close6'})
 const box=s.assets.find(a=>a.model==='close6')
 assert.ok(box.bound)
 assert.match((await act(alt,'list',{asset:box.id,price:1},409)).error,/Starter-grant/)
 // Verified NPC work is the onboarding route to transferable cash.
 s=await act(alt,'craft',{model:'sport'})
 s=await act(alt,'contract')
 assert.equal(s.balance-s.bound,5000)
 // Earned (unbound) value can be traded. Simulate a mature seller with earned cash.
 await sql('UPDATE players SET bound=0 WHERE id=$1',[main.id])
 for(let i=0;i<3;i++)await act(main,'supply',{model:'alloy'})
 s=await act(main,'craft',{model:'close6'})
 const earned=s.assets.find(a=>a.model==='close6'&&!a.bound).id
 const listing=(await act(main,'list',{asset:earned,price:20000})).listings.find(l=>l.asset===earned).id
 // An alt pays with starter cents: the seller receives bound cents, not transferable wealth.
 const before=(await api('state',main.token)).bound
 await act(third,'buy',{listing})
 const after=await api('state',main.token)
 assert.equal(after.bound-before,20000)
 // Escrow carries provenance to the contractor.
 const order=(await act(third,'commission')).orders.find(o=>o.owner===third.id).id
 await act(main,'accept',{order})
 await sql('UPDATE players SET materials=materials+2 WHERE id=$1',[main.id])
 s=await act(main,'deliver',{order})
 assert.equal(s.bound-after.bound,3500)
 // Dealer stock is finite, priced by scarcity and replenished on server time.
 await sql("UPDATE supply SET stock=0,updated_at=now() WHERE model='alloy'",[])
 assert.match((await act(main,'supply',{model:'alloy'},409)).error,/Sold out/)
 await sql("UPDATE supply SET stock=0,updated_at=now()-interval '1 hour' WHERE model='alloy'",[])
 let cash=(await api('state',main.token)).balance
 s=await act(main,'supply',{model:'alloy'})
 assert.equal(cash-s.balance,1200)
 const alloy=s.dealer.find(d=>d.model==='alloy')
 assert.deepEqual([alloy.stock,alloy.price],[599,1201])
 await sql("UPDATE supply SET stock=cap WHERE model='alloy'",[])
 assert.equal((await api('state',main.token)).dealer.find(d=>d.model==='alloy').price,1000)
 // Conservation: balances equal ledger sums and bound never exceeds balance.
 const bad=await sql(`SELECT p.id FROM players p LEFT JOIN (SELECT player,sum(amount) n FROM entries GROUP BY player) e ON e.player=p.id
  WHERE p.balance<>coalesce(e.n,0) OR p.bound>p.balance`,[])
 assert.deepEqual(bad,[])
 console.log('PROVENANCE PASS starter bound, crafted provenance, earned route, bound market and escrow flow, registration limit, finite dealer stock, scarcity price, timed restock, ledger')
}finally{server.kill();await pool.query(`DROP SCHEMA ${schema} CASCADE`);await pool.end()}
