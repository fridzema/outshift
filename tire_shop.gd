extends RefCounted

# A single fitted set and one compatible spare per other compound, per vehicle.
# Mounted health lives exclusively on the chassis, spare health in the rack.
const MODELS=["vela","kestrel","atlas","club"]
const TYPES={
	"road":{"name":"Arden R1","price":45,"front":1.,"rear":1.,"wear":1.,"text":"Balanced road grip"},
	"sport":{"name":"Arden S4","price":85,"front":1.16,"rear":1.16,"wear":1.45,"text":"+16% grip   /   +45% wear"},
	"slide":{"name":"Kite D2","price":70,"front":1.04,"rear":.83,"wear":1.2,"text":"+4% front   /   −17% rear grip   /   +20% wear"}
}

static func valid(value) -> bool:
	if not value is Dictionary:return false
	for id in value:
		var set_data=value[id]
		if not id in MODELS or not set_data is Dictionary or not set_data.has_all(["mounted","rack"]):return false
		if not set_data.mounted in TYPES or not set_data.rack is Dictionary:return false
		for compound in set_data.rack:
			if not compound in TYPES or compound==set_data.mounted:return false
			var hp=set_data.rack[compound]
			if not (hp is int or hp is float) or not is_finite(hp) or hp<0 or hp>100:return false
	return true

static func stock(data:Dictionary,car) -> Dictionary:
	return data.tires.get(MODELS[car.get_meta("fleet_index",car.kind)],{"mounted":"sport" if car.mods[1] else "road","rack":{}})

static func apply(data:Dictionary,car):
	var id=stock(data,car).mounted
	car.compound=id
	car.mods[1]=int(id=="sport")

static func swap(data:Dictionary,car,key:String) -> bool:
	if not TYPES.has(key):return false
	var record=stock(data,car)
	if record.mounted==key:return false
	var cost=0 if record.rack.has(key) else TYPES[key].price
	if cost>data.cash:return false
	var hp=record.rack.get(key,100.)
	record.rack.erase(key)
	record.rack[record.mounted]=car.condition[3]
	record.mounted=key
	data.tires[MODELS[car.get_meta("fleet_index",car.kind)]]=record
	data.cash-=cost
	if cost:data.xp.Mechanics+=10
	car.condition[3]=hp
	apply(data,car)
	car.refresh()
	return true
