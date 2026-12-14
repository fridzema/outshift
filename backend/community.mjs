import {check,uuid} from './economy.mjs'
const log=(q,crew,actor,kind,subject=null,points=0)=>q('INSERT INTO crew_events(crew,actor,subject,kind,points) VALUES($1,$2,$3,$4,$5)',[crew,actor,subject,kind,points])
// Credit a verified contribution to the actor's crew at settlement time. History never moves with membership.
export async function contribute(q,player,kind){
 const [m]=await q('SELECT crew FROM membership WHERE player=$1',[player])
 if(m)await log(q,m.crew,player,kind,null,1)
}
async function target(q,name){
 check(typeof name==='string'&&/^[a-zA-Z0-9_]{3,24}$/.test(name),'Unknown driver',400)
 const [t]=await q('SELECT id FROM players WHERE lower(name)=lower($1)',[name])
 check(t,'Unknown driver');return t.id
}
export async function community(q,p,b){
 const id=p.id,op=b.op
 const [me]=await q('SELECT crew,role FROM membership WHERE player=$1',[id])
 const rank={owner:3,officer:2,member:1}
 if(op==='showcase'){
  check(uuid(b.vehicle))
  check((await q("SELECT id FROM assets WHERE id=$1 AND owner=$2 AND kind='vehicle'",[b.vehicle,id])).length)
  await q('INSERT INTO showcases VALUES($1,$2) ON CONFLICT(player) DO UPDATE SET vehicle=$2',[id,b.vehicle])
 }else if(op==='hide'){
  await q('DELETE FROM showcases WHERE player=$1',[id])
 }else if(op==='leave'){
  check(me,'Not in a crew')
  const [{n}]=await q('SELECT count(*)::int n FROM membership WHERE crew=$1',[me.crew])
  check(me.role!=='owner'||n===1,'Transfer ownership before leaving')
  await q('DELETE FROM membership WHERE player=$1',[id])
  await log(q,me.crew,id,n===1?'disbanded':'left')
  if(n===1)await q('UPDATE crews SET open=false,founder=NULL WHERE id=$1',[me.crew])
 }else if(op==='found'){
  check(!me,'Leave your crew first')
  check(typeof b.name==='string'&&/^[A-Za-z0-9][A-Za-z0-9 ]{2,22}$/.test(b.name),'Use 3–23 letters and numbers')
  const [c]=await q('INSERT INTO crews(name,founder) VALUES($1,$2) RETURNING id',[b.name,id])
  await q("INSERT INTO membership VALUES($1,$2,'owner')",[id,c.id])
  await log(q,c.id,id,'founded')
 }else if(op==='join'){
  check(!me,'Leave your crew first')
  check(uuid(b.crew))
  const [c]=await q('SELECT open,EXISTS(SELECT FROM membership WHERE crew=crews.id) alive FROM crews WHERE id=$1',[b.crew])
  check(c?.alive,'Crew not found')
  const invited=(await q('DELETE FROM invites WHERE crew=$1 AND player=$2 RETURNING by',[b.crew,id])).length
  check(c.open||invited,'Invitation required')
  await q('INSERT INTO membership VALUES($1,$2)',[id,b.crew])
  await log(q,b.crew,id,invited?'accepted invite':'joined')
 }else if(op==='invite'){
  check(me&&rank[me.role]>=2,'Officers and owners invite')
  const t=await target(q,b.name)
  check(!(await q('SELECT 1 FROM blocks WHERE (blocker=$1 AND blocked=$2) OR (blocker=$2 AND blocked=$1)',[id,t])).length,'Unavailable')
  check(!(await q('SELECT FROM membership WHERE player=$1 AND crew=$2',[t,me.crew])).length,'Already a member')
  await q('INSERT INTO invites(crew,player,by) VALUES($1,$2,$3) ON CONFLICT DO NOTHING',[me.crew,t,id])
  await log(q,me.crew,id,'invited',t)
 }else if(op==='decline'){
  check(uuid(b.crew))
  check((await q('DELETE FROM invites WHERE crew=$1 AND player=$2 RETURNING by',[b.crew,id])).length,'No invitation')
 }else if(op==='policy'){
  check(me?.role==='owner'&&typeof b.open==='boolean','Owner only')
  await q('UPDATE crews SET open=$2 WHERE id=$1',[me.crew,b.open])
  await log(q,me.crew,id,b.open?'opened':'closed')
 }else{
  check(['promote','demote','kick','transfer'].includes(op))
  check(me,'Not in a crew')
  const t=await target(q,b.name)
  check(t!==id,'Choose another member')
  const [them]=await q('SELECT role FROM membership WHERE player=$1 AND crew=$2 FOR UPDATE',[t,me.crew])
  check(them,'Not a member of your crew')
  if(op==='kick'){
   check(rank[me.role]>=2&&rank[me.role]>rank[them.role],'You cannot remove this member')
   await q('DELETE FROM membership WHERE player=$1',[t])
  }else{
   check(me.role==='owner','Owner only')
   if(op==='transfer'){
    await q("UPDATE membership SET role='officer' WHERE player=$1",[id])
    await q("UPDATE membership SET role='owner' WHERE player=$1",[t])
    await q('UPDATE crews SET founder=$2 WHERE id=$1',[me.crew,t])
   }else{
    check(them.role===(op==='promote'?'member':'officer'),'Role unchanged')
    await q('UPDATE membership SET role=$2 WHERE player=$1',[t,op==='promote'?'officer':'member'])
   }
  }
  await log(q,me.crew,id,op,t)
 }
}
export async function board(q,player){
 const crews=await q(`SELECT c.id,c.name,c.open,o.player AS founder,
  ARRAY(SELECT p.name FROM membership m JOIN players p ON p.id=m.player WHERE m.crew=c.id ORDER BY p.name LIMIT 50) members,
  (SELECT count(*)::int FROM membership WHERE crew=c.id) size,
  (SELECT coalesce(sum(points),0)::int FROM crew_events WHERE crew=c.id) score
  FROM crews c JOIN membership o ON o.crew=c.id AND o.role='owner' ORDER BY score DESC,c.id LIMIT 30`)
 const shows=await q('SELECT p.name,a.model,a.km,a.hp,a.id FROM showcases s JOIN players p ON p.id=s.player JOIN assets a ON a.id=s.vehicle AND a.owner=p.id ORDER BY a.id LIMIT 30')
 if(!player)return {crews,shows}
 const [crew]=await q(`SELECT c.id,c.name,c.open,m.role,
  ARRAY(SELECT json_build_object('name',p.name,'role',x.role) FROM membership x JOIN players p ON p.id=x.player WHERE x.crew=c.id ORDER BY x.role,p.name LIMIT 100) roster,
  ARRAY(SELECT json_build_object('kind',e.kind,'actor',a.name,'subject',s.name,'points',e.points,'time',e.time) FROM crew_events e
   LEFT JOIN players a ON a.id=e.actor LEFT JOIN players s ON s.id=e.subject WHERE e.crew=c.id ORDER BY e.time DESC,e.id LIMIT 20) log
  FROM membership m JOIN crews c ON c.id=m.crew WHERE m.player=$1`,[player])
 const invites=await q('SELECT c.id,c.name,p.name AS by FROM invites i JOIN crews c ON c.id=i.crew JOIN players p ON p.id=i.by WHERE i.player=$1 ORDER BY i.created_at DESC LIMIT 20',[player])
 return {crews,shows,crew:crew??null,invites}
}
