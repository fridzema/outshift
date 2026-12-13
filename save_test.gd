extends SceneTree

const Career=preload("career.gd")

func _initialize():
	call_deferred("run")

func put(path:String,v:Dictionary):
	var f=FileAccess.open(path,FileAccess.WRITE)
	assert(f)
	f.store_string(JSON.stringify(v))
	f.close()

func run():
	var slot="user://save-test-%s-%s.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	var a=Career.new()
	a.data.seat=1
	a.data.locker={"Wrench":2}
	a.data.drops=[["Board",[1,.45,4]]]
	for i in 3:
		a.data.cars.append([[i*4-4,.85,0],.25,[90,89,80,78,100,95],.3,[0,1,0,0,0,0,0,0]])
	assert(a.valid(a.data))
	var legacy=a.data.duplicate(true)
	for key in ["tires","shattered","jobs","pace","mode","fleet"]:legacy.erase(key)
	put(slot,legacy)
	assert(a.read_save(slot))
	assert(a.data.seat==1 and a.data.tires.is_empty())
	assert(a.write(slot))
	var disk=JSON.parse_string(FileAccess.get_file_as_string(slot))
	assert(disk.version==3 and disk.seat=="GH-320")
	assert(disk.bag["tool.wrench"]==1 and disk.locker["tool.wrench"]==2)
	assert(disk.cars["GH-320"].mods.tires==1 and disk.cars["GH-816"].condition.brakes==100)
	assert(disk.drops[0][0]=="electrical.board")
	var v2=disk.duplicate(true)
	v2.version=2
	v2.erase("fleet")
	v2.erase("mode")
	v2.seat="kestrel"
	v2.cars={"vela":disk.cars["GH-014"],"kestrel":disk.cars["GH-320"],"atlas":disk.cars["GH-816"]}
	var migrated=a.store.decode(v2)
	assert(migrated.mode=="sandbox" and migrated.seat==1 and migrated.cars[1][4][1]==1)
	var invalid=disk.duplicate(true)
	invalid.cars["GH-014"].mods.tires=.5
	put(slot,invalid)
	assert(a.decode_slot(slot)==null)
	assert(a.read_save(slot) and a.data.cars[0][4][1]==1) # recovered v1
	a.data.cash=500
	assert(a.write(slot))
	assert(a.decode_slot(slot+".bak").cash==320)
	var old=FileAccess.get_file_as_string(slot)
	a.data.cars[2][4][3]=.1
	assert(not a.valid(a.data) and not a.write(slot))
	assert(FileAccess.get_file_as_string(slot)==old)
	assert(a.read_save(slot) and a.data.cash==500)
	print("Schema 1 recovery, schema 2 and 3 migration, binary upgrades and backup retention passed")
	for key in ["mods","condition","pos","yaw","dirt"]:
		invalid=disk.duplicate(true)
		invalid.cars["GH-014"][key]=null
		assert(a.store.decode(invalid)==null)
	for key in disk:
		invalid=disk.duplicate(true)
		invalid[key]=null
		assert(a.store.decode(invalid)==null)
	invalid=disk.duplicate(true)
	invalid.cars.erase("GH-320")
	assert(a.store.decode(invalid)==null)
	invalid=disk.duplicate(true)
	invalid.bag["unknown.item"]=2
	assert(a.store.decode(invalid)==null)
	invalid=disk.duplicate(true)
	invalid.opened=["crate_1_2","crate_1_2"]
	assert(a.store.decode(invalid)==null)
	invalid=disk.duplicate(true)
	invalid.tires={"GH-320":{"mounted":"slide","rack":{}}}
	assert(a.store.decode(invalid)==null)
	invalid=disk.duplicate(true)
	invalid.version=999
	put(slot,invalid)
	assert(not a.write(slot))
	assert(JSON.parse_string(FileAccess.get_file_as_string(slot)).version==999)
	# No partial transaction on failure. Max stack and weight are independent.
	a.data.locker.Wrench=99
	var balance=a.data.cash
	assert(not a.transfer("Wrench",true))
	assert(a.data.bag.Wrench==1 and a.data.locker.Wrench==99)
	assert(not a.trade("unknown",true) and a.data.cash==balance)
	assert(not a.craft("unknown"))
	for k in a.RECIPES:
		var recipe=a.RECIPES[k]
		var cost=0
		for i in recipe.slice(1):cost+=a.ITEMS[i][2]
		assert(cost<a.ITEMS[k][2])
		var b=Career.new()
		b.data.bag={}
		for i in recipe.slice(1):assert(b.change(i,1))
		var before=b.data.bag.duplicate()
		assert(not b.craft(k) and b.data.bag==before)
		assert(b.change(recipe[0],1) and b.craft(k))
		assert(b.data.bag.size()==2 and b.data.bag[k]==1 and b.data.bag[recipe[0]]==1)
		print(k," materials $",cost," retail $",a.ITEMS[k][2])
	for suffix in ["",".new",".bak",".bak.new"]:
		if FileAccess.file_exists(slot+suffix):
			assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))==OK)
	print("SAVE PASS")
	quit()
