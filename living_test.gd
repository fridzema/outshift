extends SceneTree

# Use a dedicated test account after the three-driver restoration scenario.
func _initialize():call_deferred("run")

func capture(label):
	var folder=OS.get_environment("CAPTURE_DIR")
	if not folder or DisplayServer.get_name()=="headless":return
	DirAccess.make_dir_recursive_absolute(folder)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK)

# Separate authenticated device. No access to local driver state.
func send(client:HTTPRequest,route:String,body:Dictionary,token:String=""):
	var headers=PackedStringArray(["Content-Type: application/json","X-Outshift: 1"])
	if token:headers.append("Authorization: Bearer "+token)
	if route=="action":
		var h=Crypto.new().generate_random_bytes(16).hex_encode()
		body.key="%s-%s-4%s-a%s-%s"%[h.left(8),h.substr(8,4),h.substr(13,3),h.substr(17,3),h.right(12)]
	var err=client.request("http://127.0.0.1:4177/api/v1/"+route,headers,HTTPClient.METHOD_POST,JSON.stringify(body))
	if err!=OK:
		quit(1)
		return {}
	var response=await client.request_completed
	if response[0]!=HTTPRequest.RESULT_SUCCESS or response[1]!=200:
		printerr("Second device failed ",route," ",response[1])
		quit(1)
		return {}
	return JSON.parse_string(response[3].get_string_from_utf8())

func run():
	var g=preload("main.tscn").instantiate()
	root.add_child(g)
	var n=g.network
	g.ui.menu("online")
	var user=OS.get_environment("NETWORK_NAME")
	n.login(n.endpoint,user,OS.get_environment("NETWORK_PASSWORD"))
	while n.busy:await process_frame
	if not n.token or n.snapshot.name!=user:
		printerr("NETWORK login failed: ",n.message)
		quit(1)
		return
	var vin=OS.get_environment("NETWORK_VIN")
	var restored=n.snapshot.assets.any(func(a):return a.id==vin and a.model=="kestrel" and a.hp==92 and not a.listed)
	var fitted=n.snapshot.assets.any(func(a):return a.model=="close6" and a.vehicle==vin)
	if not restored or not fitted:
		printerr("Restored Kestrel or Rally 6 not found")
		quit(1)
		return
	n.switch("Works")
	await capture("living-works")
	n.switch("Fleet")
	await capture("living-fleet")
	var wallet=n.snapshot.balance
	n.drive(vin)
	while n.busy:await process_frame
	assert(n.practice and n.selected==vin and g.car().gearing==1.18 and g.car().condition[5]==92)
	assert(not g.checkpoints.active and not g.save_game("user://never-write-practice.json"))
	g.action("save")
	g.action("race")
	assert(g.life.gate<0)
	var start=g.car().position
	g.pad.holds.Gas=true
	for i in 200:await physics_frame
	var distance=start.distance_to(g.car().position)
	assert(distance>3)
	await capture("living-practice")
	var client=HTTPRequest.new()
	client.process_mode=Node.PROCESS_MODE_ALWAYS
	client.timeout=8
	client.max_redirects=0
	root.add_child(client)
	var second=await send(client,"login",{"name":user,"password":OS.get_environment("NETWORK_PASSWORD"),"native":true})
	var listed=await send(client,"action",{"op":"list","asset":vin,"price":86000},second.token)
	var listing=listed.listings.filter(func(l):return l.asset==vin)[0]
	while n.busy:await process_frame
	if n.practice:n.request("state")
	while n.busy:await process_frame
	var stopped=not n.practice and n.fingerprint(vin)=="" and g.ui.page=="online"
	await send(client,"action",{"op":"cancel","listing":listing.id},second.token)
	await send(client,"logout",{},second.token)
	client.queue_free()
	if not stopped:
		printerr("Reserved chassis did not interrupt practice")
		quit(1)
		return
	print("PASS second device reservation invalidated practice and listing cancelled")
	n.request("state")
	while n.busy:await process_frame
	assert(not n.practice and g.ui.page=="online" and g.checkpoints.writes==0)
	assert(n.snapshot.balance==wallet and n.fingerprint(vin)==n.signature)
	n.leave()
	while n.busy:await process_frame
	assert(not n.token and g.ui.page=="title")
	print("LIVING PASS restored Kestrel close6 / ",distance," m / practice wallet and vehicle unchanged")
	await g.audio.shutdown()
	quit()
