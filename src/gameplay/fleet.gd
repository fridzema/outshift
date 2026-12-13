extends RefCounted

# A small authored stock book. IDs stay with the chassis through a sale.
const IDS=["GH-014","GH-320","GH-816","GH-417"]
const MODELS=["vela","kestrel","atlas","kestrel"]
const KINDS=[0,1,2,1]
const LABELS=["2012 Vela Compact","2016 Kestrel R320","2019 Atlas Utility","2018 Kestrel R320"]
const SOURCES=["Port staff pool","Breaker Yard • non-runner","Harbor freight","Pier 4 • club car"]
const PRICES=[0,270,760,980]
const VALUES=[185,735,645,825]
const ODOMETERS=[91720,143120,80120,39100]
const PARTS={
	"stock6":{"slot":"gearbox","label":"Factory 6","price":95,"scale":1.0,"note":"Factory gearing"},
	"close6":{"slot":"gearbox","label":"Rally 6","price":135,"scale":1.18,"note":"+18% wheel torque • shorter gears"},
	"tour6":{"slot":"gearbox","label":"Tour 6","price":115,"scale":.88,"note":"−12% cruising rpm • slower launch"},
	"factory":{"slot":"engine","label":"Factory long block","price":145,"scale":1.0,"note":"Standard output"},
	"rs":{"slot":"engine","label":"R320 RS","price":235,"scale":1.22,"note":"+22% torque • Kestrel only"}
}
const SLOTS={"engine":0,"gearbox":1}
const HEALTH=[0.,37.,48.,18.,52.,24.]

static func create(career:bool):
	var book={}
	for i in (4 if career else 3):
		book[IDS[i]]={"model":MODELS[i],"status":"owned" if i==0 or not career else "listed",
			"km":ODOMETERS[i],"paid":0,"history":[],"engine":"factory","gearbox":"stock6","spares":{},"serial":2,
			"tags":{"factory":1,"stock6":2}}
	return book

static func record(d,i:int):
	return d.fleet[IDS[i]]

static func log_event(rec,message:String):
	rec.history.append("%d km  /  %s"%[int(rec.km),message])
	if rec.history.size()>12:rec.history.pop_front()

static func apply(rec,c):
	c.gearing=PARTS[rec.gearbox].scale
	c.engine_gain=PARTS[rec.engine].scale

static func compatible(model,key):
	return PARTS.has(key) and (key!="rs" or model=="kestrel")

static func transact(d,i:int,c,key:String,sell:bool) -> bool:
	if i<0 or i>=d.fleet.size() or c.get_meta("fleet_index",-1)!=i:return false
	var rec=record(d,i)
	if rec.status!="owned" or not compatible(rec.model,key) or c.kind!=KINDS[i]:return false
	var part=PARTS[key]
	var slot=part.slot
	var previous=rec[slot]
	if previous==key:
		if sell or c.condition[SLOTS[slot]]>0 or d.cash<part.price:return false
		d.cash-=part.price
		rec.serial+=1
		rec.tags[key]=rec.serial
		c.condition[SLOTS[slot]]=100.
		log_event(rec,"Replaced failed "+part.label)
		c.refresh()
		return true
	if sell:
		if not rec.spares.has(key):return false
		d.cash+=offer(rec,key)
		rec.spares.erase(key)
		rec.tags.erase(key)
		log_event(rec,"Sold "+part.label)
		return true
	var cost=0 if rec.spares.has(key) else part.price
	if d.cash<cost:return false
	if cost:
		rec.serial+=1
		rec.tags[key]=rec.serial
	var hp=rec.spares.get(key,100.)
	rec.spares.erase(key)
	rec.spares[previous]=c.condition[SLOTS[slot]]
	rec[slot]=key
	c.condition[SLOTS[slot]]=hp
	d.cash-=cost
	if cost:d.xp.Mechanics+=12
	log_event(rec,"Installed "+part.label)
	apply(rec,c)
	c.refresh()
	return true

static func offer(rec,key):
	return int(PARTS[key].price*.38*rec.spares[key]/100.)

static func value(i,c):
	var health=c.condition.reduce(func(total,n):return total+n,0.)/600.
	return int(VALUES[i]*health*health*(1.-c.dirt*.2))

static func valid(book,mode,seat):
	if not mode in ["career","sandbox"] or not book is Dictionary:return false
	var count=4 if mode=="career" else 3
	if book.size()!=count or seat>=count:return false
	for i in count:
		var r=book.get(IDS[i])
		if not r is Dictionary or not r.has_all(["model","status","km","paid","history","engine","gearbox","spares","tags","serial"]):return false
		if r.model!=MODELS[i] or not r.status in ["listed","owned","sold"]:return false
		if (i==seat or i==0 or mode=="sandbox") and r.status!="owned":return false
		if not valid_number(r.km,1e9) or not valid_number(r.paid,1e6):return false
		if not r.history is Array or r.history.size()>12:return false
		for entry in r.history:
			if not entry is String or entry.length()>128:return false
		if not r.spares is Dictionary or not r.tags is Dictionary or r.tags.size()!=r.spares.size()+2:return false
		for slot in SLOTS:
			if not compatible(r.model,r[slot]) or PARTS[r[slot]].slot!=slot or not r.tags.has(r[slot]):return false
		if not valid_number(r.serial,1e9) or r.serial!=int(r.serial):return false
		var seen={}
		for key in r.tags:
			var tag=r.tags[key]
			if not valid_number(tag,r.serial) or tag<1 or tag!=int(tag) or seen.has(int(tag)):return false
			seen[int(tag)]=true
		for key in r.spares:
			if not compatible(r.model,key) or not r.tags.has(key) or r[PARTS[key].slot]==key or not valid_number(r.spares[key],100):return false
	return true

static func valid_number(n,limit):
	return (n is float or n is int) and is_finite(n) and n>=0 and n<=limit
