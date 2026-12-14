// Profiles, friends, blocking, reports and privacy enforced on the server. Disposable cluster only.
import assert from 'node:assert/strict'
import {spawn} from 'node:child_process'
import {once} from 'node:events'
import {randomUUID as uid} from 'node:crypto'
import fs from 'node:fs'
import pg from 'pg'
const schema='social_'+uid().replaceAll('-','')
const pool=new pg.Pool(process.env.DATABASE_URL?{connectionString:process.env.DATABASE_URL}:{host:'127.0.0.1',port:55437,user:'postgres',database:'postgres',password:fs.readFileSync('.data/key','utf8')})
await pool.query('CREATE SCHEMA '+schema)
const server=spawn(process.execPath,['server.mjs'],{env:{...process.env,PORT:'4196',GRANT_POLICY:'open',REGISTER_LIMIT:'50',PGOPTIONS:'-c search_path='+schema},stdio:['ignore','pipe','inherit']})
async function api(route,token,body,status=200){
 const res=await fetch('http://127.0.0.1:4196/api/v1/'+route,{method:body?'POST':'GET',headers:{'X-Outshift':'1','Content-Type':'application/json',Authorization:'Bearer '+token},body:JSON.stringify(body)})
 const s=await res.json()
 if(status)assert.equal(res.status,status,route+' '+(body?.op||'')+' '+(s.error||''))
 return s
}
const act=(p,op,args={},status=200)=>api('action',p.token,{key:uid(),op,...args},status)
try{
 assert.match(String((await once(server.stdout,'data',{signal:AbortSignal.timeout(8000)}))[0]),/Network ready/)
 const t=Date.now()%1e6
 const [A,B,C]=await Promise.all(['Ana','Bo','Cal'].map(n=>api('register','',{name:n+t,password:uid(),native:true})))
 // Profile fields are validated; markup and control characters are refused.
 await act(A,'profile',{bio:'<script>',avatar:'gauge',discoverable:true},400)
 await act(A,'profile',{bio:'Rally 6 specialist',avatar:'wrench',discoverable:true})
 let pr=await api('profile?name='+A.name,B.token)
 assert.deepEqual([pr.bio,pr.avatar,pr.friend],['Rally 6 specialist','wrench',false])
 assert.ok(!('balance' in pr)&&!JSON.stringify(pr).includes(A.id))
 // Friend request, mutual accept and removal.
 await act(A,'befriend',{name:B.name})
 await act(A,'befriend',{name:B.name},409)
 let bs=await act(B,'respond',{name:A.name,accept:true})
 assert.deepEqual(bs.friends.map(f=>[f.name,f.accepted]),[[A.name,true]])
 // Privacy: hidden from discovery and strangers, visible to friends.
 await act(A,'profile',{bio:'',avatar:'wrench',discoverable:false})
 await api('profile?name='+A.name,C.token,undefined,404)
 assert.equal((await api('profile?name='+A.name,B.token)).friend,true)
 assert.ok(!(await api('players?q='+A.name.slice(0,3),C.token)).players.some(p=>p.name===A.name))
 assert.ok(!(await api('state',C.token)).players.some(p=>p.name===A.name))
 await act(A,'profile',{bio:'',avatar:'wrench',discoverable:true})
 // Blocking removes the friendship and closes every interaction path in both directions.
 bs=await act(B,'block',{name:A.name})
 assert.deepEqual([bs.friends.length,bs.blocks],[0,[A.name]])
 await api('profile?name='+B.name,A.token,undefined,404)
 await api('profile?name='+A.name,B.token,undefined,404)
 await act(A,'befriend',{name:B.name},409)
 assert.ok(!(await api('players',A.token)).players.some(p=>p.name===B.name))
 for(let i=0;i<3;i++)await act(A,'supply',{model:'alloy'})
 const listing=(await act(A,'list',{asset:'alloy',price:500})).listings.find(l=>l.seller===A.name).id
 assert.equal((await act(B,'buy',{listing},409)).error,'Unavailable')
 await act(C,'buy',{listing})
 const order=(await act(A,'commission')).orders.find(o=>o.owner===A.id).id
 assert.equal((await act(B,'accept',{order},409)).error,'Unavailable')
 await act(A,'found',{name:'Block '+t})
 assert.equal((await act(A,'invite',{name:B.name},409)).error,'Unavailable')
 await act(B,'unblock',{name:A.name})
 await act(A,'invite',{name:B.name})
 // Reports are stored once per reason and rate limited.
 await act(C,'report',{name:A.name,reason:'spam'})
 await act(C,'report',{name:A.name,reason:'spam'})
 await act(C,'report',{name:A.name,reason:'bribery'},400)
 assert.equal((await pool.query(`SELECT count(*)::int n FROM ${schema}.reports`)).rows[0].n,1)
 await act(C,'befriend',{name:C.name},409)
 console.log('FRIENDS PASS profile validation, public profile without private data, requests, privacy, discovery, block in both directions across market, contracts and crews, unblock, reports')
}finally{server.kill();await pool.query(`DROP SCHEMA ${schema} CASCADE`);await pool.end()}
