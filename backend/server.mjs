import {worksState} from './works.mjs'
import {board} from './community.mjs'
import express from 'express'
import {rateLimit} from 'express-rate-limit'
import cookies from 'cookie-parser'
import {randomBytes,createHash,scrypt,timingSafeEqual} from 'node:crypto'
import {promisify} from 'node:util'
import fs from 'node:fs'
import pg from 'pg'
import {prices,check,uuid,money,issue,act} from './economy.mjs'
const app=express(), port=Number(process.env.PORT||4177)
const db=new pg.Pool(process.env.DATABASE_URL?{connectionString:process.env.DATABASE_URL}:{host:'127.0.0.1',port:55437,user:'postgres',database:'postgres',password:fs.readFileSync('.data/key','utf8')})
const migration=await db.connect()
try{
 await migration.query('BEGIN')
 await migration.query('CREATE TABLE IF NOT EXISTS migrations(version int PRIMARY KEY)')
 await migration.query('LOCK TABLE migrations IN EXCLUSIVE MODE')
 for(const [index,file] of ['schema.sql','works.sql'].entries()){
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
app.use(['/api/v1/login','/api/v1/register'],rateLimit({message:{error:"Slow down"},limit:30,windowMs:60000}))
async function state(q,p){
 const [user]=await q('SELECT id,name,revision,balance,xp,materials FROM players WHERE id=$1',[p])
 user.balance=Number(user.balance)
 const assets=await q("SELECT a.*,EXISTS(SELECT FROM listings WHERE asset IN(a.id,a.vehicle) AND status='open') AS listed FROM assets a WHERE owner=$1 AND NOT consumed ORDER BY id",[p])
 for(const a of assets)a.value=prices[a.model]
 const listings=await q("SELECT l.id,l.price,l.asset,u.name AS seller,coalesce(a.kind,'material') kind,coalesce(a.model,'alloy') model,coalesce(a.hp,100) hp,coalesce(a.km,0) km,coalesce(a.history,'{}') history FROM listings l JOIN players u ON u.id=l.seller LEFT JOIN assets a ON a.id=l.asset WHERE status='open' ORDER BY l.id")
 const ledger=await q('SELECT id,amount,memo,time FROM entries WHERE player=$1 ORDER BY time DESC,id DESC LIMIT 100',[p])
 const players=await q("SELECT name,xp,ARRAY(SELECT model FROM assets a JOIN showcases s ON s.vehicle=a.id AND s.player=u.id WHERE a.owner=u.id) cars FROM players u ORDER BY name LIMIT 50")
 return {version:1,...user,...await worksState(q,p),...await board(q),assets,listings,ledger,players,notifications:ledger.filter(r=>r.amount>0&&r.memo.startsWith('Market')).map(r=>'Sold • '+r.amount+' cents • '+r.memo)}
}
app.all('/api/v1/:route',async(req,res)=>{
 res.set('Cache-Control','no-store')
 const route=req.params.route,b=req.body
 check(req.method==='GET'?['state','receipt','page'].includes(route):req.method==='POST'&&['login','logout','register','action'].includes(route)&&req.get('X-Outshift')==='1'&&req.is('json')&&b,'Bad request',400)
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
    await issue(q,player,'vela')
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
  }
  let result
  if(route==='state'&&req.query.vehicle){
   const vin=req.query.vehicle
   check(uuid(vin))
   const assets=await q("SELECT a.*,EXISTS(SELECT FROM listings WHERE asset IN(a.id,a.vehicle) AND status='open') AS listed FROM assets a WHERE owner=$1 AND NOT consumed AND (id=$2 OR vehicle=$2) ORDER BY id",[player.id,vin])
   for(const a of assets)a.value=prices[a.model]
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
  }else result=route==='logout'?{ok:true}:await state(q,player.id)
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
