import {check,uuid,money} from './economy.mjs'
import {gain,take} from './chains.mjs'
import {blocked} from './social.mjs'
// A service lifts a car's condition by up to 20 points, never past 92% (wear that cannot be reversed).
// The shop spends 1 steel and 1 rubber from its owner's stock and a $5 operating cost. The escrowed fee pays
// the performing mechanic 30% when staff did the work, the rest to the owner. Reputation rises per completed job.
export const SERVICE={lift:20,ceiling:92,mechanicShare:0.3,operating:500}
const money2=(q,from,to,n,memo,bound,service)=>money(q,from,to,n,memo,bound,null,service)
async function staffOf(q,id){
 const [own]=await q('SELECT id,bays FROM businesses WHERE owner=$1',[id])
 if(own)return {business:own.id,owner:true,bays:own.bays}
 const [s]=await q('SELECT business FROM business_staff WHERE player=$1',[id])
 return s?{business:s.business,owner:false}:null
}
export async function business(q,p,b){
 const id=p.id,op=b.op
 if(op==='openBusiness'){
  check(typeof b.name==='string'&&/^[A-Za-z0-9][A-Za-z0-9 ]{2,22}$/.test(b.name),'Use 3–23 letters and numbers')
  check(!(await staffOf(q,id)),'Already part of a workshop')
  check((await q('SELECT points FROM skills WHERE player=$1 AND skill=$2',[id,'mechanics']))[0]?.points>=2,'Requires Mechanics 2')
  await money(q,id,null,25000,'Workshop license')
  await q('INSERT INTO businesses(name,owner) VALUES($1,$2)',[b.name.trim(),id])
 }else if(op==='expand'){
  const [s]=await q('SELECT id,bays FROM businesses WHERE owner=$1 FOR UPDATE',[id])
  check(s&&s.bays<4,'Owner only, four bays at most')
  await money(q,id,null,20000*(s.bays-1),'Workshop bay')
  await q('UPDATE businesses SET bays=bays+1 WHERE id=$1',[s.id])
 }else if(op==='hire'||op==='fire'){
  const [s]=await q('SELECT id FROM businesses WHERE owner=$1',[id])
  check(s,'Owner only')
  check(typeof b.name==='string'&&/^[a-zA-Z0-9_]{3,24}$/.test(b.name),'Unknown driver',400)
  const [t]=await q('SELECT id FROM players WHERE lower(name)=lower($1)',[b.name])
  check(t&&t.id!==id,'Unknown driver')
  if(op==='hire'){
   check(!(await blocked(q,id,t.id)),'Unavailable')
   check(!(await staffOf(q,t.id)),'Already part of a workshop')
   check((await q('SELECT 1 FROM friendships WHERE accepted AND a=least($1::uuid,$2::uuid) AND b=greatest($1::uuid,$2::uuid)',[id,t.id])).length,'Hire friends only')
   await q('INSERT INTO business_staff VALUES($1,$2)',[s.id,t.id])
  }else check((await q('DELETE FROM business_staff WHERE business=$1 AND player=$2 RETURNING player',[s.id,t.id])).length,'Not on staff')
 }else if(op==='requestService'){
  check(uuid(b.business)&&uuid(b.vehicle)&&Number.isSafeInteger(b.fee)&&b.fee>=1000&&b.fee<=1000000,'Choose a car and a fee of $10–$10,000',400)
  const [s]=await q('SELECT owner,bays FROM businesses WHERE id=$1',[b.business])
  check(s&&s.owner!==id,'Choose another workshop')
  check(!(await blocked(q,id,s.owner)),'Unavailable')
  const [v]=await q(`SELECT hp FROM assets WHERE id=$1 AND owner=$2 AND kind='vehicle' AND NOT consumed
   AND NOT EXISTS(SELECT FROM listings WHERE asset=$1 AND status='open')`,[b.vehicle,id])
  check(v&&v.hp<SERVICE.ceiling,'Choose an unlisted car below 92%')
  check((await q("SELECT count(*)::int n FROM service_orders WHERE business=$1 AND status='open'",[b.business]))[0].n<s.bays,'All bays are booked')
  const [o]=await q('INSERT INTO service_orders(business,customer,vehicle,fee) VALUES($1,$2,$3,$4) RETURNING id',[b.business,id,b.vehicle,b.fee])
  await q('UPDATE service_orders SET bound=$2 WHERE id=$1',[o.id,await money2(q,id,null,b.fee,'Service escrow '+o.id,null,o.id)])
 }else{
  check(uuid(b.order))
  const [o]=await q("SELECT o.*,s.owner FROM service_orders o JOIN businesses s ON s.id=o.business WHERE o.id=$1 AND o.status='open' FOR UPDATE OF o",[b.order])
  check(o,'Order closed')
  if(op==='cancelService'){
   check(o.customer===id||o.owner===id,'Customer or owner only')
   await money2(q,null,o.customer,o.fee,'Service refund '+o.id,o.bound,o.id)
   await q("UPDATE service_orders SET status='cancelled',settled_at=now() WHERE id=$1",[o.id])
  }else{
   check(op==='perform')
   const me=await staffOf(q,id)
   check(me?.business===o.business,'Workshop staff only')
   // The customer's car must still be theirs and unlisted; otherwise the order refunds instead.
   const [v]=await q(`SELECT hp FROM assets WHERE id=$1 AND owner=$2 AND NOT consumed AND NOT EXISTS(SELECT FROM listings WHERE asset=$1 AND status='open') FOR UPDATE`,[o.vehicle,o.customer])
   check(v,'The car changed hands or is listed. Cancel to refund')
   await take(q,o.owner,'steel',1);await take(q,o.owner,'rubber',1)
   await money(q,o.owner,null,SERVICE.operating,'Workshop operating cost')
   const to=Math.min(SERVICE.ceiling,v.hp+SERVICE.lift)
   await q("SELECT set_config('outshift.op','service',true)")
   await q('UPDATE assets SET hp=$2,history=array_append(history,$3) WHERE id=$1',[o.vehicle,to,'Serviced by '+p.name+' • '+v.hp+'% to '+to+'%'])
   const cut=o.owner===id?0:Math.floor(o.fee*SERVICE.mechanicShare)
   if(cut)await money2(q,null,id,cut,'Service labour '+o.id,Math.min(o.bound,cut),o.id)
   await money2(q,null,o.owner,o.fee-cut,'Service revenue '+o.id,Math.max(0,o.bound-cut),o.id)
   await q("UPDATE service_orders SET status='done',settled_at=now(),mechanic=$2,detail=$3 WHERE id=$1",[o.id,id,{from:v.hp,to}])
   await q('UPDATE businesses SET reputation=reputation+1 WHERE id=$1',[o.business])
   await gain(q,id,'mechanics')
  }
 }
}
export async function businessState(q,id){
 const [mine]=await q(`SELECT b.id,b.name,b.bays,b.reputation,b.owner=$1 AS owner,o.name AS "ownerName" FROM businesses b JOIN players o ON o.id=b.owner
  WHERE b.owner=$1 OR b.id=(SELECT business FROM business_staff WHERE player=$1)`,[id])
 let queue=[],staff=[]
 if(mine){
  queue=await q(`SELECT o.id,o.fee,o.status,o.created_at,u.name AS customer,a.model,a.hp,a.id AS vehicle FROM service_orders o JOIN players u ON u.id=o.customer
   JOIN assets a ON a.id=o.vehicle WHERE o.business=$1 AND o.status='open' ORDER BY o.created_at LIMIT 10`,[mine.id])
  staff=(await q('SELECT u.name FROM business_staff s JOIN players u ON u.id=s.player WHERE s.business=$1 ORDER BY lower(u.name) LIMIT 20',[mine.id])).map(r=>r.name)
 }
 const workshops=await q(`SELECT b.id,b.name,b.bays,b.reputation,u.name AS owner,(SELECT count(*)::int FROM service_orders WHERE business=b.id AND status='open') booked
  FROM businesses b JOIN players u ON u.id=b.owner WHERE NOT EXISTS(SELECT FROM blocks WHERE (blocker=b.owner AND blocked=$1) OR (blocker=$1 AND blocked=b.owner))
  ORDER BY b.reputation DESC,b.id LIMIT 20`,[id])
 const bookings=await q(`SELECT o.id,o.fee,o.status,b.name AS workshop,a.model,o.detail FROM service_orders o JOIN businesses b ON b.id=o.business JOIN assets a ON a.id=o.vehicle
  WHERE o.customer=$1 ORDER BY o.created_at DESC LIMIT 10`,[id])
 return {workshop:mine?{...mine,queue,staff}:null,workshops,bookings}
}
