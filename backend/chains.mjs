import {check,uuid,money,issue,draw,useMaterials} from './economy.mjs'
// Three chains. Salvage: dismantle owned parts into steel, rubber and electronics.
// Drivetrain: steel + alloy into a Touring 6 gearbox, steel + electronics into an RS engine (Manufacturing 3).
// Tires: rubber into Slide tires. Earned inputs are consumed first; any bound input binds the output.
export const resources=['steel','rubber','electronics']
const yields={engine:{steel:3,electronics:1},gearbox:{steel:2},tires:{rubber:2}}
export const recipes={
 tour6:{steel:2,alloy:1,fee:800,skill:null},
 slide:{rubber:3,fee:400,skill:null},
 rs:{steel:3,electronics:2,fee:4000,skill:['manufacturing',3]}
}
export async function gain(q,id,skill,n=1){
 await q('INSERT INTO skills VALUES($1,$2,$3) ON CONFLICT(player,skill) DO UPDATE SET points=skills.points+$3',[id,skill,n])
}
export async function add(q,id,resource,n,bound){
 await q('INSERT INTO stocks VALUES($1,$2,$3,$4) ON CONFLICT(player,resource) DO UPDATE SET qty=stocks.qty+$3,bound=stocks.bound+$4',[id,resource,n,bound?n:0])
}
// transferable=true takes only earned units, for deliveries to another driver.
export async function take(q,id,resource,n,transferable=false){
 const [r]=await q(`UPDATE stocks SET qty=qty-$3,bound=CASE WHEN $4 THEN bound ELSE bound-greatest(0,$3-(qty-bound)) END
  WHERE player=$1 AND resource=$2 AND qty>=$3 AND (NOT $4 OR qty-bound>=$3)
  RETURNING (SELECT bound FROM stocks WHERE player=$1 AND resource=$2)-bound AS used`,[id,resource,n,transferable])
 check(r,transferable?'Need '+n+' earned '+resource:'Need '+n+' '+resource)
 return r.used>0
}
export async function chain(q,p,b){
 const id=p.id
 if(b.op==='buyResource'){
  check(resources.includes(b.model),'Unknown resource',400)
  const used=await money(q,id,null,await draw(q,b.model),'supply '+b.model)
  await add(q,id,b.model,1,used>0)
 }else if(b.op==='dismantle'){
  check(uuid(b.asset))
  const [a]=await q(`UPDATE assets SET consumed=true,history=array_append(history,$3) WHERE id=$1 AND owner=$2 AND kind='component' AND vehicle IS NULL AND NOT consumed
   AND NOT EXISTS(SELECT FROM listings WHERE asset=$1 AND status='open') RETURNING slot,hp,bound`,[b.asset,id,'Dismantled by '+p.name])
  check(a,'Remove and unlist the part first')
  // Worn parts return less: below 50% condition yields half, rounded down.
  for(const [r,n] of Object.entries(yields[a.slot]))if(Math.floor(a.hp>=50?n:n/2))await add(q,id,r,Math.floor(a.hp>=50?n:n/2),a.bound)
  await gain(q,id,'mechanics')
 }else{
  check(b.op==='fabricate'&&Object.hasOwn(recipes,b.model),'Unknown recipe',400)
  const r=recipes[b.model]
  if(r.skill){
   const [s]=await q('SELECT points FROM skills WHERE player=$1 AND skill=$2',[id,r.skill[0]])
   check((s?.points??0)>=r.skill[1],'Requires '+r.skill[0]+' '+r.skill[1])
  }
  let bound=false
  for(const res of resources)if(r[res])bound=(await take(q,id,res,r[res]))||bound
  if(r.alloy)bound=(await useMaterials(q,id,r.alloy))||bound
  bound=(await money(q,id,null,r.fee,'Fabricate '+b.model))>0||bound
  const a=await issue(q,p,b.model,null,bound)
  await q('UPDATE assets SET history=array_append(history,$2) WHERE id=$1',[a.id,'Fabricated by '+p.name])
  await gain(q,id,'manufacturing')
 }
}
export async function chainState(q,id){
 const rows=await q('SELECT resource,qty,bound FROM stocks WHERE player=$1',[id])
 const skills=Object.fromEntries((await q('SELECT skill,points FROM skills WHERE player=$1',[id])).map(s=>[s.skill,s.points]))
 return {resources:Object.fromEntries(resources.map(r=>{const x=rows.find(s=>s.resource===r);return [r,{qty:x?.qty??0,bound:x?.bound??0}]})),skills,recipes}
}
