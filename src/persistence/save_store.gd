extends RefCounted

# Disk schema 2 replaces positional vehicle, seat and part contracts with IDs.
# The scene still consumes the original runtime arrays.
const Stock=preload("../gameplay/stock.gd")
const Tires=preload("res://tire_shop.gd")
const Delivery=preload("res://dispatch.gd")
const Fleet=preload("../gameplay/fleet.gd")
const VERSION=3
const MODELS=["vela","kestrel","atlas"]
const SYSTEMS=["engine","gearbox","suspension","tires","brakes","body"]
const MODS=["engine","tires","suspension","brakes","differential","paint","rims","height"]
const SKILLS=["Driving","Mechanics","Engineering","Fitness"]
const SETTINGS=["touch","night","assist","quality"]
const REQUIRED=["pos","cash","best","seat","xp","bag","locker","opened","shattered","drops","cars","jobs","pace","tires","version"]
const ITEMS={
	"tool.wrench":"Wrench","tool.meter":"Meter","raw.steel":"Steel","raw.rubber":"Rubber",
	"electrical.wire":"Wire","electrical.board":"Board","fluid.oil":"Oil","fluid.soap":"Soap",
	"raw.cloth":"Cloth","part.bearing":"Bearing","part.bolt":"Bolt","part.filter":"Filter",
	"kit.service":"Service","kit.detail":"Detail","part.ecu":"ECU"
}
var gate_count:int

func _init(checkpoints:int):
	gate_count=checkpoints

static func keyed(keys:Array,values:Array) -> Dictionary:
	var record={}
	for i in keys.size():record[keys[i]]=values[i]
	return record

static func ordered(keys:Array,record) -> Array:
	var values=[]
	if not record is Dictionary or record.size()!=keys.size():return []
	for key in keys:values.append(record.get(key))
	return values

func encode(data:Dictionary) -> Dictionary:
	var v=data.duplicate(true)
	v.version=VERSION
	v.seat=Fleet.IDS[int(data.seat)] if data.seat>=0 else ""
	v.settings={}
	for k in SETTINGS:
		v.settings[k]=v[k]
		v.erase(k)
	v.cars={}
	v.tires={}
	for i in data.cars.size():
		var c=data.cars[i]
		if data.tires.has(Tires.MODELS[i]):v.tires[Fleet.IDS[i]]=data.tires[Tires.MODELS[i]]
		v.cars[Fleet.IDS[i]]={"pos":c[0],"yaw":c[1],"condition":keyed(SYSTEMS,c[2]),"dirt":c[3],"mods":keyed(MODS,c[4])}
	for bag in ["bag","locker"]:
		v[bag]={}
		for k in data[bag]:v[bag][ITEMS.find_key(k)]=data[bag][k]
	for d in v.drops:d[0]=ITEMS.find_key(d[0])
	return v

func decode(v):
	if not v is Dictionary or not numeric(v.get("version")):return null
	if v.version==1:
		# Older files predate jobs, race splits, component stock and destruction.
		if not v.has("shattered"):v.shattered=[]
		if not v.has("pace"):v.pace={}
		if not v.has("jobs"):v.jobs=Delivery.new().snapshot()
		if not v.has("tires"):v.tires={}
		if not v.has("fleet"):
			v.mode="sandbox"
			v.fleet=Fleet.create(false)
	elif v.version==2 or v.version==VERSION:
		if not v.has_all(REQUIRED) or not v.get("settings") is Dictionary:return null
		for k in SETTINGS:v[k]=v.settings.get(k)
		v.erase("settings")
		var ids=MODELS
		if v.version==2:
			v.mode="sandbox"
			v.fleet=Fleet.create(false)
		else:
			if not v.has_all(["mode","fleet"]) or not v.tires is Dictionary:return null
			ids=Fleet.IDS.slice(0,4 if v.mode=="career" else 3)
			var sets={}
			for vin in v.tires:
				if not vin in ids:return null
				sets[Tires.MODELS[ids.find(vin)]]=v.tires[vin]
			v.tires=sets
		if not v.seat is String or (v.seat!="" and not ids.has(v.seat)):return null
		v.seat=ids.find(v.seat)
		var cars=ordered(ids,v.cars)
		v.cars=[]
		for c in cars:
			if not c is Dictionary or not c.has_all(["pos","yaw","condition","dirt","mods"]):return null
			v.cars.append([c.pos,c.yaw,ordered(SYSTEMS,c.condition),c.dirt,ordered(MODS,c.mods)])
		for bag in ["bag","locker"]:
			if not v[bag] is Dictionary:return null
			var counts={}
			for k in v[bag]:
				if not ITEMS.has(k):return null
				counts[ITEMS[k]]=v[bag][k]
			v[bag]=counts
		if not v.drops is Array:return null
		for d in v.drops:
			if not d is Array or d.size()!=2 or not d[0] is String or not ITEMS.has(d[0]):return null
			d[0]=ITEMS[d[0]]
		v.version=1
	else:return null
	return v if valid(v) else null

func decode_slot(file:String):
	if not FileAccess.file_exists(file):return null
	return decode(JSON.parse_string(FileAccess.get_file_as_string(file)))

# Isolate disk operations so tests can model a short write, failed storage
# operation or lost acknowledgement without touching a player's slots.
func _open_stage(path:String) -> FileAccess:
	return FileAccess.open(path,FileAccess.WRITE)

func _write_stage(file:FileAccess,raw:String) -> bool:
	if not file.store_string(raw):return false
	file.flush()
	return file.get_error()==OK

func _copy_primary(path:String,stage:String) -> Error:
	return DirAccess.copy_absolute(path,stage)

func _replace(stage:String,destination:String) -> Error:
	return DirAccess.rename_absolute(stage,destination)

func write(path:String,data:Dictionary) -> bool:
	if not valid(data):return false
	var raw=JSON.stringify(encode(data),"",true,true)
	var stage=path+".new"
	var f=_open_stage(stage)
	if not f:return false
	var written=_write_stage(f,raw)
	f.close()
	if not written or FileAccess.get_file_as_string(stage)!=raw or decode_slot(stage)==null:return false
	# Never replace a known-good backup with a corrupt primary after recovery.
	if FileAccess.file_exists(path):
		var original=FileAccess.get_file_as_string(path)
		if FileAccess.get_open_error()!=OK:return false
		var previous=JSON.parse_string(original)
		if previous is Dictionary and numeric(previous.get("version")) and previous.version>VERSION:return false
		if decode(previous)!=null:
			var backup_stage=path+".bak.new"
			if _copy_primary(path,backup_stage)!=OK:return false
			# Even valid JSON may be the wrong snapshot after a failed copy.
			if FileAccess.get_file_as_string(backup_stage)!=original or decode_slot(backup_stage)==null:return false
			if _replace(backup_stage,path+".bak")!=OK:return false
	return _replace(stage,path)==OK

static func numeric(n) -> bool:
	return (n is float or n is int) and is_finite(n)

static func numbers(a,count:int,low:float,high:float) -> bool:
	if not a is Array or a.size()!=count:return false
	for n in a:
		if not numeric(n) or n<low or n>high:return false
	return true

func valid(v) -> bool:
	if not v is Dictionary or not v.has_all(REQUIRED) or not numeric(v.version) or v.version!=1:return false
	if not v.tires is Dictionary or not Tires.valid(v.tires):return false
	if not Delivery.new().valid(v.jobs) or not v.pace is Dictionary:return false
	for model in v.pace:
		var times=v.pace[model]
		if not model in MODELS or not numbers(times,gate_count,0.,1e10):return false
		for i in range(1,times.size()):
			if times[i]<=times[i-1]:return false
	if not numbers(v.pos,3,-500,500) or not numbers([v.cash,v.best],2,0,1e10):return false
	if v.cash!=int(v.cash) or not numeric(v.seat) or int(v.seat)!=v.seat or not int(v.seat) in [-1,0,1,2,3]:return false
	for key in SETTINGS:
		if not v.get(key) is bool:return false
	if not v.xp is Dictionary or not v.xp.has_all(SKILLS) or not numbers(v.xp.values(),4,0,1e10):return false
	for bag in [v.bag,v.locker]:
		if not bag is Dictionary:return false
		for k in bag:
			if not Stock.ITEMS.has(k) or not numeric(bag[k]) or int(bag[k])!=bag[k] or bag[k]<1 or bag[k]>Stock.STACK_LIMIT:return false
	if not Stock.fits(v,v.bag):return false
	for records in [v.opened,v.shattered]:
		if not records is Array:return false
		var seen={}
		for id in records:
			if not id is String or not id.begins_with("crate_") or seen.has(id):return false
			seen[id]=true
	for id in v.shattered:
		if not id in v.opened:return false
	if not v.drops is Array:return false
	for d in v.drops:
		if not d is Array or d.size()!=2 or not d[0] is String or not Stock.ITEMS.has(d[0]) or not numbers(d[1],3,-500,500):return false
	if not Fleet.valid(v.get("fleet"),v.get("mode"),v.seat):return false
	if not v.cars is Array or v.cars.size()!=v.fleet.size():return false
	if v.mode=="sandbox" and v.tires.has("club"):return false
	for i in v.cars.size():
		var c=v.cars[i]
		if not c is Array or c.size()!=5 or not numbers(c[0],3,-500,500) or not numeric(c[1]):return false
		if not numbers(c[2],SYSTEMS.size(),0,100) or not numbers([c[3]],1,0,1) or not numbers(c[4],MODS.size(),0,1):return false
		if v.tires.has(Tires.MODELS[i]) and c[4][1]!=int(v.tires[Tires.MODELS[i]].mounted=="sport"):return false
		for flag in c[4]:
			if flag!=0 and flag!=1:return false
	return true
