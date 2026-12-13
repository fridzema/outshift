extends SceneTree

# Use a private store instance for each simulated interruption. The committed
# primary rename is the only point at which a fresh reader should see the sale.
class BrokenDisk extends "res://src/persistence/save_store.gd":
	var stage:String

	func _open_stage(file:String) -> FileAccess:
		if stage=="create":return null
		return super._open_stage(file)

	func _write_stage(file:FileAccess,raw:String) -> bool:
		if stage=="full":
			file.store_string(raw.left(20))
			return false
		if stage=="truncated":
			return super._write_stage(file,raw.left(20))
		return super._write_stage(file,raw)

	func _copy_primary(path:String,target:String) -> Error:
		if stage=="copy":return ERR_CANT_CREATE
		# Simulate a stale but independently valid backup image.
		if stage=="validate":return super._copy_primary(path+".bak",target)
		return super._copy_primary(path,target)

	func _replace(source:String,target:String) -> Error:
		var backup=target.ends_with(".bak")
		if stage==("backup" if backup else "primary"):return ERR_CANT_CREATE
		var error=super._replace(source,target)
		if not backup and stage=="lost_ack":return ERR_FILE_CANT_WRITE
		return error

func _initialize():call_deferred("run")

func run():
	var g=preload("main.tscn").instantiate()
	root.add_child(g)
	var cp=g.checkpoints
	var prefix="user://fault-%s-%s-"%[OS.get_process_id(),Time.get_ticks_usec()]
	for stage in ["create","full","truncated","copy","validate","backup","primary","lost_ack"]:
		cp.prefix=prefix+stage+"-"
		g.new_session("career")
		for n in 10:await physics_frame
		g.ui.menu("market")
		g.state.cash=2000
		assert(g.Market.trade(g,2,true))
		var start=g.state.cash
		var expected=start+g.Fleet.value(2,g.cars[2])
		var file=cp.path
		var original=FileAccess.get_file_as_string(file)
		var backup=FileAccess.get_file_as_string(file+".bak")
		assert(backup!=original)
		var disk=BrokenDisk.new(g.life.ROUTE.size())
		disk.stage=stage
		g.life.store=disk
		assert(g.Market.trade(g,2,false))
		assert(cp.failed and cp.dirty and g.state.cash==expected)
		assert(not g.Market.trade(g,2,false))
		if stage!="lost_ack":
			assert(FileAccess.get_file_as_string(file)==original)
		var rotated=stage in ["primary","lost_ack"]
		assert(FileAccess.get_file_as_string(file+".bak")== (original if rotated else backup))
		# Drop all in-memory state, including the failing store, before replay.
		g.load_session("career")
		assert(g.life.store!=disk and not cp.failed)
		if stage=="lost_ack":
			assert(g.state.cash==expected and not g.cars[2].visible)
		else:
			assert(g.state.cash==start and g.cars[2].visible)
			assert(g.Market.trade(g,2,false))
		for i in 2:
			g.load_session("career")
			assert(g.state.cash==expected and not g.cars[2].visible)
			assert(not g.Market.trade(g,2,false))
		for suffix in ["",".new",".bak",".bak.new"]:
			if FileAccess.file_exists(file+suffix):
				assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(file+suffix))==OK)
	print("FAULT PASS | 8 storage failures, known-good snapshots retained, sale replay settled once")
	quit()
