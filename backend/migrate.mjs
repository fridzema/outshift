// Populated upgrade from migrations 1-2 to the current set, plus failed-migration rollback. Disposable cluster only.
import assert from 'node:assert/strict'
import {spawn} from 'node:child_process'
import {once} from 'node:events'
import {randomUUID as uid} from 'node:crypto'
import fs from 'node:fs'
import pg from 'pg'
const conf=process.env.DATABASE_URL?{connectionString:process.env.DATABASE_URL}:{host:'127.0.0.1',port:55437,user:'postgres',database:'postgres',password:fs.readFileSync('.data/key','utf8')}
const schema='mig_'+uid().replaceAll('-','')
const db=new pg.Client(conf);await db.connect()
const q=async(t,a)=>(await db.query(t,a)).rows
await q('CREATE SCHEMA '+schema);await q('SET search_path TO '+schema)
async function boot(extra={}){
 const s=spawn(process.execPath,['server.mjs'],{env:{...process.env,PORT:'4191',PGOPTIONS:'-c search_path='+schema,...extra},stdio:['ignore','pipe','pipe']})
 const [out]=await Promise.race([once(s.stdout,'data'),once(s,'exit').then(()=>['exit'])])
 return {s,ok:/Network ready/.test(String(out))}
}
try{
 // Mission V database: migrations 1 and 2 with players, trades, listings, installs, sessions, receipts, jobs and orders.
 await q('CREATE TABLE migrations(version int PRIMARY KEY)')
 await db.query(fs.readFileSync('schema.sql','utf8'));await db.query(fs.readFileSync('works.sql','utf8'))
 await q('INSERT INTO migrations VALUES(1),(2)')
 const P=[]
 for(const name of ['Ada','Ben','Cy'])P.push((await q("INSERT INTO players(name,hash,balance,materials) VALUES($1,'x:y',0,4) RETURNING id",[name]))[0].id)
 for(const p of P)await q("INSERT INTO transfers(payer,payee,amount,memo) VALUES(NULL,$1,100000,'Starter allowance')",[p])
 await q("UPDATE players SET balance=100000")
 const car=[]
 for(const p of P){
  const [v]=await q("INSERT INTO assets(owner,kind,model,history) VALUES($1,'vehicle','vela',ARRAY['Issued']) RETURNING id",[p]);car.push(v.id)
  for(const [m,s] of [['factory','engine'],['stock6','gearbox'],['road','tires']])await q("INSERT INTO assets(owner,kind,model,slot,vehicle,history) VALUES($1,'component',$2,$3,$4,ARRAY['Issued'])",[p,m,s,v.id])
 }
 const [loose]=await q("INSERT INTO assets(owner,kind,model,slot,history) VALUES($1,'component','close6','gearbox',ARRAY['Forged']) RETURNING id",[P[0]])
 await q("INSERT INTO listings(seller,asset,price) VALUES($1,$2,9900)",[P[0],loose.id])
 const [sold]=await q("INSERT INTO assets(owner,kind,model,slot,history) VALUES($1,'component','sport','tires',ARRAY['Sold']) RETURNING id",[P[1]])
 await q("INSERT INTO listings(seller,asset,price,status,buyer) VALUES($1,$2,8000,'sold',$3)",[P[0],sold.id,P[1]])
 await q("INSERT INTO transfers(payer,payee,amount,memo) VALUES($1,$2,8000,'Market legacy')",[P[1],P[0]])
 await q("UPDATE players SET balance=balance+8000 WHERE id=$1",[P[0]]);await q("UPDATE players SET balance=balance-8000 WHERE id=$1",[P[1]])
 const token='a'.repeat(64)
 await q("INSERT INTO sessions VALUES(encode(sha256(convert_to($1,'UTF8')),'hex'),$2,true,now()+interval '1 hour')",[token,P[2]])
 const key=uid();await q("INSERT INTO receipts(player,key,request,revision,settled) VALUES($1,$2,$3,1,now())",[P[2],key,{key,op:'supply',model:'alloy'}])
 await q("INSERT INTO production_jobs(owner) VALUES($1)",[P[2]])
 const [ord]=await q("INSERT INTO alloy_orders(owner) VALUES($1) RETURNING id",[P[1]])
 await q("INSERT INTO transfers(payer,payee,amount,memo) VALUES($1,NULL,3500,$2)",[P[1],'Escrow '+ord.id])
 await q("UPDATE players SET balance=balance-3500 WHERE id=$1",[P[1]])
 const snap=async()=>({p:await q('SELECT id,name,balance,materials FROM players ORDER BY id'),a:await q('SELECT id,owner,model,vehicle,slot,history FROM assets ORDER BY id'),
  l:await q('SELECT id,seller,asset,price,status,buyer FROM listings ORDER BY id'),t:await q('SELECT id,payer,payee,amount,memo FROM transfers ORDER BY id'),r:await q('SELECT player,key,request FROM receipts ORDER BY key'),
  j:await q('SELECT id,owner FROM production_jobs ORDER BY id'),o:await q('SELECT id,owner,status FROM alloy_orders ORDER BY id'),s:await q('SELECT digest FROM sessions')})
 const before=await snap()
 // A failing later migration must roll back the whole upgrade.
 fs.writeFileSync('.data/broken.sql','SELECT 1/0;')
 const bad=await boot({MIGRATION_EXTRA:'.data/broken.sql'})
 assert.equal(bad.ok,false);bad.s.kill()
 assert.deepEqual((await q('SELECT version FROM migrations ORDER BY 1')).map(r=>r.version),[1,2])
 assert.equal((await q("SELECT count(*)::int n FROM information_schema.columns WHERE table_schema=$1 AND column_name='bound'",[schema]))[0].n,0)
 const good=await boot()
 assert.ok(good.ok)
 try{
  assert.deepEqual(await snap(),before)
  assert.deepEqual((await q('SELECT held FROM escrow_held')).map(r=>r.held),[3500])
  assert.deepEqual((await q('SELECT DISTINCT bound FROM players')).map(r=>r.bound),['0'])
  assert.deepEqual((await q('SELECT DISTINCT bound FROM assets')).map(r=>r.bound),[false])
  assert.equal((await q("SELECT count(*)::int n FROM players p WHERE balance<>(SELECT coalesce(sum(amount),0) FROM entries WHERE player=p.id)"))[0].n,0)
  // The legacy receipt still replays and the open listing still reserves its asset.
  const res=await fetch('http://127.0.0.1:4191/api/v1/action',{method:'POST',headers:{'X-Outshift':'1','Content-Type':'application/json',Authorization:'Bearer '+token},body:JSON.stringify({key,op:'supply',model:'alloy'})})
  assert.equal(res.status,200)
  assert.equal((await res.json()).materials,4)
  assert.deepEqual(await q('SELECT id,payer,payee,amount,memo FROM transfers ORDER BY id'),before.t)
  await assert.rejects(q("INSERT INTO listings(seller,asset,price) VALUES($1,$2,1)",[P[0],loose.id]),/reserved/)
 }finally{good.s.kill()}
 console.log('MIGRATE PASS populated v2 to v'+(await q('SELECT max(version) v FROM migrations'))[0].v+', UUIDs, balances, ledger, installs, listings, receipts, jobs, orders, failed upgrade rolled back')
}finally{fs.rmSync('.data/broken.sql',{force:true});await q('DROP SCHEMA '+schema+' CASCADE');await db.end()}
