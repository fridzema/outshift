import {community} from './community.mjs'
import {work} from './works.mjs'
import {chain,gain} from './chains.mjs'
import {social,blocked} from './social.mjs'
import {business} from './business.mjs'
import contract from './contract.json' with {type:'json'}
const fields=new Map(Object.entries(contract.actions))
export const prices={alloy:1000,vela:50000,kestrel:80000,atlas:70000,factory:12000,rs:22000,stock6:8000,close6:15000,tour6:11000,road:4000,sport:8000,slide:7000}
const slots={factory:'engine',rs:'engine',stock6:'gearbox',close6:'gearbox',tour6:'gearbox',road:'tires',sport:'tires',slide:'tires'}
export function check(ok,message='Unavailable',status=409){
 if(!ok) throw Object.assign(new Error(message),{status,public:true})
}
export const uuid=s=>typeof s==='string' && /^[a-f0-9]{8}(-[a-f0-9]{4}){3}-[a-f0-9]{12}$/.test(s)
// Earned cents are spent first; starter-grant cents cover only the remainder and stay bound wherever they go: a payee receives them as bound cents,
// and anything bought with them is bound. Bound value is usable but never becomes transferable wealth.
// Returns the bound cents used so callers can bind outputs or escrow.
export async function money(q,from,to,n,memo,bound=null,escrow=null,service=null){
 let used=bound??0
 if(from){
  const [r]=await q(`UPDATE players SET balance=balance-$2,bound=bound-greatest(0,$2-(balance-bound))
   WHERE id=$1 AND balance>=$2 RETURNING (SELECT bound FROM players WHERE id=$1)-bound AS used`,[from,n])
  check(r,'Insufficient funds')
  used=Number(r.used)
 }
 if(to) await q('UPDATE players SET balance=balance+$2,bound=bound+$3 WHERE id=$1',[to,n,Math.min(used,n)])
 await q('INSERT INTO transfers(payer,payee,amount,memo,escrow,service) VALUES($1,$2,$3,$4,$5,$6)',[from,to,n,memo,escrow,service])
 return used
}
// Consume materials, bound units first. Returns true when any bound unit was used.
export async function useMaterials(q,id,n,transferable=false){
 const [r]=await q(`UPDATE players SET materials=materials-$2,bound_materials=CASE WHEN $3 THEN bound_materials ELSE bound_materials-greatest(0,$2-(materials-bound_materials)) END
  WHERE id=$1 AND materials>=$2 AND (NOT $3 OR materials-bound_materials>=$2) RETURNING (SELECT bound_materials FROM players WHERE id=$1)-bound_materials AS used`,[id,n,transferable])
 if(!r){
  const [b]=await q('SELECT materials>=$2 AS enough FROM players WHERE id=$1',[id,n])
  check(false,b?.enough?'Starter alloy stays with this account':'Need more alloy')
 }
 return r.used>0
}
export async function issue(q,p,model,parent=null,bound=false){
 const slot=slots[model]
 const [a]=await q('INSERT INTO assets(owner,kind,model,slot,vehicle,history,bound) VALUES($1,$2,$3,$4,$5,ARRAY[$6::text],$7) RETURNING id',[p.id,slot?'component':'vehicle',model,slot,parent,'Issued to '+p.name+(bound?' • starter grant':''),bound])
 if(!slot) for(const key of ['factory','stock6','road']) await issue(q,p,key,a.id,bound)
 return a
}
// Restock by elapsed server time, then price by scarcity: base price at half stock or more,
// rising linearly to +50% when empty. Returns the settled price, or fails when sold out.
export const restock=`UPDATE supply SET stock=least(cap,stock+floor(extract(epoch FROM now()-updated_at)/3600*per_hour)::int),
 updated_at=CASE WHEN stock>=cap THEN now() ELSE updated_at+make_interval(secs=>floor(extract(epoch FROM now()-updated_at)/3600*per_hour)*3600.0/per_hour) END`
export const priced='(base+(base*greatest(0,cap/2.0-stock)/cap)::int)'
export async function draw(q,model){
 await q(restock+' WHERE model=$1',[model])
 const [r]=await q(`UPDATE supply SET stock=stock-1,sold=sold+1 WHERE model=$1 AND stock>0 RETURNING ${priced.replaceAll('stock','(stock+1)')} AS price`,[model])
 check(r,'Sold out at the dealer. New stock arrives over time')
 return r.price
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
 if(['perform','cancelService'].includes(op)&&uuid(b.order))affected.push(...(await q('SELECT o.customer,s.owner FROM service_orders o JOIN businesses s ON s.id=o.business WHERE o.id=$1',[b.order])).flatMap(r=>[r.customer,r.owner]))
 await q('SELECT id FROM players WHERE id=ANY($1) ORDER BY id FOR UPDATE',[affected])
 await q('UPDATE players SET revision=revision+1 WHERE id=ANY($1)',[affected])
 await q('INSERT INTO receipts SELECT id,$2,$3,revision,now() FROM players WHERE id=$1',[id,key,b])
 await q("SELECT set_config('outshift.op',$1,true),set_config('outshift.actor',$2,true)",[op,id])
 if(['found','join','leave','showcase','hide','invite','decline','policy','promote','demote','kick','transfer'].includes(op))return community(q,p,b)
 if(['openBusiness','expand','hire','fire','requestService','cancelService','perform'].includes(op))return business(q,p,b)
 if(['profile','befriend','respond','unfriend','block','unblock','report'].includes(op))return social(q,p,b)
 if(['buyResource','dismantle','fabricate'].includes(op))return chain(q,p,b)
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
  let cost,bound=false
  if(op==='supply')cost=await draw(q,model)
  if(op==='craft'){
   check(['sport','close6'].includes(model))
   bound=await useMaterials(q,id,model==='sport'?2:3)
   cost=model==='sport'?500:1000
  }
  bound=(await money(q,id,null,cost,op+' '+model))>0||bound
  if(model==='alloy') await q('UPDATE players SET materials=materials+1,bound_materials=bound_materials+$2 WHERE id=$1',[id,bound?1:0])
  else await issue(q,p,model,null,bound)
 }else if(op==='contract'){
  check((await q("SELECT xp FROM players WHERE id=$1",[id]))[0].xp<30,"Supply order fulfilled")
  const [part]=await q("SELECT id FROM assets WHERE owner=$1 AND NOT consumed AND vehicle IS NULL AND model='sport' AND NOT EXISTS(SELECT FROM listings WHERE asset=assets.id AND status='open') LIMIT 1",[id])
  check(part,'Supply a stored sport set')
  await q('UPDATE assets SET consumed=true WHERE id=$1',[part.id])
  await money(q,null,id,5000,'Contract • sport tires')
  await q('UPDATE players SET xp=xp+10 WHERE id=$1',[id])
 }else if(op==='list'){
  check(Number.isSafeInteger(price)&&price>=1&&price<=10000000,'Invalid cents',400)
  if(asset==='alloy')await useMaterials(q,id,1,true)
  else{
   const a=await owned(asset)
   check(!a.vehicle,'Remove installed part first')
   check(!(await q("SELECT 1 FROM service_orders WHERE vehicle=$1 AND status='open'",[asset])).length,'Car is booked into a workshop')
   check(!(await q('SELECT id FROM assets WHERE (id=$1 OR vehicle=$1) AND bound AND NOT consumed',[asset])).length,'Starter-grant items cannot be sold to other drivers')
  }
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
   check(!(await blocked(q,id,l.seller)),'Unavailable')
   await money(q,id,l.seller,l.price,'Market '+listing)
   await gain(q,l.seller,'trading')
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
