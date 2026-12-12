extends RefCounted

const ITEMS = {
	"Wrench":["Tool",2,35], "Meter":["Tool",1,35],
	"Steel":["Stock",2,10], "Rubber":["Stock",1,8], "Wire":["Electrics",0.3,6],
	"Board":["Electrics",0.5,15], "Oil":["Fluid",1,10], "Soap":["Fluid",1,5],
	"Cloth":["Stock",0.1,4], "Bearing":["Hardware",0.5,10], "Bolt":["Hardware",0.2,5],
	"Filter":["Part",1,12], "Service":["Kit",2,45], "Detail":["Kit",1,15], "ECU":["Part",1,55]
}
const RECIPES = {
	"Service":["Wrench","Steel","Bearing","Bolt","Oil","Filter"],
	"Detail":["Wrench","Cloth","Soap","Rubber"],
	"ECU":["Meter","Board","Wire","Bolt"]
}
const ROUTE = [Vector2(0,-16),Vector2(90,-16),Vector2(90,-106),Vector2(0,-106),Vector2(0,-196),Vector2(-90,-196),Vector2(-90,-16),Vector2(0,-16)]
const MODELS=["vela","kestrel","atlas"]
var splits=[]
var data = {"pace":{},"jobs":{"active":"","clean":true,"completed":0},"version":1,"opened":[],"shattered":[],"cash":320,"bag":{"Wrench":1,"Meter":1,"Wire":1,"Bolt":2,"Soap":1},"locker":{},"xp":{"Driving":0.0,"Mechanics":0.0,"Engineering":0.0,"Fitness":0.0},"best":0.0,"night":true,"quality":true,"assist":true,"touch":false,"cars":[],"drops":[],"seat":-1,"pos":[0,0.2,4]}
var jobs=preload("dispatch.gd").new()
var gate = -1
var timer = 0.0
var chain = 0.0
var grace = 0.0
var result = ""

func weight():
	var total = 0.0
	for key in data.bag:
		total += ITEMS[key][1]*data.bag[key]
	return total

func change(key,n,locker=false):
	var bag = data.locker if locker else data.bag
	var count = bag.get(key,0)+n
	if count < 0 or count > 99 or (n>0 and not locker and weight()+ITEMS[key][1]*n>24+level("Fitness")*2):
		return false
	if count: bag[key]=count
	else: bag.erase(key)
	return true

func level(skill):
	return mini(5,int(data.xp[skill]/100))

func trade(key,buy):
	var price = ITEMS[key][2] if buy else -int(ITEMS[key][2]*0.55)
	if price>data.cash or not change(key,1 if buy else -1): return false
	data.cash-=price
	return true

func transfer(key,deposit):
	if not change(key,-1,!deposit): return false
	if change(key,1,deposit): return true
	change(key,1,!deposit)
	return false

func craft(key):
	var parts = RECIPES[key]
	for item in parts:
		if not data.bag.has(item): return false
	if data.bag.get(key,0)>=99: return false
	for item in parts.slice(1): change(item,-1)
	if not change(key,1):
		for item in parts.slice(1): change(item,1)
		return false
	data.xp.Engineering+=25
	return true

const COMPONENTS=["Engine","Gearbox","Suspension","Tires","Brakes","Body"]
const PARTS=["Engine","Tires","Suspension","Brakes","Differential","Paint","Rims","Height"]
const STOCK=["","Road","Stock","Stock","Open","Original","Silver","Stock"]
const TUNED=["","Grip +16%","Firm +32%","+28%","LSD","Alt","Gold","−55 mm"]

func preview(car,i):
	if i==0:
		var torque=car.spec.torque
		var tuned=roundi(torque*1.26)
		return "%d → %d Nm"%([tuned,torque] if car.mods[i] else [torque,tuned])
	return "%s → %s"%([TUNED[i],STOCK[i]] if car.mods[i] else [STOCK[i],TUNED[i]])

func quote(car,index):
	if index>=10:
		var damage=100.-car.condition[index-10]
		return ceili(damage*.6*(1-level("Mechanics")*.1))
	if index==8: return 0 if data.bag.has("Service") else ceili((600-car.condition.reduce(func(a,b):return a+b))*0.6*(1-level("Mechanics")*0.1))
	if index==9: return 0 if data.bag.has("Detail") else 12
	if car.mods[index]: return 0
	if index==0 and data.bag.has("ECU"): return 0
	return int([180,85,110,65,90,35,45,40][index]*(1-level("Engineering")*0.08))

func service(car,index):
	if index<0 or index>=10+COMPONENTS.size():return false
	var price=quote(car,index)
	if data.cash<price: return false
	if index>=10:
		if car.condition[index-10]>=100:return false
		car.condition[index-10]=100.
	elif index==8:
		if car.condition.min()>=100:return false
		change("Service",-1)
		car.condition.fill(100.0)
	elif index==9:
		if car.dirt<=0:return false
		change("Detail",-1)
		car.dirt=0.0
	else:
		if index==0 and not car.mods[index]:change("ECU",-1)
		car.mods[index]=1-int(car.mods[index])
	data.cash-=price
	if index==8 or price>0:data.xp.Mechanics+=10
	car.refresh()
	return true

func toggle_run():
	gate=0 if gate<0 else -1
	timer=-3.
	splits=[]

func record(kind):
	return data.pace.get(MODELS[kind],[]) if kind>=0 else []

func split_text():
	var previous=record(int(data.seat))
	if previous.is_empty():return "SET A FIRST TIME"
	if gate<=0 or splits.is_empty():return "CAR BEST    %.2f s"%previous[-1]
	return "SPLIT %02d    %+.2f s   vs best"%[gate,splits[-1]-previous[gate-1]]

func finish_run():
	gate=-1
	var kind=int(data.seat)
	var previous=record(kind)
	var personal=previous.is_empty() or timer<previous[-1]
	if personal and kind>=0 and splits.size()==ROUTE.size():
		data.pace[MODELS[kind]]=splits.duplicate()
	data.best=timer if not data.best else minf(timer,data.best)
	data.cash+=250
	data.xp.Driving+=100
	var verdict="CAR BEST" if personal else "%+.2f s"%(timer-previous[-1])
	result="FINISH   %.2f s    %s    +$250   +100 XP"%[timer,verdict]

func tick(dt,pos,speed,angle,impact):
	var finished=false
	if gate>=0:
		timer+=dt
		if timer>=0 and pos.distance_to(ROUTE[gate])<9:
			splits.append(timer)
			gate+=1
			if gate==ROUTE.size():
				finish_run()
				finished=true
	if impact>5: chain=0
	elif speed>7 and angle>13 and angle<75:
		chain+=dt*angle*minf(4,speed/8)
		grace=1.5
	elif chain>0:
		grace-=dt
		if grace<=0:
			if chain>=20:
				var reward=int(chain/4*(1+level("Driving")*0.1))
				data.cash+=reward
				data.xp.Driving+=chain/5
				if not finished:result="DRIFT   %d pts    +$%d"%[chain,reward]
			chain=0

const PATH="user://greyhaven.json"
func decode_slot(file):
	if not FileAccess.file_exists(file):return null
	var v=JSON.parse_string(FileAccess.get_file_as_string(file))
	if not v is Dictionary:return null
	# Old version 1 saves recorded loot only and predate delivery jobs.
	if not v.has("shattered"):v.shattered=[]
	if not v.has("pace"):v.pace={}
	if not v.has("jobs"):v.jobs=preload("dispatch.gd").new().snapshot()
	return v if valid(v) else null

func write(path=PATH):
	data.jobs=jobs.snapshot()
	if not valid(data):return false
	var f=FileAccess.open(path+".new",FileAccess.WRITE)
	if not f:return false
	f.store_string(JSON.stringify(data))
	f.close()
	if decode_slot(path+".new")==null:return false
	# Never replace a known-good backup with a corrupt primary after recovery.
	if decode_slot(path)!=null:
		if DirAccess.copy_absolute(path,path+".bak.new")!=OK:return false
		if DirAccess.rename_absolute(path+".bak.new",path+".bak")!=OK:return false
	return DirAccess.rename_absolute(path+".new",path)==OK

func read_save(path=PATH):
	for file in [path,path+".bak"]:
		var v=decode_slot(file)
		if v!=null:
			data=v
			jobs.restore(v.jobs)
			return true
	return false

func numeric(n):
	return (n is float or n is int) and is_finite(n)
func numbers(a,count,low,high):
	if not a is Array or a.size()!=count:return false
	for n in a:
		if not numeric(n) or n<low or n>high:return false
	return true
func valid(v):
	if not v is Dictionary or not v.has_all(data.keys()) or v.version!=1:return false
	if not jobs.valid(v.jobs) or not v.pace is Dictionary:return false
	for model in v.pace:
		var times=v.pace[model]
		if not model in MODELS or not numbers(times,ROUTE.size(),0.,1e10):return false
		for i in range(1,times.size()):
			if times[i]<=times[i-1]:return false
	if not numbers(v.pos,3,-500,500) or not numbers([v.cash,v.best],2,0,1e10):return false
	if not numeric(v.seat) or int(v.seat)!=v.seat or not int(v.seat) in [-1,0,1,2]:return false
	for key in ["touch","night","assist","quality"]:
		if not v[key] is bool:return false
	if not v.xp is Dictionary or not v.xp.has_all(data.xp.keys()) or not numbers(v.xp.values(),4,0,1e10):return false
	for bag in [v.bag,v.locker]:
		if not bag is Dictionary:return false
		for k in bag:
			if not ITEMS.has(k) or not numeric(bag[k]) or int(bag[k])!=bag[k] or bag[k]<1 or bag[k]>99:return false
	if not v.opened is Array:return false
	for id in v.opened:
		if not id is String or not id.begins_with("crate_"):return false
	if not v.shattered is Array:return false
	for id in v.shattered:
		if not id in v.opened:return false
	if not v.drops is Array:return false
	for d in v.drops:
		if not d is Array or d.size()!=2 or not ITEMS.has(d[0]) or not numbers(d[1],3,-500,500):return false
	if not v.cars is Array or v.cars.size()!=3:return false
	for c in v.cars:
		if not c is Array or c.size()!=5 or not numbers(c[0],3,-500,500) or not numeric(c[1]):return false
		if not numbers(c[2],6,0,100) or not numbers([c[3]],1,0,1) or not numbers(c[4],8,0,1):return false
	return true
