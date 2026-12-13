import {randomUUID as uid} from 'node:crypto'
import {spawn} from 'node:child_process'
import {once} from 'node:events'
import pg from 'pg'
const db=new pg.Client({connectionString:process.env.DATABASE_URL})
await db.connect()
const schema='bench_'+uid().replaceAll('-','')
await db.query('CREATE SCHEMA '+schema)
const api=spawn(process.execPath,['server.mjs'],{env:{...process.env,PORT:'4189',PGOPTIONS:'-c search_path='+schema}})
try{
await once(api.stdout,'data',{signal:AbortSignal.timeout(8000)})
const times=[]
let bytes=0
async function post(route,b,token){
 const t=performance.now()
 const r=await fetch('http://127.0.0.1:4189/api/v1/'+route,{method:'POST',headers:{'X-Outshift':'1','Content-Type':'application/json',Authorization:'Bearer '+token},body:JSON.stringify(b)})
 if(!r.ok)throw Error(String(r.status))
 const body=await r.text()
 if(token){times.push(performance.now()-t);bytes+=Buffer.byteLength(body)}
 return JSON.parse(body)
}
const drivers=await Promise.all(Array.from({length:10},(_,i)=>post('register',{name:'Bench'+i,password:uid(),native:true})))
const start=performance.now()
for(let i=0;i<10;i++)await Promise.all(drivers.map(p=>post('action',{op:'supply',model:'alloy',key:uid()},p.token)))
times.sort((a,b)=>a-b)
console.log({commands:times.length,rps:100000/(performance.now()-start),p50:times[49],p95:times[94],bytes:bytes/100})
}finally{api.kill();await db.query('DROP SCHEMA '+schema+' CASCADE');await db.end()}
