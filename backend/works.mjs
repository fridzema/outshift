import {check,uuid,money,issue,useMaterials,draw} from './economy.mjs'
import {contribute} from './community.mjs'
import {gain,add,take} from './chains.mjs'
import {blocked} from './social.mjs'
const resources=['steel','rubber','electronics']
const parts=['close6','tour6','rs','sport','slide','road','factory','stock6']

// The caller holds the actor's row lock and owns the receipt transaction.
export async function worksState(q,id){
 const jobs=await q(`SELECT *, CASE WHEN output IS NOT NULL THEN 'collected'
   WHEN ready_at<=now() THEN 'ready' ELSE 'running' END status
   FROM production_jobs WHERE owner=$1 ORDER BY started_at DESC,id LIMIT 20`,[id])
 const orders=await q(`SELECT * FROM alloy_orders
   WHERE owner=$1 OR contractor=$1 OR (status='open' AND deadline>now())
   ORDER BY (settled_at IS NULL) DESC, (owner=$1 OR contractor IS NOT DISTINCT FROM $1) DESC,
   created_at DESC,id LIMIT 50`,[id])
 return {jobs,orders}
}

export async function work(q,p,b){
 const {op,job,vehicle,order}=b
 const id=p.id
 if(op==='manufacture'){
  check(!(await q('SELECT id FROM production_jobs WHERE owner=$1 AND output IS NULL',[id])).length,'Collect your previous gearbox first')
  const bound=await useMaterials(q,id,3)
  const paid=await money(q,id,null,500,'Gear press')
  await q('INSERT INTO production_jobs(owner,bound) VALUES($1,$2)',[id,bound||paid>0])
 }else if(op==='collect'){
  check(uuid(job))
  const [j]=await q('SELECT bound FROM production_jobs WHERE id=$1 AND owner=$2 AND output IS NULL AND ready_at<=now() FOR UPDATE',[job,id])
  check(j,'Press not ready or already collected')
  const [part]=await q(`INSERT INTO assets(owner,kind,model,slot,history,bound)
   VALUES($1,'component','close6','gearbox',ARRAY[$2::text],$3) RETURNING id`,[id,'Forged by '+p.name+' • '+job,j.bound])
  await q('UPDATE production_jobs SET output=$2 WHERE id=$1',[job,part.id])
  await contribute(q,id,'press')
  await gain(q,id,'manufacturing')
 }else if(op==='project'){
  const bound=(await money(q,id,null,await draw(q,'project'),'Dock salvage • Kestrel'))>0
  const [car]=await q(`INSERT INTO assets(owner,kind,model,hp,km,history,bound)
   VALUES($1,'vehicle','kestrel',36,184252,ARRAY[$2::text],$3) RETURNING id`,[id,'Salvaged by '+p.name+' • gearbox absent',bound])
  for(const part of ['factory','road'])await issue(q,p,part,car.id,bound)
 }else if(op==='restore'){
  check(uuid(vehicle))
  const rows=await q(`UPDATE assets v SET hp=92,history=array_append(history,$3)
    WHERE id=$1 AND owner=$2 AND model='kestrel' AND hp=36 AND NOT consumed
    AND NOT EXISTS(SELECT FROM listings WHERE asset=v.id AND status='open')
    AND EXISTS(SELECT FROM assets WHERE vehicle=v.id AND model='close6' AND NOT consumed)
    AND (SELECT count(*) FROM assets WHERE vehicle=v.id AND NOT consumed)=3 RETURNING id`,
    [vehicle,id,'Restored by '+p.name+' • 184252 km'])
  check(rows.length,'Fit Rally 6, engine and tires to an unlisted project')
  await money(q,id,null,12000,'Restore '+vehicle)
  await gain(q,id,'restoration',3)
 }else if(op==='commission'){
  // Defaults keep the original two-alloy $35 commission for older clients.
  const item=b.item??'alloy',quantity=b.quantity??2,price=b.price??3500
  check(['alloy',...resources,...parts].includes(item),'Unknown deliverable',400)
  check(Number.isSafeInteger(quantity)&&quantity>=1&&quantity<=(parts.includes(item)?1:20)&&Number.isSafeInteger(price)&&price>=100&&price<=1000000,'Choose 1–20 units (one part) and $1–$10,000',400)
  check((await q('SELECT count(*)::int n FROM alloy_orders WHERE owner=$1 AND settled_at IS NULL',[id]))[0].n<3,'Three open contracts at most')
  const [o]=await q('INSERT INTO alloy_orders(owner,item,quantity,price) VALUES($1,$2,$3,$4) RETURNING id,price',[id,item,quantity,price])
  await q('UPDATE alloy_orders SET bound=$2 WHERE id=$1',[o.id,await money(q,id,null,o.price,'Escrow '+o.id,null,o.id)])
 }else{
  check(uuid(order))
  const [o]=await q('SELECT *,now()>=deadline expired FROM alloy_orders WHERE id=$1 AND settled_at IS NULL FOR UPDATE',[order])
  check(o,'Order closed')
  if(op==='accept'){
   check(o.owner!==id&&!o.expired&&!o.contractor)
   check(!(await blocked(q,id,o.owner)),'Unavailable')
   await q("UPDATE alloy_orders SET contractor=$2,status='accepted' WHERE id=$1",[order,id])
  }else if(op==='deliver'){
   check(o.contractor===id&&!o.expired)
   // Only earned goods can be delivered; the deliverable is validated and moved before payment is released.
   if(o.item==='alloy'){
    await useMaterials(q,id,o.quantity,true)
    await q('UPDATE players SET materials=materials+$2 WHERE id=$1',[o.owner,o.quantity])
   }else if(resources.includes(o.item)){
    await take(q,id,o.item,o.quantity,true)
    await add(q,o.owner,o.item,o.quantity,false)
   }else{
    const [part]=await q(`SELECT id FROM assets WHERE owner=$1 AND model=$2 AND kind='component' AND vehicle IS NULL AND NOT consumed AND NOT bound
     AND NOT EXISTS(SELECT FROM listings WHERE asset=assets.id AND status='open') ORDER BY hp DESC,id LIMIT 1 FOR UPDATE`,[id,o.item])
    check(part,'Need an unlisted earned '+o.item+' in storage')
    await q('UPDATE assets SET owner=$2,history=array_append(history,$3) WHERE id=$1',[part.id,o.owner,'Delivered under contract '+order])
   }
   await money(q,null,id,o.price,'Fulfilled '+order,o.bound,order)
   await q("UPDATE alloy_orders SET status='delivered',settled_at=now() WHERE id=$1",[order])
   await contribute(q,id,'delivery')
   await gain(q,id,'logistics')
  }else{
   check(op==='cancelOrder')
   if(o.contractor===id&&!o.expired){
    await q("UPDATE alloy_orders SET status='open',contractor=NULL WHERE id=$1",[order])
    return
   }
   check(o.owner===id&&(!o.contractor||o.expired))
   await money(q,null,id,o.price,'Refund '+order,o.bound,order)
   await q("UPDATE alloy_orders SET status='cancelled',contractor=NULL,settled_at=now() WHERE id=$1",[order])
  }
 }
}
