import PG from 'embedded-postgres'
import fs from 'node:fs'
import {randomBytes} from 'node:crypto'
fs.mkdirSync('.data',{recursive:true,mode:0o700})
if(!fs.existsSync('.data/key')) fs.writeFileSync('.data/key',randomBytes(32).toString('hex'),{mode:0o600})
const db=new PG({databaseDir:process.cwd()+'/.data/cluster',user:'postgres',password:fs.readFileSync('.data/key','utf8'),port:55437,persistent:true,initdbFlags:['--auth-host=scram-sha-256','--encoding=UTF8']})
if(!fs.existsSync('.data/cluster/PG_VERSION')) await db.initialise()
await db.start()
for(const event of ['SIGINT','SIGTERM'])process.on(event,async()=>{await db.stop();process.exit()})
