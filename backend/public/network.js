import {mountWorkshop} from './works.js'
let unmount
const slot=()=> 'network.pending.'+state.id
function remember(data) {
  if(data) localStorage.setItem(slot(),JSON.stringify(data))
  else localStorage.removeItem(slot())
  pending=data
}
// One unresolved command per account across every tab. The account-scoped Web Lock is held from the
// pending-record check until the response or receipt is resolved, so another tab cannot overwrite it.
function exclusive(run){
  if(!navigator.locks) return run()
  return navigator.locks.request(slot(),{ifAvailable:true},lock=>lock?run():notify('Another tab is completing a transfer. Try again in a moment.',true))
}

const main = document.querySelector('main')
const nav = document.querySelector('nav')
const account = document.querySelector('#account')
const toast = document.querySelector('#toast')
const routes = {home:'Headquarters',works:'Workshop',garage:'Garage',market:'Marketplace',inventory:'Inventory',jobs:'Activities',finance:'Finances',community:'Community'}
const catalog = {
  vela:['Vela Compact',50000], kestrel:['Kestrel R320',80000], atlas:['Atlas Utility',70000],
  factory:['Factory long block',12000], rs:['R320 RS',22000], stock6:['Factory 6',8000],
  close6:['Rally 6',15000], tour6:['Tour 6',11000], road:['Road tires',4000],
  sport:['Sport tires',8000], slide:['Slide tires',7000], alloy:['Alloy',1000]
}
const models = ['vela','kestrel','atlas']
const cash = cents => (cents/100).toLocaleString('en-US',{style:'currency',currency:'USD'})
const esc = value => String(value).replace(/[&<>"']/g,c=>'&#'+c.charCodeAt(0)+';')
const label = model => catalog[model]?.[0] ?? esc(model)
const short = id => esc(id.slice(0,8).toUpperCase())
const image = model => models.includes(model) ? `<img alt="${label(model)}" src="/${model}.webp">` : ''
const empty = text => `<p>${text}</p>`
const title = (kicker,heading) => `<div class="bar"><div><div class="eyebrow">${kicker}</div><h1>${heading}</h1></div></div>`
const action = (name,op,args={},style='') =>
  `<button class="${style}" data-action="${esc(JSON.stringify({op,...args}))}">${name}</button>`
const history = a => `<details><summary>Provenance</summary>
  <small>${esc(a.asset ?? a.id)}</small>${(a.history??[]).map(h=>`<p>${esc(h)}</p>`).join('')}</details>`
const offer = id => `<details><summary>List for sale</summary>
  <form class="actions" data-offer="${esc(id)}">
  <input aria-label="Price in dollars" type="number" step=".01" min=".01" max="100000" required placeholder="Price ($)">
  <button class="primary">Publish</button></form>
  <p>Reserved until sold or canceled. A car includes its fitted parts.</p></details>`
let state, registering=false, timer, pending, search='', category='all', found=null, finding
const cars = () => state.assets.filter(a=>a.kind==='vehicle')
const parts = () => state.assets.filter(a=>a.kind==='component')
const net = () => state.balance+state.assetValue+state.materials*1000
const route = () => Object.hasOwn(routes,location.hash.slice(1)) ? location.hash.slice(1) : 'home'

function notify(text,error=false) {
  clearTimeout(timer)
  toast.textContent=text
  toast.className=error?'error':''
  toast.hidden=false
  timer=setTimeout(()=>toast.hidden=true,4500)
}

function auth() {
  nav.hidden=true
  account.innerHTML=''
  const name=registering?'Create account':'Sign in'
  main.innerHTML=`<section class="login"><form id="auth">
    <div class="eyebrow">Greyhaven &nbsp; / &nbsp; District 07</div>
    <h1>${name}</h1>
    <p>Build your garage. Trade with the port. Take on workshop contracts.</p>
    <label>Driver name<input name="name" autocomplete="username" required pattern="[A-Za-z0-9_]{3,24}" title="3–24 letters, numbers or underscores"></label>
    <label>Password<input type="password" name="password" autocomplete="${registering?'new':'current'}-password" required minlength="10" maxlength="128" placeholder="10 characters minimum"></label>
    <button class="primary">${name}</button>
    <button class="link" type="button" data-toggle>${registering?'Already registered? Sign in':'Create account'}</button>
    </form></section>`
}

function description(memo){
  const [type,id]=memo.split(' ')
  if(type==='Market') return 'Exchange / '+short(id)
  if(type==='craft'||type==='supply') return (type==='craft'?'Crafted':'Purchased')+' · '+label(id)
  return esc(memo)
}
function ledger(limit) {
  return state.ledger.slice(0,limit).map(t=>`<div class="row"><div><h3>${description(t.memo)}</h3>
    <small>${esc(new Date(t.time).toLocaleString())} &nbsp; / &nbsp; ${short(t.id)}</small></div>
    <span class="money ${t.amount>0?'positive':''}">${t.amount>0?'+':''}${cash(t.amount)}</span></div>`).join('') || empty('No transactions yet.')
}
function metrics() {
  return '<div class="metrics">'+[['Wallet',cash(state.balance)],['Est. net worth',cash(net())],['Garage',state.fleetSize],['Reputation',state.xp+' XP']].map(([name,value])=>`<article><small>${name}</small><strong>${value}</strong></article>`).join('')+'</div>'
}
function home() {
  return `<section class="hero"><div>
    <div class="eyebrow">Port 07 &nbsp; / &nbsp; Driver headquarters</div>
    <h1>${esc(state.name)}</h1>
    <p>${state.orders?.filter(o=>o.status==='open').length||0} open supply orders · ${state.jobs?.filter(j=>j.status==='ready').length||0} batches ready. Build gearboxes, take commissions and rescue a Kestrel.</p>
    <div class="actions"><a class="button primary" href="#works">Enter workshop →</a><a class="button" href="#garage">My garage</a></div>
    </div></section>${metrics()}
    <section class="grid">
    <article><h2>Notifications</h2>${state.notifications.map(n=>`<p>${esc(n)}</p>`).join('') || empty('Your sales notices will appear here.')}</article>
    <article><h2>Recent transfers</h2>${ledger(3)}<a class="link" href="#finance">Statement →</a></article>
    <article><h2>On the exchange</h2>
    <p>${state.listings.length} loaded listings · ${state.materials} alloy in your stores</p>
    <div class="actions"><a class="button" href="#market">Browse</a><a class="button" href="#inventory">Craft parts</a></div></article>
    </section>`
}

function garage() {
  return title('Fleet registry','Garage')+`<div class="grid">${cars().map(car=>{
    const installed=parts().filter(p=>p.vehicle===car.id)
    return `<article>${image(car.model)}<div class="row"><small>VIN / ${short(car.id)}</small><span class="tag">${car.listed?'Reserved':'Owned'}</span></div>
      <h2>${label(car.model)}</h2><p>${car.km} km · ${car.hp}% condition · est. ${cash(car.value)}</p>
      ${installed.map(p=>`<div class="row"><span>${label(p.model)} · ${p.hp}%</span>${car.listed?'':action('Remove','remove',{asset:p.id})}</div>`).join('')}
      <div class="actions"><a href="#inventory" class="link">Manage parts →</a></div>
      ${history(car)}${car.listed?'':offer(car.id)}</article>`
  }).join('') || empty('Visit Marketplace to buy a car.')}</div>`
}
function inventory() {
  const available=parts().filter(p=>!p.vehicle)
  return title('Motor Works','Inventory')+`
    <div class="grid"><article><small>Materials</small><h2>Alloy × ${state.materials}</h2>
    ${action('Buy alloy · $10','supply',{model:'alloy'},'primary')}${state.materials?offer('alloy'):''}</article>
    <article><small>Forge / Gearbox</small><h2>Rally 6</h2><p>3 alloy + $10 · Shorter gearing</p>
    ${action('Craft Rally 6','craft',{model:'close6'})}</article>
    <article><small>Forge / Rubber</small><h2>Sport tires</h2><p>2 alloy + $5 · Extra grip</p>
    ${action('Craft sport tires','craft',{model:'sport'})}</article></div>
    <div class="bar"><h2>Parts locker</h2><a href="#garage" class="link">Installed parts →</a></div>
    <div class="grid">${available.map(p=>{
      const fits=cars().filter(c=>!c.listed && (p.model!=='rs' || c.model==='kestrel'))
      return `<article><small>${short(p.id)} / ${p.listed?'Reserved':'Stored'}</small><h2>${label(p.model)}</h2>
        <p>${p.hp}% condition · est. ${cash(p.value)}</p>
        ${p.listed?'<a class="link" href="#market">Manage listing</a>':(fits.length?`<form class="actions" data-install="${p.id}"><select aria-label="Target vehicle">${fits.map(c=>`<option value="${c.id}">${label(c.model)} · ${short(c.id)}</option>`).join('')}</select><button>Install</button></form>`:empty('No compatible car available.'))+offer(p.id)}
        ${history(p)}</article>`
    }).join('') || empty('Craft or buy a part to start building.')}</div>`
}

function listings() {
  const list=found?found.listings:state.listings
  return list.map(l=>`<article>${image(l.model)}<small>${esc(l.kind)} / ${esc(l.seller)}</small>
    <h2>${label(l.model)}</h2><p>${l.kind==='material'?'Single unit':esc(l.hp)+'% condition · '+esc(l.km)+' km'}</p>
    <div class="row"><strong class="money">${cash(l.price)}</strong>
    ${l.seller===state.name?action('Cancel listing','cancel',{listing:l.id}):action('Purchase','buy',{listing:l.id},'primary')}</div>
    ${l.kind==='material'?'':history(l)}</article>`).join('') + (found?.next?'<button type="button" data-more-results>Load more results</button>':'')
    || empty(found?'No open listing matches this search.':'No listings yet.')
}
// Search runs on the server across every open listing; results are a live view, not a frozen snapshot.
async function find(more=false){
  if(!more&&!search.trim()&&category==='all'){found=null;document.querySelector('#listings').innerHTML=listings();return}
  const ticket=finding=Symbol()
  const query=new URLSearchParams({q:search.trim().slice(0,40),kind:category,...(more?{after:found.next}:{})})
  try{
    const res=await fetch('/api/v1/market?'+query,{headers:{'X-Outshift':'1','X-Actor':state.id}})
    const body=await res.json()
    if(ticket!==finding)return
    if(!res.ok)return notify(body.error||'Search failed',true)
    found=more?{listings:[...found.listings,...body.listings],next:body.next}:body
    document.querySelector('#listings').innerHTML=listings()
  }catch{notify('Search failed. Check your connection.',true)}
}
function market() {
  return title('Player exchange','Marketplace')+`
    <div class="bar"><input type="search" aria-label="Search listings" placeholder="Search parts, cars, sellers" value="${esc(search)}">
    <select aria-label="Listing type">${['all','vehicle','component','material'].map(k=>`<option value="${k}" ${k===category?'selected':''}>${k.toUpperCase()}</option>`).join('')}</select>
    <a class="link" href="#finance">Trade history →</a></div>
    <div class="grid" id="listings">${listings()}</div>
    <div class="bar"><h2>Greyhaven dealer</h2><a href="#inventory" class="link">List your own parts →</a></div>
    <div class="grid">${Object.entries(catalog).map(([model,[name,price]])=>{
      const d=state.dealer?.find(x=>x.model===model)
      const left=d?`<small>${d.stock} of ${d.cap} in stock · ${d.perHour}/h restock${d.price>d.base?' · scarcity +'+Math.round((d.price/d.base-1)*100)+'%':''}</small>`:''
      return `<article>${image(model)}
    <div class="row"><h3>${name}</h3>${d&&!d.stock?'<span>Sold out</span>':action('Buy · '+cash(d?d.price:price),'supply',{model})}</div>${left}</article>`}).join('')}</div>`
}
function jobs() {
  const stock=parts().filter(p=>!p.vehicle&&!p.listed&&p.model==='sport').length
  return title('Verified activities','Port dispatch')+`<div class="grid"><article><img src="/interior.webp" alt="Workshop bay">
    <small>Three-set supply order</small><h2>Sport tire delivery</h2>
    <p>Hand over one unlisted set of sport tires from your locker. Earn $50 + 10 XP.</p>
    <p>${stock} available · ${Math.floor(state.xp/10)} of 3 completed</p>
    <div class="actions">${stock&&state.xp<30?action('Deliver tires','contract',{},'primary'):''}<a class="button" href="#inventory">Open forge</a></div></article>
    <article><h2>Contract earnings</h2>${ledgerForJobs()}</article></div>`
}
function ledgerForJobs() {
  return state.ledger.filter(t=>/contract/i.test(t.memo)).map(t=>`<p>${description(t.memo)} · ${cash(t.amount)}</p>`).join('') || empty('No recent deliveries.')
}
function finance() {
  return title('Account statement','Finances')+metrics()+'<section><article><h2>Latest 100 transfers</h2>'+ledger()+'</article></section>'
}
function community() {
  return title('Public collections','Drivers')+`<div class="grid">${state.players.map(p=>`<article>${image(p.cars[0])}
    <small>Reputation / ${p.xp} XP</small><h2>${esc(p.name)}</h2>
    <p>${p.cars.map(label).join(' · ') || 'No vehicles on display'}</p></article>`).join('')}</div>`
}

function draw() {
  unmount?.()
  unmount=null
  if(!state) return auth()
  const key=route()
  nav.hidden=false
  nav.innerHTML=Object.entries(routes).map(([k,name])=>`<a href="#${k}" ${key===k?'aria-current="page"':''}>${name}</a>`).join('')
  account.innerHTML=`<strong>${esc(state.name)} · ${cash(state.balance)}</strong>
    <button data-refresh>Refresh</button><button data-logout>Log out</button>`
  main.innerHTML=pending?'<h2>Transfer status unknown</h2><p>Retry the same request safely, or refresh to review your account.</p><button data-retry>Retry</button>':
    ({home,garage,inventory,market,jobs,finance,community,works:()=>'<div id="works"></div>'})[key]()
  if(!pending)for(const kind of ['assets','listings']){
    if(!state.next?.[kind])continue
    const button=document.createElement('button')
    button.textContent=kind==='assets'?'Load more cars and parts':'Load more listings'
    button.onclick=()=>request('state?more='+kind+'&after='+state.next[kind])
    main.append(button)
  }
  if(!pending && key==='works') unmount=mountWorkshop(document.querySelector('#works'),state)
}
let busy=false
async function request(path,data) {
  if(busy) return
  busy=true
  document.body.classList.add('busy')
  const initial=path==='state' && !state
  const controller=new AbortController()
  const timeout=setTimeout(()=>controller.abort(),10000)
  let reconcile=false
  try {
    if(path==='action'){
      const unresolved=JSON.parse(localStorage.getItem(slot())||'null')
      if(unresolved && unresolved.key!==data.key){
        pending=unresolved
        draw()
        return
      }
      try { remember(data) } catch {
        pending=null
        notify('Browser storage is unavailable, so the transfer was not sent.',true)
        return
      }
    }
    const res=await fetch('/api/v1/'+path,{
      method:data?'POST':'GET',signal:controller.signal,
      headers:{'X-Window':'1',...(state?{'X-Actor':state.id}:{}),'X-Outshift':'1','Content-Type':'application/json'},
      body:JSON.stringify(data)
    })
    const body=await res.json()
    if(!res.ok){
      if(res.status===401 && path!=='login') {
        pending=state=null
        auth()
        if(initial) return
      }
      if(path==='action' && state){
        if([400,409,429].includes(res.status)) remember(null)
        draw()
      }
      notify(body.error||'Please retry later',true)
      return
    }
    if(body.more){
      if(body.id!==state.id || body.revision!==state.revision || state.next[body.more]!==body.after){
        notify('Garage changed. Refresh to continue.',true)
        return
      }
      state[body.more].push(...body[body.more])
      state.next[body.more]=body.next[body.more]
      draw()
      return
    }
    if(path==='action') remember(null)
    pending=null
    if(path==='logout'){
      state=null
      registering=false
      category='all'
      search=''
      found=null
      location.hash='home'
    } else {
      state=body
      if(found)queueMicrotask(()=>find())
      pending=JSON.parse(localStorage.getItem(slot())||'null')
      if(pending){
        const result=await fetch('/api/v1/receipt?key='+encodeURIComponent(pending.key),{signal:controller.signal})
        if(result.ok && (await result.json()).status==='committed') {
          remember(null)
          reconcile=true
          return
        }
      }
    }
    toast.hidden=true
    draw()
  } catch {
    if(path==='action') {
      pending=data
      draw()
    } else if(state) draw()
    else if(!state && path==='state') main.innerHTML='<button data-refresh>Reconnect</button>'
    notify('Connection interrupted. Check your account and retry.',true)
  } finally {
    clearTimeout(timeout)
    document.body.classList.remove('busy')
    busy=false
    if(reconcile)request('state')
  }
}
function mutate(args){
  if(!pending && !busy) exclusive(()=>request('action',{...args,key:crypto.randomUUID()}))
}
document.addEventListener('click',e=>{
  const button=e.target.closest('button')
  if(!button || busy) return
  const d=button.dataset
  if('toggle' in d){registering=!registering;auth()}
  if('retry' in d && pending) exclusive(()=>request('action',pending))
  if('refresh' in d) request('state')
  if('logout' in d) request('logout',{})
  if(d.action) {
    const cmd=JSON.parse(d.action)
    if(['restore','project','commission','deliver'].includes(cmd.op)&&!confirm(button.textContent+'?'))return
    mutate(cmd)
  }
})
document.addEventListener('submit',e=>{
  e.preventDefault()
  const f=e.target
  if(f.id==='auth') request(registering?'register':'login',Object.fromEntries(new FormData(f)))
  if(f.dataset.offer) mutate({op:'list',asset:f.dataset.offer,price:Math.round(f.querySelector('input').valueAsNumber*100)})
  if(f.dataset.install) mutate({op:'install',asset:f.dataset.install,vehicle:f.querySelector('select').value})
})
document.addEventListener('input',e=>{
  if(e.target.type==='search') search=e.target.value
  else if(e.target.matches('[aria-label="Listing type"]')) category=e.target.value
  else return
  clearTimeout(find.timer)
  find.timer=setTimeout(find,250)
})
document.addEventListener('click',e=>{if(e.target.matches('[data-more-results]'))find(true)})
window.addEventListener('hashchange',()=>{
  draw()
  window.scrollTo(0,0)
  nav.querySelector('[aria-current]')?.scrollIntoView({block:'nearest',inline:'nearest'})
})
request('state')
