import {check,uuid} from './economy.mjs'
export const avatars=['gauge','piston','wrench','tire','flag','bolt']
export async function blocked(q,x,y){
 return (await q('SELECT 1 FROM blocks WHERE (blocker=$1 AND blocked=$2) OR (blocker=$2 AND blocked=$1)',[x,y])).length>0
}
async function other(q,id,name){
 check(typeof name==='string'&&/^[a-zA-Z0-9_]{3,24}$/.test(name),'Unknown driver',400)
 const [t]=await q('SELECT id FROM players WHERE lower(name)=lower($1)',[name])
 check(t&&t.id!==id,'Unknown driver')
 return t.id
}
const pair=(x,y)=>x<y?[x,y]:[y,x]
export async function social(q,p,b){
 const id=p.id,op=b.op
 if(op==='profile'){
  check(typeof b.bio==='string'&&b.bio.length<=160&&!/[\u0000-\u001f<>]/.test(b.bio)&&avatars.includes(b.avatar)&&typeof b.discoverable==='boolean','Check profile fields',400)
  await q('UPDATE players SET bio=$2,avatar=$3,discoverable=$4 WHERE id=$1',[id,b.bio.trim(),b.avatar,b.discoverable])
  return
 }
 const t=await other(q,id,b.name),[x,y]=pair(id,t)
 if(op==='block'){
  await q('INSERT INTO blocks VALUES($1,$2) ON CONFLICT DO NOTHING',[id,t])
  await q('DELETE FROM friendships WHERE a=$1 AND b=$2',[x,y])
  await q('DELETE FROM invites i USING membership m WHERE m.crew=i.crew AND ((i.player=$1 AND i.by=$2) OR (i.player=$2 AND i.by=$1) OR (i.player=$1 AND m.player=$2) OR (i.player=$2 AND m.player=$1))',[id,t])
 }else if(op==='unblock'){
  await q('DELETE FROM blocks WHERE blocker=$1 AND blocked=$2',[id,t])
 }else if(op==='report'){
  check(['name','spam','harassment','cheating','other'].includes(b.reason),'Choose a reason',400)
  check((await q("SELECT count(*)::int n FROM reports WHERE reporter=$1 AND created_at>now()-interval '1 day'",[id]))[0].n<10,'Report limit reached')
  await q('INSERT INTO reports(reporter,subject,reason) VALUES($1,$2,$3) ON CONFLICT DO NOTHING',[id,t,b.reason])
 }else{
  check(!(await blocked(q,id,t)),'Unavailable')
  const [f]=await q('SELECT * FROM friendships WHERE a=$1 AND b=$2 FOR UPDATE',[x,y])
  if(op==='befriend'){
   if(f&&!f.accepted&&f.requester===t)await q('UPDATE friendships SET accepted=true,since=now() WHERE a=$1 AND b=$2',[x,y])
   else{
    check(!f,'Request already exists')
    check((await q('SELECT count(*)::int n FROM friendships WHERE requester=$1 AND NOT accepted',[id]))[0].n<20,'Too many pending requests')
    await q('INSERT INTO friendships(a,b,requester) VALUES($1,$2,$3)',[x,y,id])
   }
  }else if(op==='respond'){
   check(f&&!f.accepted&&f.requester===t&&typeof b.accept==='boolean','No request')
   if(b.accept)await q('UPDATE friendships SET accepted=true,since=now() WHERE a=$1 AND b=$2',[x,y])
   else await q('DELETE FROM friendships WHERE a=$1 AND b=$2',[x,y])
  }else{
   check(op==='unfriend'&&f,'Not friends')
   await q('DELETE FROM friendships WHERE a=$1 AND b=$2',[x,y])
  }
 }
}
export async function socialState(q,id){
 const friends=await q(`SELECT u.name,u.avatar,f.accepted,f.requester=$1 AS outgoing FROM friendships f JOIN players u ON u.id=CASE WHEN f.a=$1 THEN f.b ELSE f.a END
  WHERE $1 IN (f.a,f.b) ORDER BY f.accepted DESC,lower(u.name) LIMIT 100`,[id])
 const blocks=await q('SELECT u.name FROM blocks k JOIN players u ON u.id=k.blocked WHERE k.blocker=$1 ORDER BY lower(u.name) LIMIT 100',[id])
 const [me]=await q('SELECT bio,avatar,discoverable FROM players WHERE id=$1',[id])
 return {profile:me,friends,blocks:blocks.map(r=>r.name)}
}
// Public profile. Blocking in either direction hides it entirely; non-discoverable profiles are visible to friends only.
export async function profile(q,viewer,name){
 check(typeof name==='string'&&/^[a-zA-Z0-9_]{3,24}$/.test(name),'Unknown driver',400)
 const [u]=await q(`SELECT u.id,u.name,u.bio,u.avatar,u.xp,u.discoverable FROM players u WHERE lower(u.name)=lower($1)
  AND NOT EXISTS(SELECT FROM blocks WHERE (blocker=u.id AND blocked=$2) OR (blocker=$2 AND blocked=u.id))`,[name,viewer])
 const friend=u&&(u.id===viewer||(await q('SELECT 1 FROM friendships WHERE accepted AND a=least($1::uuid,$2::uuid) AND b=greatest($1::uuid,$2::uuid)',[u.id,viewer])).length>0)
 check(u&&(u.discoverable||friend),'Profile not available',404)
 const skills=Object.fromEntries((await q('SELECT skill,points FROM skills WHERE player=$1',[u.id])).map(s=>[s.skill,s.points]))
 const contributed=(await q('SELECT coalesce(sum(points),0)::int n FROM crew_events WHERE actor=$1',[u.id]))[0].n
 // Achievements come only from authoritative records.
 const achievements=[['First marketplace sale',skills.trading],['First player contract',skills.logistics],['First restored vehicle',skills.restoration],
  ['First production run',skills.manufacturing],['First crew contribution',contributed]].filter(([,n])=>n>0).map(([t])=>t)
 const [crew]=await q("SELECT c.name,m.role FROM membership m JOIN crews c ON c.id=m.crew WHERE m.player=$1",[u.id])
 const shows=await q('SELECT a.id,a.model,a.hp,a.km FROM showcases s JOIN assets a ON a.id=s.vehicle AND a.owner=s.player WHERE s.player=$1',[u.id])
 return {version:1,name:u.name,bio:u.bio,avatar:u.avatar,xp:u.xp,skills,achievements,crew:crew??null,showcase:shows,friend:!!friend&&u.id!==viewer}
}
export async function discover(q,viewer,{q:text='',after}){
 check(typeof text==='string'&&text.length<=24&&(after===undefined||(typeof after==='string'&&after.length<=24)),'Bad search',400)
 const rows=await q(`SELECT u.name,u.avatar,u.xp FROM players u WHERE u.discoverable AND u.id<>$1
  AND NOT EXISTS(SELECT FROM blocks WHERE (blocker=u.id AND blocked=$1) OR (blocker=$1 AND blocked=u.id))
  AND ($2='' OR lower(u.name) LIKE lower($2)||'%') AND ($3::text IS NULL OR lower(u.name)>lower($3)) ORDER BY lower(u.name) LIMIT 25`,
  [viewer,text.replace(/[\\%_]/g,'\\$&'),after??null])
 return {version:1,live:true,players:rows.slice(0,24),next:rows.length>24?rows[23].name:null}
}
