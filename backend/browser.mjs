import {chromium} from 'playwright-core'
import {randomUUID} from 'node:crypto'
import {mkdir,writeFile} from 'node:fs/promises'
import assert from 'node:assert/strict'

const a={name:'Seller_'+randomUUID().slice(0,8),password:randomUUID()}
const b={name:process.env.NETWORK_NAME,password:process.env.NETWORK_PASSWORD}
assert(b.name && b.password,'Supply fresh NETWORK_NAME and NETWORK_PASSWORD in an isolated test environment')
const output="../artifacts/mission5"
await mkdir(output,{recursive:true})
const browser=await chromium.launch({executablePath:process.env.CHROMIUM || (process.platform==='darwin'?'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome':'/usr/bin/chromium')})
try{
  const context=await browser.newContext({viewport:{width:1366,height:900}})
  const page=await context.newPage()
  page.setDefaultTimeout(7500)
  const errors=[]
  page.on('pageerror',err=>errors.push(err.message))
  const button=name=>page.getByRole('button',{name,exact:true})
  const visit=async key=>{
    await page.locator('nav a[href="#'+key+'"]').click()
    await page.locator('nav a[aria-current][href="#'+key+'"]').waitFor()
  }
  async function send(locator,endpoint='action'){
    const [response]=await Promise.all([
      page.waitForResponse(r=>r.url().endsWith('/api/v1/'+endpoint)),locator.click()
    ])
    const data=await response.json()
    assert(response.ok(),data.error||endpoint)
    await page.waitForSelector('body:not(.busy)')
    return data
  }
  async function sign(player,create=true){
    if(create) await page.locator('[data-toggle]').click()
    await page.getByLabel('Driver name').fill(player.name)
    await page.getByLabel('Password').fill(player.password)
    const result=await send(page.locator('#auth button.primary'),create?'register':'login')
    assert.equal(result.name,player.name)
    if(create) assert.equal(result.balance,100000)
    return result
  }
  async function capture(name) {
    await page.evaluate(()=>Promise.all(Array.from(document.images,img=>img.decode())))
    assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth),'Horizontal overflow')
    await page.screenshot({path:output+'/'+name+'.jpg',quality:90,fullPage:true})
  }
  await page.goto('http://127.0.0.1:4177')
  if(process.env.NETWORK_VERIFY){
    const final=await sign(b,false)
    // Native: alloy purchase, recovered steel (1500), three rubber (2400) and slide fabrication fee (400).
    assert.equal(final.balance,89600-1500-2400-400)
    assert.equal(final.materials,1)
    assert.deepEqual([final.resources.steel.qty,final.resources.rubber.qty],[1,0])
    assert.equal(final.assets.filter(a=>a.model==='slide').length,1)
    console.log('PASS browser observed native purchase, recovered steel and native fabrication')
    await browser.close()
    process.exit(0)
  }
  await sign(a)
  await visit('inventory')
  for(let i=1;i<=3;i++) assert.equal((await send(button('Buy alloy · $10'))).materials,i)
  const crafted=await send(button('Craft Rally 6'))
  const part=crafted.assets.find(asset=>asset.model==='close6')
  const article=page.locator('article').filter({hasText:'Rally 6'}).filter({hasText:'List for sale'})
  await article.getByText('List for sale').click()
  await article.getByLabel('Price in dollars').fill('99')
  await send(article.getByRole('button',{name:'Publish'}))
  await send(button('Log out'),'logout')
  await sign(b)
  await visit('market')
  const searched=page.waitForResponse(r=>r.url().includes('/api/v1/market?')&&r.ok())
  await page.getByLabel('Search listings').fill(a.name)
  assert.ok((await (await searched).json()).listings.some(l=>l.seller===a.name))
  const listing=page.locator('#listings article').filter({hasText:a.name})
  await listing.waitFor()
  await capture('market')
  const bought=await send(listing.getByRole('button',{name:'Purchase'}))
  assert.equal(bought.balance,90100)
  await visit('inventory')
  const fitted=await send(button('Install'))
  assert.equal(fitted.assets.find(x=>x.id===part.id).vehicle,fitted.assets.find(x=>x.model==='vela').id)
  await visit('garage')
  await page.setViewportSize({width:390,height:844})
  await capture('garage-phone')
  await send(button('Log out'),'logout')
  await page.setViewportSize({width:1366,height:900})
  const result=await sign(a,false)
  assert.equal(result.balance,105900)
  assert(!result.assets.some(x=>x.id===part.id))
  assert(result.notifications.length && result.ledger.some(t=>Number(t.amount)===9900))
  await page.getByText(result.notifications[0],{exact:true}).waitFor()
  await capture('network')
  for(const key of ['finance','jobs','community']) await visit(key)
  if(process.env.NETWORK_FIXTURE){
    await visit('inventory')
    await send(button('Buy alloy · $10'))
    await page.getByText('List for sale',{exact:true}).click()
    await page.getByLabel('Price in dollars').fill('5')
    const offered=await send(button('Publish'))
    const sale=offered.listings.find(l=>l.seller===a.name && l.kind==='material')
    await writeFile(process.env.NETWORK_FIXTURE,JSON.stringify({part:part.id,vin:fitted.assets.find(x=>x.id===part.id).vehicle,listing:sale.id}))
  }
  await visit('works')
  page.on('dialog',dialog=>dialog.accept())
  const posted=await send(button('Reserve $35'))
  assert.equal(posted.orders[0].status,'open')
  const refund=await send(button('Cancel order'))
  assert.equal(refund.balance,posted.balance+3500)
  await capture('commission')
  // Two tabs of the same account: while tab one holds an unresolved command, tab two must not send or overwrite it.
  const second=await context.newPage()
  second.on('pageerror',err=>errors.push(err.message))
  await second.goto(page.url());await second.locator('nav a[href="#works"]').waitFor()
  let release
  const held=new Promise(r=>release=r)
  await page.route('**/api/v1/action',async route=>{await held;await route.continue()})
  await visit('inventory')
  const first=page.waitForResponse(r=>r.url().endsWith('/api/v1/action'))
  await button('Buy alloy · $10').click()
  await page.waitForFunction(()=>Object.keys(localStorage).some(k=>k.startsWith('network.pending.')))
  const record=await page.evaluate(()=>JSON.stringify(Object.entries(localStorage).filter(([k])=>k.startsWith('network.pending.'))))
  await second.locator('nav a[href="#inventory"]').click()
  const sent=[]
  second.on('request',r=>{if(r.url().endsWith('/api/v1/action'))sent.push(r)})
  await second.getByRole('button',{name:'Buy alloy · $10',exact:true}).click()
  await second.getByText('Another tab is completing a transfer. Try again in a moment.').waitFor()
  assert.equal(sent.length,0)
  assert.equal(await second.evaluate(()=>JSON.stringify(Object.entries(localStorage).filter(([k])=>k.startsWith('network.pending.')))),record)
  release();await first;await page.unroute('**/api/v1/action')
  await page.waitForFunction(()=>!Object.keys(localStorage).some(k=>k.startsWith('network.pending.')))
  await second.close()
  assert.deepEqual(errors,[])
  console.log('PASS browser craft, listing, purchase, installation, seller notification, settlement and cross-tab single command')
}finally{
  await browser.close()
}
