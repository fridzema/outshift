extends RefCounted

const Stock=preload("stock.gd")
const COMPONENTS=["Engine","Gearbox","Suspension","Tires","Brakes","Body"]
const PARTS=["Engine","Tires","Suspension","Brakes","Differential","Paint","Rims","Height"]
const STOCK=["","Road","Stock","Stock","Open","Original","Silver","Stock"]
const TUNED=["","Grip +16%","Firm +32%","+28%","LSD","Alt","Gold","−55 mm"]

static func preview(car,i):
	if i==0:
		var torque=car.spec.torque
		var tuned=roundi(torque*1.26)
		return "%d → %d Nm"%([tuned,torque] if car.mods[i] else [torque,tuned])
	return "%s → %s"%([TUNED[i],STOCK[i]] if car.mods[i] else [STOCK[i],TUNED[i]])

static func quote(data:Dictionary,car,index:int) -> int:
	if index>=10:
		var damage=100.-car.condition[index-10]
		return ceili(damage*.6*(1-Stock.level(data,"Mechanics")*.1))
	if index==8: return 0 if data.bag.has("Service") else ceili((600-car.condition.reduce(func(a,b):return a+b))*0.6*(1-Stock.level(data,"Mechanics")*0.1))
	if index==9: return 0 if data.bag.has("Detail") else 25
	if car.mods[index]: return 0
	if index==0 and data.bag.has("ECU"): return 0
	return int([180,85,110,65,90,35,45,40][index]*(1-Stock.level(data,"Engineering")*0.08))

static func service(data:Dictionary,car,index:int) -> bool:
	if index==1:return false # Only TireShop may move a fitted set.
	if index<0 or index>=10+COMPONENTS.size():return false
	var price=quote(data,car,index)
	if data.cash<price: return false
	if index>=10:
		if car.condition[index-10]>=100:return false
		car.condition[index-10]=100.
	elif index==8:
		if car.condition.min()>=100:return false
		Stock.change(data,"Service",-1)
		car.condition.fill(100.0)
	elif index==9:
		if car.dirt<=0:return false
		Stock.change(data,"Detail",-1)
		car.dirt=0.0
	else:
		if index==0 and not car.mods[index]:Stock.change(data,"ECU",-1)
		car.mods[index]=1-int(car.mods[index])
	data.cash-=price
	if index==8 or price>0:data.xp.Mechanics+=10
	car.refresh()
	return true
