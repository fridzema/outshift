import {createApp,h,ref} from 'vue'

// Drivers route. Reads go to the server's bounded profile and discovery endpoints; writes use the shared
// data-action buttons, so they take the same durable command path as every other action.
interface Social {
  id:string; name:string
  profile:{bio:string;avatar:string;discoverable:boolean}
  friends:{name:string;avatar:string;accepted:boolean;outgoing:boolean}[]
  blocks:string[]
}
interface Profile {name:string;bio:string;avatar:string;xp:number;skills:Record<string,number>;achievements:string[];crew:{name:string;role:string}|null;showcase:{id:string;model:string;hp:number;km:number}[];friend:boolean}
const avatars=['gauge','piston','wrench','tire','flag','bolt']
const glyph:Record<string,string>={gauge:'◔',piston:'▥',wrench:'⚒',tire:'◎',flag:'⚑',bolt:'ϟ'}
const action=(text:string,op:string,fields={},primary=false)=>h('button',{'data-action':JSON.stringify({op,...fields}),class:primary?'primary':''},text)
async function get(path:string,actor:string){
  const res=await fetch('/api/v1/'+path,{headers:{'X-Outshift':'1','X-Actor':actor}})
  return {ok:res.ok,body:await res.json()}
}
// Search state outlives remounts caused by account refreshes.
const query=ref(''),found=ref<{name:string;avatar:string;xp:number}[]>([]),next=ref<string|null>(null),open=ref<Profile|null>(null),note=ref('')
export function mountCommunity(target:Element,s:Social) {
  const bio=ref(s.profile.bio),avatar=ref(s.profile.avatar),visible=ref(s.profile.discoverable)
  let ticket=0
  async function search(more=false){
    const mine=++ticket
    const r=await get('players?'+new URLSearchParams({q:query.value.trim(),...(more&&next.value?{after:next.value}:{})}),s.id)
    if(mine!==ticket)return
    if(!r.ok){note.value=r.body.error;return}
    found.value=more?[...found.value,...r.body.players]:r.body.players
    next.value=r.body.next
  }
  async function view(name:string){
    const r=await get('profile?name='+encodeURIComponent(name),s.id)
    open.value=r.ok?r.body:null
    note.value=r.ok?'':r.body.error
  }
  if(!found.value.length)search()
  const relation=(name:string)=>s.friends.find(f=>f.name===name)
  const app=createApp({setup:()=>()=>[
    h('section',{class:'hero'},h('div',[h('div',{class:'eyebrow'},'Greyhaven   /   Drivers'),h('h1',[glyph[s.profile.avatar]+'  '+s.name]),
      h('p',s.profile.bio||'Add a short line about your garage.')])),
    h('section',{class:'grid'},[
      h('article',[h('div',h('small','Your profile')),
        h('div',h('input',{'aria-label':'Profile line',maxlength:160,style:'width:100%',value:bio.value,onInput:(e:Event)=>bio.value=(e.target as HTMLInputElement).value})),
        h('div',{class:'actions'},avatars.map(a=>h('button',{type:'button',class:a===avatar.value?'primary':'','aria-pressed':String(a===avatar.value),onClick:()=>avatar.value=a},glyph[a]+' '+a))),
        h('label',{style:'display:flex;gap:.5rem;align-items:center;margin:.75rem 0'},[h('input',{type:'checkbox',style:'width:1.1rem;height:1.1rem;margin:0',checked:visible.value,onChange:(e:Event)=>visible.value=(e.target as HTMLInputElement).checked}),'Listed in driver search']),
        action('Save profile','profile',{bio:bio.value,avatar:avatar.value,discoverable:visible.value},true)]),
      h('article',[h('small','Friends · '+s.friends.filter(f=>f.accepted).length),
        ...s.friends.map(f=>h('div',{class:'row'},[h('a',{href:'#community',onClick:()=>view(f.name)},glyph[f.avatar]+' '+f.name),
          f.accepted?action('Remove','unfriend',{name:f.name}):f.outgoing?h('small','Requested'):h('div',{class:'actions'},[action('Accept','respond',{name:f.name,accept:true},true),action('Decline','respond',{name:f.name,accept:false})])])),
        s.friends.length?null:h('p','Find drivers below and send a request.'),
        s.blocks.length?h('details',[h('summary','Blocked · '+s.blocks.length),...s.blocks.map(n=>h('div',{class:'row'},[h('span',n),action('Unblock','unblock',{name:n})]))]):null])
    ]),
    h('div',{class:'bar'},[h('h2','Find drivers'),h('input',{type:'search','aria-label':'Search drivers',placeholder:'Name starts with',value:query.value,
      onInput:(e:Event)=>{query.value=(e.target as HTMLInputElement).value;search()}})]),
    note.value?h('p',note.value):null,
    open.value?h('section',{class:'grid'},[h('article',[h('small',(open.value.crew?open.value.crew.name+' · '+open.value.crew.role:'No crew')+' · '+open.value.xp+' XP'),
      h('h2',glyph[open.value.avatar]+' '+open.value.name),h('p',open.value.bio||'No profile line yet.'),
      h('p',open.value.achievements.length?open.value.achievements.join(' · '):'No achievements yet.'),
      h('p',Object.entries(open.value.skills).map(([k,v])=>k+' '+v).join(' · ')||'No verified skills yet.'),
      ...open.value.showcase.map(v=>h('p','On display: '+v.model+' · '+v.hp+'% · '+v.km+' km')),
      open.value.name===s.name?null:h('div',{class:'actions'},[
        open.value.friend||relation(open.value.name)?null:action('Add friend','befriend',{name:open.value.name},true),
        action('Block','block',{name:open.value.name}),action('Report name','report',{name:open.value.name,reason:'name'})])])]):null,
    h('section',{class:'grid'},found.value.length?found.value.map(p=>h('article',[h('small',p.xp+' XP'),h('h2',glyph[p.avatar]+' '+p.name),
      h('button',{type:'button',onClick:()=>view(p.name)},'View profile')])):[h('p',query.value?'No listed driver starts with that name.':'No other listed drivers yet.')]),
    next.value?h('button',{type:'button',onClick:()=>search(true)},'More drivers'):null
  ]})
  app.mount(target)
  return ()=>app.unmount()
}
