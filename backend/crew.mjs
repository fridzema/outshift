// Crew roles, invitations, succession and permanent contributions. Disposable cluster only.
import assert from 'node:assert/strict'
import {spawn} from 'node:child_process'
import {once} from 'node:events'
import {randomUUID as uid} from 'node:crypto'
import fs from 'node:fs'
import pg from 'pg'
const schema='crew_'+uid().replaceAll('-','')
const pool=new pg.Pool(process.env.DATABASE_URL?{connectionString:process.env.DATABASE_URL}:{host:'127.0.0.1',port:55437,user:'postgres',database:'postgres',password:fs.readFileSync('.data/key','utf8')})
await pool.query('CREATE SCHEMA '+schema)
const server=spawn(process.execPath,['server.mjs'],{env:{...process.env,PORT:'4192',REGISTER_LIMIT:'50',PGOPTIONS:'-c search_path='+schema},stdio:['ignore','pipe','inherit']})
async function api(route,token,body,status=200){
 const res=await fetch('http://127.0.0.1:4192/api/v1/'+route,{method:body?'POST':'GET',headers:{'X-Outshift':'1','Content-Type':'application/json',Authorization:'Bearer '+token},body:JSON.stringify(body)})
 const s=await res.json()
 if(status)assert.equal(res.status,status,route+' '+(body?.op||'')+' '+(s.error||''))
 return s
}
const act=(p,op,args={},status=200)=>api('action',p.token,{key:uid(),op,...args},status)
const tag=Date.now()%1e6
try{
 assert.match(String((await once(server.stdout,'data',{signal:AbortSignal.timeout(8000)}))[0]),/Network ready/)
 const [O,F,M,X]=await Promise.all(['Own','Off','Mem','Out'].map(n=>api('register','',{name:n+tag,password:uid(),native:true})))
 for(const p of [O,F,M,X])p.name=p.name
 let s=await act(O,'found',{name:'Harbor '+tag})
 const crew=s.crew.id
 assert.equal(s.crew.role,'owner')
 await act(O,'policy',{open:false})
 assert.match((await act(M,'join',{crew},409)).error,/Invitation required/)
 for(const p of [F,M])await act(O,'invite',{name:p.name})
 assert.equal((await api('state',M.token)).invites[0].id,crew)
 for(const p of [F,M])await act(p,'join',{crew})
 assert.match((await act(M,'invite',{name:X.name},409)).error,/Officers/)
 await act(O,'promote',{name:F.name})
 await act(F,'invite',{name:X.name})
 await act(X,'decline',{crew})
 assert.match((await act(X,'join',{crew},409)).error,/Invitation required/)
 // Officers cannot remove peers or the owner; members cannot manage roles.
 await act(M,'kick',{name:F.name},409)
 await act(F,'kick',{name:O.name},409)
 await act(F,'promote',{name:M.name},409)
 await act(F,'transfer',{name:M.name},409)
 // A contribution is credited to the crew at the time and stays after the member is removed.
 await pool.query(`SET search_path TO ${schema}`)
 await pool.query(`UPDATE players SET materials=3 WHERE name=$1`,[M.name])
 const job=(await act(M,'manufacture')).jobs[0].id
 await pool.query(`UPDATE production_jobs SET ready_at=started_at`)
 s=await act(M,'collect',{job})
 assert.equal(s.crews.find(c=>c.id===crew).score,1)
 await act(F,'kick',{name:M.name})
 s=await act(O,'leave',{},409)
 assert.match(s.error,/Transfer ownership/)
 s=await act(O,'transfer',{name:F.name})
 assert.equal(s.crew.role,'officer')
 assert.equal(s.crews.find(c=>c.id===crew).score,1)
 await act(O,'leave')
 s=await api('state',F.token)
 assert.deepEqual([s.crew.role,s.crew.roster.length],['owner',1])
 assert.ok(s.crew.log.some(e=>e.kind==='transfer')&&s.crew.log.some(e=>e.kind==='kick'))
 // Only one owner can exist, even under concurrent transfers.
 await act(F,'invite',{name:O.name});await act(O,'join',{crew})
 const both=await Promise.all([act(F,'transfer',{name:O.name},0),act(F,'transfer',{name:O.name},0)])
 const {rows}=await pool.query(`SELECT count(*)::int n FROM membership WHERE crew=$1 AND role='owner'`,[crew])
 assert.equal(rows[0].n,1)
 // The private crew view never leaks to non-members.
 assert.equal((await api('state',X.token)).crew,null)
 console.log('CREW PASS invites, invite-only policy, decline, role matrix, kick, succession, permanent contribution, audit log, single owner under race')
}finally{server.kill();await pool.query(`DROP SCHEMA ${schema} CASCADE`);await pool.end()}
