extends RefCounted

# Inventory and commerce transactions operate on a single career snapshot.
# Each catalog row is category, kilograms and purchase price.
const ITEMS = {
	"Wrench":["Tool",2,35], "Meter":["Tool",1,35],
	"Steel":["Stock",2,10], "Rubber":["Stock",1,8], "Wire":["Electrics",0.3,6],
	"Board":["Electrics",0.5,15], "Oil":["Fluid",1,10], "Soap":["Fluid",1,5],
	"Cloth":["Stock",0.1,4], "Bearing":["Hardware",0.5,10], "Bolt":["Hardware",0.2,5],
	"Filter":["Part",1,12], "Service":["Kit",2,64], "Detail":["Kit",1,24], "ECU":["Part",1,55]
}
const RECIPES = {
	"Service":["Wrench","Steel","Bearing","Bolt","Oil","Filter"],
	"Detail":["Wrench","Cloth","Soap","Rubber"],
	"ECU":["Meter","Board","Wire","Bolt"]
}

const STACK_LIMIT=99

static func weight(bag: Dictionary) -> float:
	var total:=0.0
	for key in bag:
		total+=ITEMS[key][1]*bag[key]
	return total

static func level(data: Dictionary, skill: String) -> int:
	return mini(5,int(data.xp[skill]/100))

static func fits(data: Dictionary, bag: Dictionary) -> bool:
	return weight(bag)<=24+level(data,"Fitness")*2+.00001

static func change(data: Dictionary,key:String,n:int,locker:=false) -> bool:
	if not ITEMS.has(key) or n==0:return false
	var bag:Dictionary=data.locker if locker else data.bag
	var count=int(bag.get(key,0))+n
	if count<0 or count>STACK_LIMIT:return false
	if n>0 and not locker and weight(bag)+ITEMS[key][1]*n>24+level(data,"Fitness")*2+.00001:
		return false
	if count:bag[key]=count
	else:bag.erase(key)
	return true

static func resale(key:String) -> int:
	var proceeds=int(ITEMS[key][2]*.55)
	if RECIPES.has(key):
		var cost=0
		for ingredient in RECIPES[key].slice(1):cost+=ITEMS[ingredient][2]
		proceeds=mini(proceeds,int(cost*.9))
	return proceeds

static func trade(data:Dictionary,key:String,buy:bool) -> bool:
	if not ITEMS.has(key):return false
	var price=ITEMS[key][2] if buy else -resale(key)
	if price>data.cash or not change(data,key,1 if buy else -1):return false
	data.cash-=price
	return true

static func transfer(data:Dictionary,key:String,deposit:bool) -> bool:
	var source:Dictionary=data.bag if deposit else data.locker
	if not source.has(key) or not change(data,key,1,deposit):return false
	return change(data,key,-1,not deposit)

static func craft(data:Dictionary,key:String) -> bool:
	if not RECIPES.has(key):return false
	var parts=RECIPES[key]
	var next:Dictionary=data.bag.duplicate()
	# The first entry is a reusable tool. Validate the entire recipe before
	# mutating live stock. Repeated ingredients must each be available.
	if not next.has(parts[0]) or next.get(key,0)>=STACK_LIMIT:return false
	for ingredient in parts.slice(1):
		if not next.has(ingredient):return false
		next[ingredient]-=1
		if next[ingredient]==0:next.erase(ingredient)
	next[key]=next.get(key,0)+1
	if not fits(data,next):return false
	data.bag=next
	data.xp.Engineering+=25
	return true
