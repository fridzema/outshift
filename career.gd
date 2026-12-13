extends RefCounted

const Fleet=preload("src/gameplay/fleet.gd")
const Stock=preload("src/gameplay/stock.gd")
const Service=preload("src/gameplay/service.gd")
const SaveStore=preload("src/persistence/save_store.gd")
const ITEMS=Stock.ITEMS
const RECIPES=Stock.RECIPES
const COMPONENTS=Service.COMPONENTS
const PARTS=Service.PARTS
const STOCK=Service.STOCK
const TUNED=Service.TUNED
const ROUTE = [Vector2(0,-16),Vector2(90,-16),Vector2(90,-106),Vector2(0,-106),Vector2(0,-196),Vector2(-90,-196),Vector2(-90,-16),Vector2(0,-16)]
const MODELS=SaveStore.MODELS
var store=SaveStore.new(ROUTE.size())
var splits=[]
var data = {"mode":"sandbox","fleet":Fleet.create(false),"tires":{},"pace":{},"jobs":{"active":"","clean":true,"completed":0},"version":1,"opened":[],"shattered":[],"cash":320,"bag":{"Wrench":1,"Meter":1,"Wire":1,"Bolt":2,"Soap":1},"locker":{},"xp":{"Driving":0.0,"Mechanics":0.0,"Engineering":0.0,"Fitness":0.0},"best":0.0,"night":true,"quality":true,"assist":true,"touch":false,"cars":[],"drops":[],"seat":-1,"pos":[0,0.2,4]}
var jobs=preload("dispatch.gd").new()
var gate = -1
var timer = 0.0
var chain = 0.0
var grace = 0.0
var result = ""

func weight():return Stock.weight(data.bag)
func level(skill):return Stock.level(data,skill)
func change(key,n,locker=false):return Stock.change(data,key,n,locker)
func trade(key,buy):return Stock.trade(data,key,buy)
func transfer(key,deposit):return Stock.transfer(data,key,deposit)
func craft(key):return Stock.craft(data,key)
func preview(car,i):return Service.preview(car,i)
func quote(car,index):return Service.quote(data,car,index)
func service(car,index):return Service.service(data,car,index)

func toggle_run():
	gate=0 if gate<0 else -1
	timer=-3.
	splits=[]

func record(kind):
	return data.pace.get(MODELS[kind],[]) if kind>=0 else []

func split_text():
	var previous=record(Fleet.KINDS[int(data.seat)])
	if previous.is_empty():return "SET A FIRST TIME"
	if gate<=0 or splits.is_empty():return "CAR BEST    %.2f s"%previous[-1]
	return "SPLIT %02d    %+.2f s   vs best"%[gate,splits[-1]-previous[gate-1]]

func finish_run():
	gate=-1
	var kind=Fleet.KINDS[int(data.seat)] if data.seat>=0 else -1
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
func decode_slot(file):return store.decode_slot(file)
func valid(v):return store.valid(v)

func write(path=PATH):
	data.jobs=jobs.snapshot()
	return store.write(path,data)

func read_save(path=PATH):
	for file in [path,path+".bak"]:
		var v=decode_slot(file)
		if v!=null:
			data=v
			jobs.restore(v.jobs)
			return true
	return false
