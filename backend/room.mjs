// Social room process. It owns presence and motion only: it redeems single-use tickets, enforces capacity,
// blocks, bounds and rates, and never writes wallets, assets or progression. Built-in http upgrade + RFC 6455.
import http from 'node:http'
import fs from 'node:fs'
import {createHash} from 'node:crypto'
import pg from 'pg'
const db=new pg.Pool(process.env.DATABASE_URL?{connectionString:process.env.DATABASE_URL}:{host:'127.0.0.1',port:55437,user:'postgres',database:'postgres',password:fs.readFileSync('.data/key','utf8')})
const port=Number(process.env.ROOM_PORT||4178),CAPACITY=4,BOUND=12,SPEED=7,RATE=30,IDLE=15000
const EMOTES=['wave','horn','nod','thumbs']
const rooms=new Map()
const digest=s=>createHash('sha256').update(s).digest('hex')
function frame(text){
 const data=Buffer.from(text),n=data.length
 const head=n<126?Buffer.from([0x81,n]):Buffer.from([0x81,126,n>>8,n&255])
 return Buffer.concat([head,data])
}
function send(c,msg){if(!c.closed)c.socket.write(frame(JSON.stringify(msg)))}
function close(c,code=1000,reason=''){
 if(c.closed)return
 c.closed=true
 const r=Buffer.from(reason.slice(0,60))
 c.socket.end(Buffer.concat([Buffer.from([0x88,r.length+2,code>>8,code&255]),r]))
 leave(c)
}
function view(room){return [...room.values()].map(c=>({name:c.name,x:c.x,z:c.z,car:c.car}))}
function broadcast(room){
 for(const c of room.values()){
  // Blocked pairs never share a room, so everyone sees the same roster.
  send(c,{t:'state',you:c.name,players:view(room)})
 }
}
function leave(c){
 const room=rooms.get(c.room)
 if(room&&room.get(c.player)===c){room.delete(c.player);broadcast(room)}
}
async function admit(c,ticket){
 if(typeof ticket!=='string'||!/^[0-9a-f]{64}$/.test(ticket))return close(c,4001,'Bad ticket')
 const {rows:[t]}=await db.query(`UPDATE room_tickets SET used_at=now() WHERE digest=$1 AND used_at IS NULL AND expires>now()
  RETURNING player,room,vehicle,(SELECT name FROM players WHERE id=room_tickets.player) AS name`,[digest(ticket)])
 if(!t)return close(c,4001,'Ticket expired or used')
 const room=rooms.get(t.room)??new Map();rooms.set(t.room,room)
 const others=[...room.keys()].filter(p=>p!==t.player)
 if(others.length>=CAPACITY)return close(c,4003,'Room full')
 if(others.length&&(await db.query('SELECT 1 FROM blocks WHERE (blocker=$1 AND blocked=ANY($2)) OR (blocked=$1 AND blocker=ANY($2))',[t.player,others])).rowCount)return close(c,4003,'Unavailable')
 // Revalidate the showcase car against current ownership at admission.
 let car=null
 if(t.vehicle){
  const {rows}=await db.query(`SELECT a.id,a.model,a.hp,a.km,ARRAY(SELECT model FROM assets p WHERE p.vehicle=a.id AND NOT p.consumed ORDER BY slot) parts
   FROM assets a WHERE a.id=$1 AND a.owner=$2 AND NOT a.consumed`,[t.vehicle,t.player])
  car=rows[0]??null
 }
 const prior=room.get(t.player)
 if(prior)close(prior,4000,'Reconnected elsewhere')
 Object.assign(c,{player:t.player,name:t.name,room:t.room,car,x:0,z:0,moved:Date.now(),seen:Date.now()})
 room.set(t.player,c)
 broadcast(room)
}
function message(c,text){
 let m
 try{m=JSON.parse(text)}catch{return close(c,4002,'Bad message')}
 const now=Date.now()
 c.window=(c.window??[]).filter(t=>now-t<1000);c.window.push(now)
 if(c.window.length>RATE)return close(c,4008,'Slow down')
 c.seen=now
 if(!c.player){if(m.t==='hello')return admit(c,m.ticket).catch(()=>close(c,1011,'Admission failed'));return close(c,4001,'Hello first')}
 if(m.t==='move'){
  const x=Number(m.x),z=Number(m.z)
  if(!Number.isFinite(x)||!Number.isFinite(z)||Math.abs(x)>BOUND||Math.abs(z)>BOUND)return send(c,{t:'reject',reason:'Out of bounds'})
  const dt=Math.max(0.05,(now-c.moved)/1000)
  if(Math.hypot(x-c.x,z-c.z)>SPEED*dt+0.5)return send(c,{t:'reject',reason:'Too fast',x:c.x,z:c.z})
  Object.assign(c,{x,z,moved:now})
  broadcast(rooms.get(c.room))
 }else if(m.t==='emote'&&EMOTES.includes(m.k)){
  for(const o of rooms.get(c.room).values())send(o,{t:'emote',name:c.name,k:m.k})
 }else if(m.t!=='ping')send(c,{t:'reject',reason:'Unknown message'})
}
function reader(c){
 let buf=Buffer.alloc(0)
 return chunk=>{
  buf=Buffer.concat([buf,chunk])
  while(buf.length>=2){
   const op=buf[0]&15,masked=buf[1]&128
   let n=buf[1]&127,off=2
   if(!masked)return close(c,1002,'Mask required')
   if(n===126){if(buf.length<4)return;n=buf.readUInt16BE(2);off=4}else if(n===127)return close(c,1009,'Too large')
   if(n>2048)return close(c,1009,'Too large')
   if(buf.length<off+4+n)return
   const mask=buf.subarray(off,off+4),data=Buffer.from(buf.subarray(off+4,off+4+n))
   for(let i=0;i<n;i++)data[i]^=mask[i&3]
   buf=buf.subarray(off+4+n)
   if(op===8)return close(c)
   if(op===9){c.socket.write(Buffer.concat([Buffer.from([0x8a,n]),data]));continue}
   if(op===1)message(c,data.toString())
  }
 }
}
const server=http.createServer((req,res)=>{res.writeHead(426).end()})
server.on('upgrade',(req,socket)=>{
 const key=req.headers['sec-websocket-key']
 if(req.url!=='/room'||!key||req.headers.upgrade?.toLowerCase()!=='websocket'){socket.end('HTTP/1.1 400 Bad Request\r\n\r\n');return}
 const accept=createHash('sha1').update(key+'258EAFA5-E914-47DA-95CA-C5AB0DC85B11').digest('base64')
 socket.write(`HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: ${accept}\r\n\r\n`)
 socket.setNoDelay(true)
 const c={socket,closed:false,opened:Date.now()}
 socket.on('data',reader(c))
 setTimeout(()=>{if(!c.player)close(c,4001,'Hello first')},5000).unref()
 socket.on('close',()=>{c.closed=true;leave(c)})
 socket.on('error',()=>{c.closed=true;leave(c)})
})
// Stale presence: drop clients that send nothing for 15 s, or never say hello within 5 s.
setInterval(()=>{const now=Date.now();for(const room of rooms.values())for(const c of room.values())if(now-c.seen>IDLE)close(c,4004,'Idle')},1000).unref()
server.listen(port,'127.0.0.1',()=>console.log('Room ready',port))
