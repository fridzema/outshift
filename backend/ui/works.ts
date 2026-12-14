import {createApp,h,ref} from 'vue'

interface Asset {id:string; kind:string; model:string; slot?:string|null; bound?:boolean; hp:number; km:number; listed:boolean; vehicle:string|null}
interface Snapshot {
  id:string; name:string; assets:Asset[]; materials:number
  jobs:{id:string;status:string;ready_at:string}[]
  orders:{id:string;status:string;owner:string;contractor:string|null;item:string;quantity:number;price:number;deadline:string}[]
  crews:{id:string;name:string;founder:string;members:string[];size:number;open:boolean;score:number}[]
  crew:{id:string;name:string;open:boolean;role:'owner'|'officer'|'member';roster:{name:string;role:string}[];log:{kind:string;actor:string|null;subject:string|null;points:number}[]}|null
  invites:{id:string;name:string;by:string}[]
  resources:Record<'steel'|'rubber'|'electronics',{qty:number;bound:number}>
  skills:Partial<Record<'mechanics'|'manufacturing'|'trading'|'restoration'|'logistics',number>>
  recipes:Record<string,{steel?:number;rubber?:number;electronics?:number;alloy?:number;fee:number;skill:[string,number]|null}>
  dealer?:{model:string;stock:number;price:number}[]
  workshop:{id:string;name:string;bays:number;reputation:number;owner:boolean;ownerName:string;staff:string[];queue:{id:string;fee:number;customer:string;model:string;hp:number}[]}|null
  workshops:{id:string;name:string;bays:number;reputation:number;owner:string;booked:number}[]
  bookings:{id:string;fee:number;status:string;workshop:string;model:string;detail:{from?:number;to?:number}}[]
  shows:{id:string;name:string;model:string;km:number;hp:number}[]
}
const id=(s:string)=>s.slice(0,8).toUpperCase()
const link=(text:string,route:string)=>h('a',{class:'link',href:'#'+route},text)
const bar=(text:string)=>h('div',{class:'bar'},h('h2',text))
const caption=(text:string)=>h('small',text)
const action=(text:string,op:string,fields={},primary=false)=>h('button',{'data-action':JSON.stringify({op,...fields}),class:primary?'primary':''},text)
const photo=(model:string)=>['vela','atlas','kestrel'].includes(model)?h('img',{src:'/'+model+'.webp',alt:model}):null
export function mountWorkshop(target:Element,s:Snapshot) {
  const title=ref('')
  const cars=s.assets.filter(a=>a.kind==='vehicle'&&!a.listed)
  const member=s.crew
  const invitee=ref('')
  const want=ref('steel'),qty=ref(3),pay=ref(60)
  const shopName=ref(''),hireName=ref(''),bookCar=ref(''),bookFee=ref(40)
  const parts=['close6','tour6','rs','sport','slide','road','factory','stock6']
  const roleName={owner:'Owner',officer:'Officer',member:'Member'}
  const running=s.jobs.filter(j=>j.status!=='collected')
  const app=createApp({
    setup:()=>()=>[
      h('section',{class:'hero forge'},h('div',[
        h('div',{class:'eyebrow'},'Greyhaven   /   Fabrication & salvage'),
        h('h1','Motor Works'),
        h('p',s.materials+' alloy in stock   ·   '+running.length+' active batches   ·   '+s.orders.filter(o=>o.status==='open').length+' open orders'),
        h('div',{class:'actions'},[link('Source materials →','inventory'),link('Trade parts →','market')])
      ])),
      bar('Workshop floor'),
      h('section',{class:'grid'},[
        h('article',[caption('01   /   Mill'),h('h2','Rally 6 gearbox'),
          h('p','3 alloy + $5   ·   3 seconds. Keep the mill running while you work elsewhere.'),
          running.length?running.map(j=>h('div',{class:'row'},[caption('Ready at '+new Date(j.ready_at).toLocaleTimeString()),action('Collect','collect',{job:j.id},true)])):
          action('Start milling','manufacture',{},true)]),
        h('article',[caption('02   /   Recovery yard'),h('h2','Kestrel R320'),
          h('p','Take home a non-running project. Fit a Rally 6 in Inventory, then restore the car here.'),
          action('Buy project · $350','project')]),
        h('article',[caption('03   /   Procurement'),h('h2','Commission alloy'),
          h('p','Reserve $35 for another driver to supply two alloy. Cancel before acceptance for a refund.'),
          action('Reserve $35','commission'),
          h('details',[h('summary','Custom contract'),
            h('select',{'aria-label':'Deliverable',value:want.value,onChange:(e:Event)=>{want.value=(e.target as HTMLSelectElement).value;if(parts.includes(want.value))qty.value=1}},
              ['alloy','steel','rubber','electronics',...parts].map(k=>h('option',{value:k,selected:k===want.value},k))),
            h('input',{type:'number','aria-label':'Quantity',min:1,max:parts.includes(want.value)?1:20,value:qty.value,onInput:(e:Event)=>qty.value=(e.target as HTMLInputElement).valueAsNumber}),
            h('input',{type:'number','aria-label':'Payment in dollars',min:1,max:10000,value:pay.value,onInput:(e:Event)=>pay.value=(e.target as HTMLInputElement).valueAsNumber}),
            action('Reserve $'+pay.value,'commission',{item:want.value,quantity:qty.value,price:Math.round(pay.value*100)},true)])])
      ]),
      bar('Supply board'),
      h('section',{class:'grid'},s.orders.length?s.orders.map(o=>h('article',[
        caption(id(o.id)+'  /  '+o.status+'  /  due '+new Date(o.deadline).toLocaleDateString()),h('h2',o.quantity+' '+o.item+'   ·   $'+(o.price/100).toFixed(0)),
        h('p',o.owner===s.id?'Your commission':o.contractor===s.id?'Assigned to you':'Driver commission'),
        h('div',{class:'actions'},[
          o.status==='open'&&o.owner!==s.id?action('Accept','accept',{order:o.id},true):null,
          o.status==='accepted'&&o.contractor===s.id?action('Deliver','deliver',{order:o.id},true):null,
          ['accepted','open'].includes(o.status)&&(o.owner===s.id||o.contractor===s.id)?action(o.owner===s.id?'Cancel order':'Release','cancelOrder',{order:o.id}):null
        ])
      ])):[h('p','Post the first order to recruit a supplier.')]),
      bar('Your bays'),
      h('section',{class:'grid'},cars.map(c=>h('article',[photo(c.model),caption(c.model+' / '+id(c.id)),
        h('p',c.km+' km · '+c.hp+'% condition'),
        h('div',{class:'actions'},[
          c.model==='kestrel'&&c.hp===36?action('Restore · $120','restore',{vehicle:c.id},true):null,
          s.shows.some(v=>v.id===c.id)?action('Hide display','hide'):action('Show publicly','showcase',{vehicle:c.id}),link('Fit parts →','inventory')
        ])]))),
      bar('Fabrication bench'),h('p','Strip spare parts into materials, then build components. Worn parts return less.'),
      h('section',{class:'grid'},[
        h('article',[caption('Materials'),...(['steel','rubber','electronics'] as const).map(r=>{
          const d=s.dealer?.find(x=>x.model===r)
          return h('div',{class:'row'},[h('span',r[0].toUpperCase()+r.slice(1)+' · '+s.resources[r].qty+(s.resources[r].bound?' ('+s.resources[r].bound+' starter)':'')),
            d&&d.stock?action('Buy · $'+(d.price/100).toFixed(2),'buyResource',{model:r}):caption('Sold out')])}),
          h('p','Alloy · '+s.materials)]),
        ...Object.entries(s.recipes).map(([model,r])=>{
          const need=(['steel','rubber','electronics'] as const).filter(k=>r[k]).map(k=>r[k]+' '+k).concat(r.alloy?[r.alloy+' alloy']:[]).join(' + ')
          const locked=r.skill&&(s.skills[r.skill[0] as keyof Snapshot['skills']]??0)<r.skill[1]
          return h('article',[caption(locked?'Requires '+r.skill![0]+' '+r.skill![1]:'Recipe'),h('h2',({tour6:'Touring 6 gearbox',slide:'Slide tires',rs:'RS engine'} as Record<string,string>)[model]??model),h('p',need+' + $'+(r.fee/100).toFixed(2)),
            locked?null:action('Fabricate '+model,'fabricate',{model})])}),
        h('article',[caption('Skills'),...(['mechanics','manufacturing','trading','restoration','logistics'] as const).map(k=>h('div',{class:'row'},[h('span',k[0].toUpperCase()+k.slice(1)),h('strong',String(s.skills[k]??0))]))]),
        h('article',[caption('Spare parts'),...s.assets.filter(a=>a.kind==='component'&&!a.vehicle&&!a.listed).slice(0,8).map(a=>h('div',{class:'row'},[h('span',a.model+' · '+a.hp+'%'),action('Dismantle','dismantle',{asset:a.id})])),
          s.assets.some(a=>a.kind==='component'&&!a.vehicle&&!a.listed)?null:h('p','Remove a part in Garage to strip it here.')])
      ]),
      bar('Workshops'),h('p','Book a car into a player workshop, or run your own. A service lifts condition by up to 20 points, never past 92%.'),
      h('section',{class:'grid'},[
        s.workshop?h('article',[caption((s.workshop.owner?'Owner':'Mechanic at '+s.workshop.ownerName+"'s")+' / reputation '+s.workshop.reputation),h('h2',s.workshop.name),
          h('p',s.workshop.queue.length+' of '+s.workshop.bays+' bays booked · uses 1 steel + 1 rubber + $5 per job · staff earn 30%'),
          ...s.workshop.queue.map(o=>h('div',{class:'row'},[h('span',o.customer+' · '+o.model+' '+o.hp+'% · $'+(o.fee/100).toFixed(0)),
            h('div',{class:'actions'},[action('Perform service','perform',{order:o.id},true),s.workshop!.owner?action('Decline','cancelService',{order:o.id}):null])])),
          s.workshop.owner?h('div',{class:'actions'},[
            s.workshop.bays<4?action('Add bay · $'+(200*(s.workshop.bays-1)),'expand'):null,
            h('input',{placeholder:'Friend to hire','aria-label':'Hire mechanic',maxlength:24,value:hireName.value,onInput:(e:Event)=>hireName.value=(e.target as HTMLInputElement).value}),
            action('Hire','hire',{name:hireName.value.trim()})]):null,
          s.workshop.owner&&s.workshop.staff.length?h('div',s.workshop.staff.map(n=>h('div',{class:'row'},[h('span',n),action('Let go','fire',{name:n})]))):null])
        :h('article',[caption('Open a workshop / Mechanics 2 + $250'),h('h2','Your own garage'),
          h('input',{placeholder:'Workshop name','aria-label':'Workshop name',maxlength:23,value:shopName.value,onInput:(e:Event)=>shopName.value=(e.target as HTMLInputElement).value}),
          action('Open workshop','openBusiness',{name:shopName.value.trim()})]),
        ...s.workshops.filter(w=>w.id!==s.workshop?.id).map(w=>h('article',[caption(w.owner+' / reputation '+w.reputation+' / '+w.booked+' of '+w.bays+' bays'),h('h2',w.name),
          cars.filter(c=>c.hp<92).length&&w.booked<w.bays?h('div',{class:'actions'},[
            h('select',{'aria-label':'Car to service',onChange:(e:Event)=>bookCar.value=(e.target as HTMLSelectElement).value},cars.filter(c=>c.hp<92).map(c=>h('option',{value:c.id},c.model+' '+c.hp+'%'))),
            h('input',{type:'number','aria-label':'Service fee in dollars',min:10,max:10000,value:bookFee.value,onInput:(e:Event)=>bookFee.value=(e.target as HTMLInputElement).valueAsNumber}),
            action('Book · $'+bookFee.value,'requestService',{business:w.id,vehicle:bookCar.value||cars.filter(c=>c.hp<92)[0].id,fee:Math.round(bookFee.value*100)},true)]):h('p','No car below 92% or no free bay.')])),
        ...s.bookings.map(b=>h('article',[caption('Booking / '+b.status),h('h2',b.workshop),h('p',b.model+' · $'+(b.fee/100).toFixed(0)+(b.detail.to?' · '+b.detail.from+'% → '+b.detail.to+'%':'')),
          b.status==='open'?action('Cancel booking','cancelService',{order:b.id}):null]))
      ]),
      bar('Crews'),h('p','Pressed batches and fulfilled deliveries earn permanent points for the crew you belong to at the time.'),
      h('section',{class:'grid'},[
        ...s.invites.map(i=>h('article',[caption('Invitation from '+i.by),h('h2',i.name),h('div',{class:'actions'},[action('Accept invite','join',{crew:i.id},true),action('Decline','decline',{crew:i.id})])])),
        member?h('article',[caption(roleName[member.role]+' / '+(member.open?'Open crew':'Invite only')),h('h2',member.name),
          ...member.roster.map(r=>h('div',{class:'row'},[h('span',r.name+' · '+roleName[r.role as keyof typeof roleName]),
            r.name===s.name?null:h('div',{class:'actions'},[
              member.role==='owner'&&r.role==='member'?action('Promote','promote',{name:r.name}):null,
              member.role==='owner'&&r.role==='officer'?action('Demote','demote',{name:r.name}):null,
              member.role==='owner'?action('Make owner','transfer',{name:r.name}):null,
              (member.role==='owner'&&r.role!=='owner')||(member.role==='officer'&&r.role==='member')?action('Remove','kick',{name:r.name}):null])])),
          member.role!=='member'?h('div',{class:'actions'},[h('input',{placeholder:'Driver name','aria-label':'Invite driver',maxlength:24,value:invitee.value,onInput:(e:Event)=>invitee.value=(e.target as HTMLInputElement).value}),
            action('Invite','invite',{name:invitee.value.trim()})]):null,
          member.role==='owner'?action(member.open?'Make invite only':'Open to all','policy',{open:!member.open}):null,
          member.role==='owner'&&member.roster.length>1?caption('Transfer ownership before leaving'):action(member.roster.length>1?'Leave crew':'Disband crew','leave'),
          h('details',[h('summary','Crew log'),...member.log.map(e=>h('p',[e.actor,e.kind,e.subject].filter(Boolean).join(' · ')+(e.points?' · +'+e.points:'')))])])
        :h('article',[caption('Start a crew'),h('p','Choose a public name.'),
          h('input',{placeholder:'Crew name','aria-label':'Crew name',maxlength:23,value:title.value,onInput:(e:Event)=>title.value=(e.target as HTMLInputElement).value}),
          action('Found crew','found',{name:title.value.trim()})]),
        ...s.crews.filter(c=>c.id!==member?.id).map(c=>h('article',[caption('Score / '+c.score+' · '+c.size+' members'),h('h2',c.name),h('p',c.members.join(' · ')),
          !member&&c.open?action('Join crew','join',{crew:c.id}):!member?caption('Invite only'):null]))
      ]),
      bar('Public paddock'),
      h('section',{class:'grid'},s.shows.length?s.shows.map(v=>h('article',[photo(v.model),caption(v.model+' / '+id(v.id)),h('h2',v.name),h('p',v.km+' km · '+v.hp+'% condition')])):[h('p','Select a car from your bays to display it here.')])
    ]
  })
  app.mount(target)
  return ()=>app.unmount()
}
export {mountCommunity} from './community'
