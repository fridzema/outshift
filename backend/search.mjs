// Server-side market search and chronological history with live keyset cursors. Disposable cluster only.
import assert from 'node:assert/strict'
import {spawn} from 'node:child_process'
import {once} from 'node:events'
import {randomUUID as uid} from 'node:crypto'
import fs from 'node:fs'
import pg from 'pg'
const schema='search_'+uid().replaceAll('-','')
const pool=new pg.Pool(process.env.DATABASE_URL?{connectionString:process.env.DATABASE_URL}:{host:'127.0.0.1',port:55437,user:'postgres',database:'postgres',password:fs.readFileSync('.data/key','utf8')})
await pool.query('CREATE SCHEMA '+schema)
const server=spawn(process.execPath,['server.mjs'],{env:{...process.env,PORT:'4193',GRANT_POLICY:'open',REGISTER_LIMIT:'50',PGOPTIONS:'-c search_path='+schema},stdio:['ignore','pipe','inherit']})
async function api(route,token,body,status=200){
 const res=await fetch('http://127.0.0.1:4193/api/v1/'+route,{method:body?'POST':'GET',headers:{'X-Outshift':'1','Content-Type':'application/json',Authorization:'Bearer '+token},body:JSON.stringify(body)})
 const s=await res.json()
 assert.equal(res.status,status,route+' '+(s.error||''))
 return s
}
const act=(p,op,args={})=>api('action',p.token,{key:uid(),op,...args})
const all=async(p,query)=>{const seen=[];let next=null,pages=0
 do{const r=await api('market?'+query+(next?'&after='+next:''),p.token);seen.push(...r.listings);next=r.next;pages++}while(next)
 return {seen,pages}}
try{
 assert.match(String((await once(server.stdout,'data',{signal:AbortSignal.timeout(8000)}))[0]),/Network ready/)
 const tag=Date.now()%1e6
 const [S,B]=await Promise.all(['Seller','Buyer'].map(n=>api('register','',{name:n+tag,password:uid(),native:true})))
 await pool.query(`SET search_path TO ${schema}`)
 await pool.query('UPDATE players SET materials=60,balance=balance+0 WHERE id=$1',[S.id])
 // 60 listings with repeated prices so ties must break by id. Identical timestamps exercise the id tiebreak too.
 for(let i=0;i<60;i++)await act(S,'list',{asset:'alloy',price:1000+(i%7)*100})
 await pool.query(`UPDATE listings SET listed_at=date_trunc('second',listed_at)`)
 const parts=(await act(S,'supply',{model:'sport'})).assets.find(a=>a.model==='sport').id
 await act(S,'list',{asset:parts,price:7777})
 for(const sort of ['price','new']){
  const {seen,pages}=await all(B,'sort='+sort)
  assert.equal(seen.length,61);assert.equal(new Set(seen.map(l=>l.id)).size,61);assert.equal(pages,3)
  if(sort==='price')assert.ok(seen.every((l,i)=>!i||l.price>=seen[i-1].price))
 }
 // Filters run on the server over every open listing, not the loaded page.
 assert.deepEqual((await all(B,'kind=component')).seen.map(l=>l.id),(await all(B,'q=sport')).seen.map(l=>l.id))
 assert.equal((await all(B,'kind=material&min=1500&max=1600')).seen.length,16)
 assert.equal((await all(B,'q=Seller'+tag)).seen.length,61)
 assert.equal((await all(B,'q=%25')).seen.length,0)
 // Live paging: a listing bought between pages disappears, a new one behind the cursor is not duplicated.
 const first=await api('market?sort=price',B.token)
 const gone=(await api('market?sort=price&after='+first.next,B.token)).listings[0]
 await act(B,'buy',{listing:gone.id})
 await act(S,'supply',{model:'alloy'});await act(S,'list',{asset:'alloy',price:1})
 const rest=[];let next=first.next
 while(next){const r=await api('market?sort=price&after='+next,B.token);rest.push(...r.listings);next=r.next}
 const ids=[...first.listings,...rest].map(l=>l.id)
 assert.equal(new Set(ids).size,ids.length);assert.ok(!ids.includes(gone.id))
 for(const bad of ['after=xyz','sort=evil','min=-1','kind=secret','q='+'x'.repeat(41)])await api('market?'+bad,B.token,undefined,400)
 await api('market',undefined,undefined,401)
 // Legacy snapshots are bounded: 501 open listings return 500 with truncated and a Deprecation header.
 await pool.query(`INSERT INTO listings(seller,price) SELECT $1,5 FROM generate_series(1,440)`,[S.id])
 const legacy=await fetch('http://127.0.0.1:4193/api/v1/state',{headers:{Authorization:'Bearer '+B.token}})
 const ls=await legacy.json()
 assert.equal(legacy.headers.get('deprecation'),'true')
 assert.deepEqual([ls.listings.length,ls.truncated],[500,true])
 // Ledger history is chronological across pages.
 const h=[];next=null
 do{const r=await api('history'+(next?'?after='+next:''),S.token);h.push(...r.entries);next=r.next}while(next)
 assert.equal(h.length,(await pool.query('SELECT count(*)::int n FROM entries WHERE player=$1',[S.id])).rows[0].n)
 assert.ok(h.every((e,i)=>!i||new Date(e.time)<=new Date(h[i-1].time)))
 console.log('SEARCH PASS 61 listings over 3 pages by price and time, id tiebreaks, server filters, escaped wildcards, live removal and insertion, bad input, bounded legacy snapshot, chronological ledger')
}finally{server.kill();await pool.query(`DROP SCHEMA ${schema} CASCADE`);await pool.end()}
