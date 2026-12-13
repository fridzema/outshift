import {check,uuid} from './economy.mjs'
export async function community(q,p,b){
 const id=p.id
 if(b.op==='showcase'){
  check(uuid(b.vehicle))
  check((await q("SELECT id FROM assets WHERE id=$1 AND owner=$2 AND kind='vehicle'",[b.vehicle,id])).length)
  await q('INSERT INTO showcases VALUES($1,$2) ON CONFLICT(player) DO UPDATE SET vehicle=$2',[id,b.vehicle])
 }else if(b.op==='hide'){
  await q('DELETE FROM showcases WHERE player=$1',[id])
 }else if(b.op==='leave'){
  check((await q('DELETE FROM membership WHERE player=$1 AND NOT EXISTS(SELECT FROM crews WHERE founder=$1) RETURNING player',[id])).length,'Founder must stay')
 }else{
  let crew=b.crew
  if(b.op==='found'){
   check(typeof b.name==='string'&&/^[A-Za-z0-9][A-Za-z0-9 ]{2,22}$/.test(b.name),'Use 3–23 letters and numbers')
   crew=(await q('INSERT INTO crews(name,founder) VALUES($1,$2) RETURNING id',[b.name,id]))[0].id
  }
  check(uuid(crew)&&(await q('SELECT id FROM crews WHERE id=$1',[crew])).length)
  await q('INSERT INTO membership VALUES($1,$2)',[id,crew])
 }
}
export async function board(q){
 const crews=await q(`SELECT c.*,array_agg(p.name ORDER BY p.name) members,
 sum((SELECT count(*) FROM production_jobs WHERE owner=p.id AND output IS NOT NULL)+
 (SELECT count(*) FROM alloy_orders WHERE contractor=p.id AND status='delivered'))::int score
 FROM crews c JOIN membership m ON m.crew=c.id JOIN players p ON p.id=m.player GROUP BY c.id ORDER BY score DESC,c.id LIMIT 30`)
 const shows=await q('SELECT p.name,a.model,a.km,a.hp,a.id FROM showcases s JOIN players p ON p.id=s.player JOIN assets a ON a.id=s.vehicle AND a.owner=p.id ORDER BY a.id LIMIT 30')
 return {crews,shows}
}
