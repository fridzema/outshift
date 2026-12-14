import {check,uuid,money,issue,useMaterials,draw} from './economy.mjs'
import {contribute} from './community.mjs'
import {gain} from './chains.mjs'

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
  check(!(await q('SELECT id FROM alloy_orders WHERE owner=$1 AND settled_at IS NULL',[id])).length,'Close your active order first')
  const [o]=await q('INSERT INTO alloy_orders(owner) VALUES($1) RETURNING id,price',[id])
  await q('UPDATE alloy_orders SET bound=$2 WHERE id=$1',[o.id,await money(q,id,null,o.price,'Escrow '+o.id,null,o.id)])
 }else{
  check(uuid(order))
  const [o]=await q('SELECT *,now()>=deadline expired FROM alloy_orders WHERE id=$1 AND settled_at IS NULL FOR UPDATE',[order])
  check(o,'Order closed')
  if(op==='accept'){
   check(o.owner!==id&&!o.expired&&!o.contractor)
   await q("UPDATE alloy_orders SET contractor=$2,status='accepted' WHERE id=$1",[order,id])
  }else if(op==='deliver'){
   check(o.contractor===id&&!o.expired)
   await useMaterials(q,id,o.quantity,true)
   await q('UPDATE players SET materials=materials+$2 WHERE id=$1',[o.owner,o.quantity])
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
