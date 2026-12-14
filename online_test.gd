extends SceneTree

# Use a dedicated test account after the two-driver browser scenario.
func _initialize():call_deferred("run")

func capture(label):
	var folder=OS.get_environment("CAPTURE_DIR")
	if not folder or DisplayServer.get_name()=="headless":return
	DirAccess.make_dir_recursive_absolute(folder)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK)

func run():
	var g=preload("main.tscn").instantiate()
	root.add_child(g)
	var n=g.network
	var fixture={}
	if OS.has_environment("NETWORK_FIXTURE"):
		fixture=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("NETWORK_FIXTURE")))
		g.state.cash=777777
		var path="user://network-fixture-"+str(Time.get_ticks_usec())+".json"
		assert(g.save_game(path))
		assert(g.life.read_save(path) and g.life.data.cash==777777)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	g.ui.menu("online")
	var user=OS.get_environment("NETWORK_NAME")
	n.login(n.endpoint,user,OS.get_environment("NETWORK_PASSWORD"))
	while n.busy:await process_frame
	if not n.token or n.snapshot.name!=user:
		printerr("NETWORK login failed: ",n.message)
		quit(1)
		return
	var vin=""
	for a in n.snapshot.assets:
		if a.model=="close6" and a.vehicle:vin=a.vehicle
	if not vin:
		printerr("Missing installed close6")
		quit(1)
		return
	if fixture:
		assert(vin==fixture.vin and n.snapshot.balance==90100)
		assert(n.snapshot.assets.any(func(a):return a.id==fixture.part and a.vehicle==vin))
	await capture("network-fleet")
	var wallet=n.snapshot.balance
	n.drive(vin)
	while n.busy:await process_frame
	assert(n.practice and n.selected==vin and g.car().gearing==1.18)
	assert(not g.checkpoints.active and not g.save_game("user://never-write-practice.json"))
	g.action("save")
	g.action("race")
	assert(g.life.gate<0)
	var start=g.car().position
	g.pad.holds.Gas=true
	for i in 200:await physics_frame
	var distance=start.distance_to(g.car().position)
	assert(distance>3)
	await capture("network-practice")
	g.action("phone")
	while n.busy:await process_frame
	assert(not n.practice and g.ui.page=="online" and g.checkpoints.writes==0)
	assert(n.snapshot.balance==wallet and n.fingerprint(vin)==n.signature)
	if fixture:
		n.purchase(fixture.listing)
		while n.busy:await process_frame
		assert(n.snapshot.balance==89600 and n.snapshot.materials==1)
		print("PASS isolated modified save, exact vehicle and part UUIDs, native alloy purchase")
		# Committed on the server, reply lost, client terminated: the record survives and resolves exactly once.
		var steel=func():return n.snapshot.get("resources",{}).get("steel",{}).get("qty",0)
		var before=steel.call()
		var body={"op":"buyResource","model":"steel","key":"6f1c2a9e-0b7d-4c4a-9d2e-%012d"%(Time.get_ticks_usec()%1000000000000)}
		var record=FileAccess.open(n.command_path(),FileAccess.WRITE)
		record.store_string(JSON.stringify(body))
		record.close()
		var raw=HTTPRequest.new()
		raw.process_mode=Node.PROCESS_MODE_ALWAYS
		root.add_child(raw)
		raw.request(n.endpoint+"/api/v1/action",PackedStringArray(["Content-Type: application/json","X-Outshift: 1","Authorization: Bearer "+n.token]),HTTPClient.METHOD_POST,JSON.stringify(body))
		await raw.request_completed
		raw.queue_free()
		n.leave()
		while n.busy:await process_frame
		g.ui.menu("online")
		n.login(n.endpoint,user,OS.get_environment("NETWORK_PASSWORD"))
		while n.busy or n.pending:
			await process_frame
			if not n.busy and n.pending:break
		assert(not n.pending and not FileAccess.file_exists(n.command_path()))
		assert(steel.call()==before+1)
		# Native workshop operations through the phone UI path: fabricate slide tires from dealer rubber.
		for i in 3:
			n.command({"op":"buyResource","model":"rubber"})
			while n.busy:await process_frame
		n.switch("Works")
		var tires=n.snapshot.assets.filter(func(a):return a.model=="slide").size()
		n.command({"op":"fabricate","model":"slide"})
		while n.busy:await process_frame
		assert(n.snapshot.assets.filter(func(a):return a.model=="slide").size()==tires+1 and not n.pending)
		await capture("network-works")
		print("PASS native lost-reply recovery after restart settled once, phone fabrication")
	n.leave()
	while n.busy:await process_frame
	assert(not n.token and g.ui.page=="title")
	print("NETWORK PASS close6 / ",distance," m / practice wallet and vehicle unchanged")
	await g.audio.shutdown()
	quit()
