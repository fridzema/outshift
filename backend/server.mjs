import {worksState} from './works.mjs'
import {chainState} from './chains.mjs'
import {socialState,profile,discover} from './social.mjs'
import {businessState} from './business.mjs'
import {board} from './community.mjs'
import express from 'express'
import {rateLimit} from 'express-rate-limit'
import cookies from 'cookie-parser'
import {randomBytes,createHash,scrypt,timingSafeEqual} from 'node:crypto'
import {promisify} from 'node:util'
import fs from 'node:fs'
import pg from 'pg'
import {check,uuid,money,issue,act,priced} from './economy.mjs'
const app=express(), port=Number(process.env.PORT||4177)
const db=new pg.Pool(process.env.DATABASE_URL?{connectionString:process.env.DATABASE_URL}:{host:'127.0.0.1',port:55437,user:'postgres',database:'postgres',password:fs.readFileSync('.data/key','utf8')})
const migration=await db.connect()
try{
 await migration.query('BEGIN')
 await migration.query('CREATE TABLE IF NOT EXISTS migrations(version int PRIMARY KEY)')
 await migration.query('LOCK TABLE migrations IN EXCLUSIVE MODE')
 for(const [index,file] of ['schema.sql','works.sql','starter.sql','supply.sql','crews.sql','market.sql','escrow.sql','chains.sql','contracts.sql','provenance.sql','social.sql','business.sql','room.sql',...(process.env.NODE_ENV!=='production'&&process.env.MIGRATION_EXTRA?[process.env.MIGRATION_EXTRA]:[])].entries()){
  if((await migration.query('INSERT INTO migrations VALUES($1) ON CONFLICT DO NOTHING',[index+1])).rowCount)
   await migration.query(fs.readFileSync(file,'utf8'))
 }
 await migration.query('COMMIT')
}finally{migration.release()}
const digest=s=>createHash('sha256').update(s).digest('hex')
const random=()=>randomBytes(32).toString('hex')
const derive=(pw,salt)=>promisify(scrypt)(pw,salt,64)
app.disable('x-powered-by')
app.use(express.static('public'),cookies(),express.json({limit:'8kb'}))
app.use('/api',rateLimit({ message:{error:"Slow down"},limit:240,windowMs:60000}))
app.use('/api/v1/register',rateLimit({message:{error:'Registration limit reached'},limit:Number(process.env.REGISTER_LIMIT||6),windowMs:3600000}))
app.use(['/api/v1/login','/api/v1/register'],rateLimit({message:{error:"Slow down"},limit:30,windowMs:60000}))
async function state(q,p,req){
 const paged=req.get('X-Window')==='1'
 const {more,after}=req.query
 if(more)check(paged && req.method==='GET' && ['assets','listings'].includes(more) && uuid(after),'Bad cursor',400)
 const next={}
 // Legacy requests without X-Window are deprecated and capped at 500 roots and listings with truncated=true.
 const limit=paged?24:500
 let truncated=false
 const [user]=await q('SELECT id,name,revision,balance,bound,xp,materials,bound_materials AS "boundMaterials" FROM players WHERE id=$1',[p])
 user.balance=Number(user.balance);user.bound=Number(user.bound)
 // Page root assets, then fetch all children in the same snapshot.
 const roots=more==='listings'?[]:await q(`SELECT id FROM assets WHERE owner=$1 AND NOT consumed
   AND vehicle IS NULL AND ($2::uuid IS NULL OR id>$2) ORDER BY id LIMIT $3`,
   [p,more==='assets'?after:null,limit+1])
 if(roots.length>limit){roots.pop();if(paged)next.assets=roots.at(-1).id;else truncated=true}
 const assets=roots.length?await q(`SELECT a.*,estimate(a.model,a.hp,a.km) own,EXISTS(SELECT FROM listings WHERE asset IN(a.id,a.vehicle) AND status='open') AS listed
   FROM assets a WHERE owner=$1 AND NOT consumed AND coalesce(vehicle,id)=ANY($2::uuid[]) ORDER BY id`,[p,roots.map(a=>a.id)]):[]
 value(assets)
 const listings=more==='assets'?[]:await q(`SELECT l.id,l.price,l.asset,u.name AS seller,coalesce(a.kind,'material') kind,
   coalesce(a.model,'alloy') model,coalesce(a.hp,100) hp,coalesce(a.km,0) km,coalesce(a.history,'{}') history
   FROM listings l JOIN players u ON u.id=l.seller LEFT JOIN assets a ON a.id=l.asset
   WHERE status='open' AND ($1::uuid IS NULL OR l.id>$1) ORDER BY l.id LIMIT $2`,[more==='listings'?after:null,limit+1])
 if(listings.length>limit){listings.pop();if(paged)next.listings=listings.at(-1).id;else truncated=true}
 if(more)return {version:1,id:p,revision:user.revision,more,after,next,assets,listings}
 const totals=await q("SELECT model,count(*)::int n FROM assets WHERE owner=$1 AND NOT consumed GROUP BY model",[p])
 user.fleetSize=totals.reduce((n,a)=>n+(['vela','atlas','kestrel'].includes(a.model)?a.n:0),0)
 user.assetValue=Number((await q('SELECT coalesce(sum(estimate(model,hp,km)),0) v FROM assets WHERE owner=$1 AND NOT consumed',[p]))[0].v)
 const ledger=await q('SELECT id,amount,memo,time FROM entries WHERE player=$1 ORDER BY time DESC,id DESC LIMIT 100',[p])
 const players=await q("SELECT name,xp,ARRAY(SELECT model FROM assets a JOIN showcases s ON s.vehicle=a.id AND s.player=u.id WHERE a.owner=u.id) cars FROM players u WHERE u.discoverable AND NOT EXISTS(SELECT FROM blocks WHERE (blocker=u.id AND blocked=$1) OR (blocker=$1 AND blocked=u.id)) ORDER BY name LIMIT 50",[p])
 const dealer=await q(`SELECT model,stock,cap,per_hour AS "perHour",${priced} AS price,base FROM (SELECT model,base,cap,per_hour,least(cap,stock+floor(extract(epoch FROM now()-updated_at)/3600*per_hour)::int) stock FROM supply) s ORDER BY model`)
 return {version:1,next,truncated,dealer,...user,...await worksState(q,p),...await chainState(q,p),...await socialState(q,p),...await businessState(q,p),...await board(q,p),assets,listings,ledger,players,notifications:ledger.filter(r=>r.amount>0&&r.memo.startsWith('Market')).map(r=>'Sold • '+r.amount+' cents • '+r.memo)}
}
// Keyset cursors are opaque base64url JSON [sortValue,id]. Results are live: rows inserted
// behind the cursor are skipped and rows removed ahead are not returned; nothing is duplicated.
const encode=v=>Buffer.from(JSON.stringify(v)).toString('base64url')
function decode(c){
 if(c===undefined)return null
 let v
 try{v=JSON.parse(Buffer.from(String(c),'base64url').toString())}catch{v=null}
 check(Array.isArray(v)&&v.length===2&&uuid(v[1])&&(typeof v[0]==='number'||typeof v[0]==='string'),'Bad cursor',400)
 return v
}
const PAGE=24
// Estimated value: condition- and mileage-scaled, vehicles include installed parts. Labels only; never settles.
function value(assets){
 for(const a of assets)a.value=Number(a.own)
 for(const a of assets)if(a.kind==='vehicle')a.value+=assets.filter(c=>c.vehicle===a.id).reduce((n,c)=>n+Number(c.own),0)
 for(const a of assets){a.estimate=true;delete a.own}
}
async function search(q,{q:text='',kind='all',min,max,sort='new',after}){
 check(typeof text==='string'&&text.length<=40&&['all','vehicle','component','material'].includes(kind)&&['new','price'].includes(sort),'Bad search',400)
 const cents=v=>{if(v===undefined)return null;const n=Number(v);check(Number.isSafeInteger(n)&&n>=0&&n<=10000000,'Bad price',400);return n}
 const cur=decode(after)
 if(cur)check(sort==='price'?typeof cur[0]==='number':!isNaN(Date.parse(cur[0])),'Bad cursor',400)
 const order=sort==='price'?'l.price ASC,l.id ASC':'l.listed_at DESC,l.id DESC'
 const keyset=sort==='price'?'(l.price,l.id)>($5::int,$6::uuid)':'(l.listed_at,l.id)<($5::timestamptz,$6::uuid)'
 const rows=await q(`SELECT l.id,l.price,l.asset,l.listed_at,l.listed_at::text AS at,u.name AS seller,coalesce(a.kind,'material') kind,coalesce(a.model,'alloy') model,
   coalesce(a.hp,100) hp,coalesce(a.km,0) km,coalesce(a.history[greatest(1,cardinality(a.history)-4):],'{}') history
   FROM listings l JOIN players u ON u.id=l.seller LEFT JOIN assets a ON a.id=l.asset
   WHERE l.status='open' AND ($1='all' OR coalesce(a.kind,'material')=$1)
   AND ($2='' OR coalesce(a.model,'alloy') ILIKE '%'||$2||'%' OR u.name ILIKE '%'||$2||'%' OR l.asset::text LIKE lower($2)||'%')
   AND ($3::int IS NULL OR l.price>=$3) AND ($4::int IS NULL OR l.price<=$4) AND ($5::text IS NULL OR ${keyset})
   ORDER BY ${order} LIMIT ${PAGE+1}`,[kind,text.replace(/[\\%_]/g,'\\$&'),cents(min),cents(max),cur?.[0]??null,cur?.[1]??null])
 const more=rows.length>PAGE
 if(more)rows.pop()
 const last=rows.at(-1)
 return {version:1,live:true,listings:rows,next:more?encode([sort==='price'?last.price:last.at,last.id]):null}
}
// Public provenance for a vehicle bundle or part. Names only, never balances.
async function provenance(q,{asset,after}){
 check(uuid(asset),'Bad asset',400)
 const cur=decode(after)
 if(cur)check(!isNaN(Date.parse(cur[0])),'Bad cursor',400)
 const rows=await q(`SELECT e.id,e.kind,e.op,e.time,e.time::text at,e.detail,x.model,x.id AS part,u.name AS owner,w.name AS actor
  FROM asset_events e JOIN assets x ON x.id=e.asset LEFT JOIN players u ON u.id=e.owner LEFT JOIN players w ON w.id=e.actor
  WHERE (e.asset=$1 OR (e.detail->>'vehicle')::uuid=$1) AND ($2::timestamptz IS NULL OR (e.time,e.id)<($2::timestamptz,$3::uuid))
  ORDER BY e.time DESC,e.id DESC LIMIT ${PAGE+1}`,[asset,cur?.[0]??null,cur?.[1]??null])
 const more=rows.length>PAGE
 if(more)rows.pop()
 const next=more?encode([rows.at(-1).at,rows.at(-1).id]):null
 for(const r of rows)delete r.at
 return {version:1,live:true,asset,events:rows,next}
}
async function history(q,player,{after}){
 const cur=decode(after)
 if(cur)check(!isNaN(Date.parse(cur[0])),'Bad cursor',400)
 const rows=await q(`SELECT id,amount,memo,time,time::text AS at FROM entries WHERE player=$1 AND ($2::timestamptz IS NULL OR (time,id)<($2::timestamptz,$3::uuid))
  ORDER BY time DESC,id DESC LIMIT ${PAGE+1}`,[player,cur?.[0]??null,cur?.[1]??null])
 const more=rows.length>PAGE
 if(more)rows.pop()
 const last=rows.at(-1)
 return {version:1,live:true,entries:rows,next:more?encode([last.at,last.id]):null}
}
app.all('/api/v1/:route',async(req,res)=>{
 res.set('Cache-Control','no-store')
 const route=req.params.route,b=req.body
 check(req.method==='GET'?['state','receipt','page','market','history','provenance','profile','players'].includes(route):req.method==='POST'&&['login','logout','register','action','ticket'].includes(route)&&req.get('X-Outshift')==='1'&&req.is('json')&&b,'Bad request',400)
 const login=['login','register'].includes(route)
 let hash
 if(login){
  check(typeof b.name==='string'&&/^[a-zA-Z0-9_]{3,24}$/.test(b.name)&&typeof b.password==='string'&&b.password.length>=10&&b.password.length<=128,'Check name and password',400)
  const known=route==='login'?(await db.query('SELECT hash FROM players WHERE lower(name)=lower($1)',[b.name])).rows[0]?.hash:null
  const salt=known?.split(':')[0]||random()
  hash=salt+':'+(await derive(b.password,salt)).toString('hex')
  if(route==='login')check(known&&timingSafeEqual(Buffer.from(hash),Buffer.from(known)),'Invalid login',401)
 }
 for(let attempt=0;;attempt++){
 const client=await db.connect()
 const q=async(sql,args)=>(await client.query(sql,args)).rows
 try{
  await q('BEGIN ISOLATION LEVEL REPEATABLE READ')
  let player,token
  const native=login?b.native===true:!!req.headers.authorization
  if(login){
   if(route==='register'){
    ;[player]=await q('INSERT INTO players(name,hash) VALUES($1,$2) RETURNING id,name',[b.name,hash])
    await money(q,null,player.id,100000,'Starter allowance')
    // GRANT_POLICY=open restores the pre-Mission VI transferable starter for legacy trade fixtures only.
    const bound=process.env.GRANT_POLICY!=='open'
    if(bound)await q('UPDATE players SET bound=100000 WHERE id=$1',[player.id])
    await issue(q,player,'vela',null,bound)
   }else [player]=await q('SELECT id,name FROM players WHERE lower(name)=lower($1) AND hash=$2',[b.name,hash])
   token=random()
   await q("INSERT INTO sessions VALUES($1,$2,$3,now()+interval '8 hours')",[digest(token),player.id,native])
  }else{
   const key=digest((native?req.get('authorization')?.match(/^Bearer ([0-9a-f]{64})$/)?.[1]:req.cookies.sid)||'')
   ;[player]=await q('SELECT id,name FROM players JOIN sessions ON player=id WHERE digest=$1 AND native=$2 AND expires>now()',[key,native])
   check(player,'Sign in again',401)
   if(req.get('X-Actor'))check(req.get('X-Actor')===player.id,'Account changed',401)
   if(route==='logout')await q('DELETE FROM sessions WHERE digest=$1',[key])
   if(route==='action')await act(q,player,b)
   if(route==='ticket'){
    // Admission to a social room: one use, 60 seconds, optionally carrying a verified showcase car.
    check(b.room==='harbor'&&(b.vehicle===undefined||uuid(b.vehicle))&&Object.keys(b).every(k=>['room','vehicle'].includes(k)),'Bad ticket request',400)
    if(b.vehicle)check((await q(`SELECT 1 FROM assets WHERE id=$1 AND owner=$2 AND kind='vehicle' AND NOT consumed`,[b.vehicle,player.id])).length,'Choose your own car')
    await q("DELETE FROM room_tickets WHERE expires<now()-interval '1 hour'")
    check((await q("SELECT count(*)::int n FROM room_tickets WHERE player=$1 AND expires>now() AND used_at IS NULL",[player.id]))[0].n<3,'Too many open tickets')
    token=random()
    await q("INSERT INTO room_tickets VALUES($1,$2,$3,$4,now()+interval '60 seconds')",[digest(token),player.id,b.room,b.vehicle??null])
   }
  }
  let result
  if(route==='state'&&req.query.vehicle){
   const vin=req.query.vehicle
   check(uuid(vin))
   const assets=await q("SELECT a.*,estimate(a.model,a.hp,a.km) own,EXISTS(SELECT FROM listings WHERE asset IN(a.id,a.vehicle) AND status='open') AS listed FROM assets a WHERE owner=$1 AND NOT consumed AND (id=$2 OR vehicle=$2) ORDER BY id",[player.id,vin])
   value(assets)
   result={version:1,vehicle:vin,assets}
  }else if(route==='receipt'){
   const key=req.query.key
   check(uuid(key))
   const [r]=await q('SELECT revision,settled FROM receipts WHERE player=$1 AND key=$2',[player.id,key])
   result={key,status:r?'committed':'unknown',...r}
  }else if(route==='page'){
   const {after=null,kind}=req.query
   check(after===null||uuid(after))
   const pages={market:"SELECT id,price,asset FROM listings WHERE status='open'",players:'SELECT id,name,xp FROM players WHERE true',ledger:'SELECT id,amount,memo,time FROM entries WHERE player=$2',garage:'SELECT id,model,hp,km,vehicle FROM assets WHERE owner=$2 AND NOT consumed'}
   check(typeof kind==='string'&&Object.hasOwn(pages,kind))
   const rows=await q(pages[kind]+' AND ($1::uuid IS NULL OR id>$1) ORDER BY id LIMIT 26',pages[kind].includes('$2')?[after,player.id]:[after])
   result={rows:rows.slice(0,25),next:rows.length>25?rows[24].id:null}
  }else if(route==='market')result=await search(q,req.query)
  else if(route==='history')result=await history(q,player.id,req.query)
  else if(route==='provenance')result=await provenance(q,req.query)
  else if(route==='profile')result=await profile(q,player.id,req.query.name)
  else if(route==='players')result=await discover(q,player.id,req.query)
  else{
   if(route==='state'&&req.get('X-Window')!=='1')res.set('Deprecation','true')
   result=route==='logout'?{ok:true}:route==='ticket'?{version:1,ticket:token,room:b.room,expires:60}:await state(q,player.id,req)
  }
  await q('COMMIT')
  if(login&&native)result.token=token
  if(login&&!native)res.cookie('sid',token,{httpOnly:true,sameSite:'strict',secure:process.env.NODE_ENV==='production',maxAge:28800000})
  if(route==='logout'&&!native)res.clearCookie('sid')
  if(process.env.NODE_ENV==='test'&&route==='action'&&req.get('X-Drop')==='1')return res.destroy()
  return res.json(result)
 }catch(e){await q('ROLLBACK')
  if(!['40001','40P01'].includes(e.code)||attempt>=4)throw e
 }finally{client.release()}
 }
})
app.use((e,req,res,next)=>{
 if(!e.public&&e.code!=="23505")console.error('Request rejected',e.code||e.type)
 res.status(e.public?e.status:e.code==='23505'?409:e.status===400?400:500).json({error:e.public?e.message:e.code==='23505'?'Already registered or reserved':'Request rejected'})
})
app.listen(port,'127.0.0.1',()=>console.log('Network ready',port))
