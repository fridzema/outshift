import {chromium} from 'playwright-core'
import {mkdir} from 'node:fs/promises'
import assert from 'node:assert/strict'
const output='../artifacts/mission5'
await mkdir(output,{recursive:true})
const driver='West'+crypto.randomUUID().slice(0,8)
const browser=await chromium.launch({executablePath:process.env.CHROMIUM || (process.platform==='darwin'?'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome':'/usr/bin/chromium')})
try{
 const page=await browser.newPage()
 page.setDefaultTimeout(5000)
 page.on('pageerror',e=>console.log(e.message))
 page.on('dialog', d=>d.accept())
 await page.goto('http://127.0.0.1:'+(process.env.PORT || 4177))
 await page.locator('[data-toggle]').click()
 await page.getByLabel('Driver name').fill(driver)
 await page.getByLabel('Password').fill(crypto.randomUUID())
 await page.locator('#auth button.primary').click()
 await page.locator('[href="#works"]').first().click()
 const button=name=>page.getByRole('button',{name,exact:true})
 await page.route('**/api/v1/action',async route=>{
   const committed=await route.fetch()
   assert(committed.ok())
   await route.abort()
 },{times:1})
 await button('Buy project · $350').click()
 await button('Retry').waitFor()
 await page.reload()
 await button('Restore · $120').waitFor()
 assert.equal(await button('Restore · $120').count(),1)
await page.getByText('Fabrication bench',{exact:true}).waitFor()
 await button('Buy · $8.00').first().click()
 await page.getByText('Rubber · 1',{exact:true}).waitFor()
 await page.getByPlaceholder('Crew name').fill('North '+driver)
 await button('Found crew').click()
 await page.getByText('Owner / Open crew',{exact:true}).waitFor()
 await button('Disband crew').waitFor()
 await button('Reserve $35').click()
 await button('Cancel order').waitFor()
 await button('Show publicly').first().click()
 await button('Hide display').waitFor()
 for(const width of [1366,390,768]){
   await page.setViewportSize({width,height:900})
   assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth))
   await page.screenshot({path:output+'/workshop-'+width+'.jpg',fullPage:true})
 }
 console.log('PASS project receipt recovery after lost response and reload, showcase, crew, escrow, desktop, mobile, tablet')
}finally{await browser.close()}
