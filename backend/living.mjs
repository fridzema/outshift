// Run only against a disposable cluster. A new schema isolates each run.
import assert from 'node:assert/strict'
import {spawn} from 'node:child_process'
import {once} from 'node:events'
import {randomUUID as uid} from 'node:crypto'
import fs from 'node:fs'
import pg from 'pg'
import contract from './contract.json' with {type:'json'}
const schema='living_'+uid().replaceAll('-','')
const pool=new pg.Pool(process.env.DATABASE_URL?{connectionString:process.env.DATABASE_URL}:{host:'127.0.0.1',port:55437,user:'postgres',database:'postgres',password:fs.readFileSync('.data/key','utf8')})
const db=await pool.connect()
await db.query('CREATE SCHEMA '+schema)
await db.query('SET search_path TO '+schema)
let server
async function start(){
 server=spawn(process.execPath,['server.mjs'],{env:{...process.env,NODE_ENV:'test',PORT:'4177',PGOPTIONS:'-c search_path='+schema},stdio:['ignore','pipe','inherit']})
 assert.match(String((await once(server.stdout,'data',{signal:AbortSignal.timeout(8000)}))[0]),/Network ready/)
}
async function stop(){
 if(server?.exitCode===null){server.kill();await once(server,'exit')}
}
async function api(route,token,body,status=200){
 const res=await fetch('http://127.0.0.1:4177/api/v1/'+route,{method:body?'POST':'GET',headers:{'X-Outshift':'1','Content-Type':'application/json',Authorization:'Bearer '+token},body:JSON.stringify(body)})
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
 const creds=['Machinist','Rebuilder','Supplier'].map(credentials)
 const [a,b,c]=await Promise.all(creds.map(x=>api('register','',x)))
 const alloy=p=>act(p,'supply',{model:'alloy'})
 // A lock on A must not delay unrelated B.
 await db.query('BEGIN')
 await db.query('SELECT id FROM players WHERE id=$1 FOR UPDATE',[a.id])
 try{await Promise.race([act(b,'project'),new Promise((_,reject)=>setTimeout(()=>reject(Error('blocked')),1500))])}
 finally{await db.query('ROLLBACK')}
 const vehicle=(await read(b)).assets.find(x=>x.model==='kestrel').id
 await act(b,'restore',{vehicle},409)
 for(let i=0;i<3;i++)await alloy(a)
 const job=(await act(a,'manufacture')).jobs[0].id
 await api('logout',a.token,{})
 await stop()
 await start()
 await new Promise(resolve=>setTimeout(resolve,3100))
 const maker=await api('login','',creds[0])
 const pair=await Promise.all([1,2].map(()=>act(maker,'collect',{job},0)))
 assert.equal(pair.filter(x=>x===409).length,1)
 const asset=(await read(maker)).jobs[0].output
 const listing=(await act(maker,'list',{asset,price:9900})).listings[0].id
 const key=uid()
 await assert.rejects(fetch('http://127.0.0.1:4177/api/v1/action',{method:'POST',headers:{'X-Outshift':'1','X-Drop':'1','Content-Type':'application/json',Authorization:'Bearer '+b.token},body:JSON.stringify({op:'buy',listing,key})}))
 const buyer=await api('login','',creds[1])
 const get=async path=>(await fetch('http://127.0.0.1:4177/api/v1/'+path,{headers:{Authorization:'Bearer '+buyer.token}})).json()
 assert.equal((await get('receipt?key='+key)).status,'committed')
 assert.equal((await act(buyer,'buy',{listing},200,key)).balance,55100)
 await act(c,'buy',{listing},409)
 await act(b,'install',{asset,vehicle})
 await act(b,'restore',{vehicle})
 await act(b,'showcase',{vehicle})
 const cancelled=(await act(b,'commission')).orders[0].id
 await act(b,'cancelOrder',{order:cancelled})
 const order=(await act(b,'commission')).orders[0].id
 await act(c,'accept',{order})
 await act(b,'cancelOrder',{order},409)
 await alloy(c);await alloy(c)
 assert.equal((await act(c,'deliver',{order})).balance,101500)
 await act(c,'deliver',{order},409)
 assert.equal((await read(b)).materials,2)
 const crew=(await act(maker,'found',{name:'Quayside'})).crews[0].id
 const board=await act(c,'join',{crew})
 // Mission VI: points are events credited at settlement, not retroactive sums over current members.
 assert.equal(board.crews[0].score,0)
 assert.equal(board.crew.role,'member')
 assert.equal(board.shows[0].id,vehicle)
 await act(maker,'leave',{},409)
 const order2=(await act(b,'commission')).orders[0].id
 await act(c,'accept',{order:order2})
 await alloy(c);await alloy(c)
 assert.equal((await act(c,'deliver',{order:order2})).crews[0].score,1)
 assert.equal((await act(c,'leave')).crew,null)
 assert.equal((await read(maker)).crews[0].score,1)
 for(let i=0;i<26;i++)await alloy(b)
 const page=await get('page?kind=ledger')
 assert.equal(page.rows.length,25)
 const next=await get('page?kind=ledger&after='+page.next)
 assert.ok(next.rows.length&&!next.rows.some(r=>page.rows.some(x=>x.id===r.id)))
 assert.equal((await db.query('SELECT id FROM players p WHERE balance<>(SELECT sum(amount) FROM entries WHERE player=p.id)')).rowCount,0)
 // Escrow is reconciled per order from tagged legs, independent of other treasury mint and sink transfers.
 assert.equal((await db.query("SELECT id FROM escrow_held WHERE held<>CASE WHEN settled_at IS NULL THEN price ELSE 0 END")).rowCount,0)
 assert.ok((await db.query("SELECT count(*)::int n FROM escrow_held WHERE status IN ('cancelled','delivered')")).rows[0].n>=3)
 console.log('PASS independent lock, production restart, lost reply, receipts, restored VIN, escrow, crew score, pagination and wallets')
 const env={...process.env,NETWORK_NAME:creds[1].name,NETWORK_PASSWORD:creds[1].password,NETWORK_VIN:vehicle}
 delete env.DATABASE_URL
 const flags=env.CAPTURE_DIR?['--audio-driver','Dummy','--fixed-fps','13']:['--headless']
 const game=spawn('timeout',['-k','5','150','./run.sh',...flags,'--script','living_test.gd'],{cwd:'..',env,stdio:'inherit'})
 assert.equal((await once(game,'exit'))[0],0)
}finally{
 await stop()
 await db.query('DROP SCHEMA '+schema+' CASCADE')
 db.release()
 await pool.end()
}
