import {community} from './community.mjs'
import {work} from './works.mjs'
import contract from './contract.json' with {type:'json'}
const fields=new Map(Object.entries(contract.actions))
export const prices={alloy:1000,vela:50000,kestrel:80000,atlas:70000,factory:12000,rs:22000,stock6:8000,close6:15000,tour6:11000,road:4000,sport:8000,slide:7000}
const slots={factory:'engine',rs:'engine',stock6:'gearbox',close6:'gearbox',tour6:'gearbox',road:'tires',sport:'tires',slide:'tires'}
export function check(ok,message='Unavailable',status=409){
 if(!ok) throw Object.assign(new Error(message),{status,public:true})
}
export const uuid=s=>typeof s==='string' && /^[a-f0-9]{8}(-[a-f0-9]{4}){3}-[a-f0-9]{12}$/.test(s)
export async function money(q,from,to,n,memo){
 if(from) check((await q('UPDATE players SET balance=balance-$2 WHERE id=$1 AND balance >= $2 RETURNING id',[from,n])).length,'Insufficient funds')
 if(to) await q('UPDATE players SET balance=balance+$2 WHERE id=$1',[to,n])
 await q('INSERT INTO transfers(payer,payee,amount,memo) VALUES($1,$2,$3,$4)',[from,to,n,memo])
}
export async function issue(q,p,model,parent=null){
 const slot=slots[model]
 const [a]=await q('INSERT INTO assets(owner,kind,model,slot,vehicle,history) VALUES($1,$2,$3,$4,$5,ARRAY[$6::text]) RETURNING id',[p.id,slot?'component':'vehicle',model,slot,parent,'Issued to '+p.name])
 if(!slot) for(const key of ['factory','stock6','road']) await issue(q,p,key,a.id)
}
export async function act(q,p,b){
 const {key,op,asset,vehicle,price,model,listing}=b
 check(uuid(key)&&fields.has(op)&&Object.keys(b).every(k=>['key','op',...fields.get(op)].includes(k)),'Invalid action',400)
 const id=p.id
 const [prior]=await q('SELECT request=$3::jsonb AS same FROM receipts WHERE player=$1 AND key=$2',[id,key,b])
 if(prior){check(prior.same,'Key reused');return}
 const affected=[id]
 if(op==='buy'&&uuid(listing))affected.push(...(await q('SELECT seller FROM listings WHERE id=$1',[listing])).map(x=>x.seller))
 if(op==='deliver'&&uuid(b.order))affected.push(...(await q('SELECT owner FROM alloy_orders WHERE id=$1',[b.order])).map(x=>x.owner))
 await q('SELECT id FROM players WHERE id=ANY($1) ORDER BY id FOR UPDATE',[affected])
 await q('UPDATE players SET revision=revision+1 WHERE id=ANY($1)',[affected])
 await q('INSERT INTO receipts SELECT id,$2,$3,revision,now() FROM players WHERE id=$1',[id,key,b])
 if(['found','join','leave','showcase','hide'].includes(op))return community(q,p,b)
 if(['manufacture','collect','project','restore','commission','accept','deliver','cancelOrder'].includes(op))return work(q,p,b)
 async function stock(delta){
  check((await q('UPDATE players SET materials=materials+$2 WHERE id=$1 AND materials+$2>=0 RETURNING id',[id,delta])).length,'Need more alloy')
 }
 async function owned(ref){
  check(uuid(ref))
  const [a]=await q("SELECT * FROM assets WHERE id=$1 AND owner=$2 AND NOT consumed AND NOT EXISTS(SELECT FROM listings WHERE asset IN ($1,assets.vehicle) AND status='open')",[ref,id])
  check(a);return a
 }
 if(op==='supply'||op==='craft'){
  check(typeof model==='string'&&Object.hasOwn(prices,model),'Unknown supply',400)
  let cost=prices[model]
  if(op==='craft'){
   check(['sport','close6'].includes(model))
   await stock(model==='sport'?-2:-3)
   cost=model==='sport'?500:1000
  }
  await money(q,id,null,cost,op+' '+model)
  if(model==='alloy') await stock(1)
  else await issue(q,p,model)
 }else if(op==='contract'){
  check((await q("SELECT xp FROM players WHERE id=$1",[id]))[0].xp<30,"Supply order fulfilled")
  const [part]=await q("SELECT id FROM assets WHERE owner=$1 AND NOT consumed AND vehicle IS NULL AND model='sport' AND NOT EXISTS(SELECT FROM listings WHERE asset=assets.id AND status='open') LIMIT 1",[id])
  check(part,'Supply a stored sport set')
  await q('UPDATE assets SET consumed=true WHERE id=$1',[part.id])
  await money(q,null,id,5000,'Contract • sport tires')
  await q('UPDATE players SET xp=xp+10 WHERE id=$1',[id])
 }else if(op==='list'){
  check(Number.isSafeInteger(price)&&price>=1&&price<=10000000,'Invalid cents',400)
  if(asset==='alloy')await stock(-1)
  else check(!(await owned(asset)).vehicle,'Remove installed part first')
  await q('INSERT INTO listings(seller,asset,price) VALUES($1,$2,$3)',[id,asset==='alloy'?null:asset,price])
 }else if(op==='install'||op==='remove'){
  const a=await owned(asset)
  check(a.slot)
  if(op==='install'){
   const v=await owned(vehicle)
   check(!a.vehicle&&!v.slot&&(a.model!=='rs'||v.model==='kestrel'),'Incompatible installation')
   await q('UPDATE assets SET vehicle=NULL WHERE vehicle=$1 AND slot=$2',[vehicle,a.slot])
  }else check(a.vehicle)
  await q('UPDATE assets SET vehicle=$1 WHERE id=$2',[vehicle??null,asset])
  await q('UPDATE assets SET history=array_append(history,$2) WHERE id=$1',[vehicle??a.vehicle,op+' '+a.model+' '+asset])
 }else{
  check(uuid(listing))
  const [l]=await q("SELECT * FROM listings WHERE id=$1 AND status='open' FOR UPDATE",[listing])
  check(l,'Listing closed')
  if(op==='cancel'){
   check(l.seller===id)
   if(!l.asset)await stock(1)
   await q("UPDATE listings SET status='cancelled' WHERE id=$1",[listing])
  }else{
   check(l.seller!==id)
   await money(q,id,l.seller,l.price,'Market '+listing)
   if(!l.asset)await stock(1)
   else{
    await q('DELETE FROM showcases WHERE vehicle=$1',[l.asset])
    const rows=await q("UPDATE assets SET owner=$1,history=array_append(history,$4) WHERE owner=$2 AND (id=$3 OR vehicle=$3) RETURNING id",[id,l.seller,l.asset,'Sold to '+p.name+' for '+l.price+' cents • '+listing])
    check(rows.some(r=>r.id===l.asset))
   }
   await q("UPDATE listings SET status='sold',buyer=$2 WHERE id=$1",[listing,id])
  }
 }
}
