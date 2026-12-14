extends SceneTree

# The full game client enters the Harbor room from the phone path and meets another native process (room_test.gd role b).
func _initialize():call_deferred("run")

func capture(label):
	var folder=OS.get_environment("CAPTURE_DIR")
	if not folder or DisplayServer.get_name()=="headless":return
	DirAccess.make_dir_recursive_absolute(folder)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK)

func fail(why):
	printerr("ROOM VIEW FAIL ",why)
	quit(1)

func run():
	var g=preload("main.tscn").instantiate()
	root.add_child(g)
	var n=g.network
	n.endpoint=OS.get_environment("NETWORK_URL")
	n.room_url=OS.get_environment("ROOM_URL")
	g.ui.menu("online")
	n.request("login",{"name":OS.get_environment("ROOM_NAME"),"password":OS.get_environment("ROOM_PASSWORD"),"native":true})
	while n.busy:await process_frame
	if not n.token:return fail("login "+n.message)
	var car=""
	for a in n.snapshot.assets:
		if a.kind=="vehicle":car=a.id
	n.enter_room(car)
	while n.busy:await process_frame
	if not n.room_view:return fail("no room "+n.message)
	var other=OS.get_environment("ROOM_OTHER")
	var end=Time.get_ticks_msec()+20000
	while not n.room_view.ghosts.has(other) and Time.get_ticks_msec()<end:await process_frame
	if not n.room_view.ghosts.has(other):return fail("never saw "+other)
	# Walk the local mechanic; room_view sends the clamped position.
	for i in 10:
		g.pilot.position=Vector3(0.1*(i+1),.2,4)
		await create_timer(.15).timeout
	# Confirm the room accepted the final position before signalling.
	end=Time.get_ticks_msec()+5000
	while Time.get_ticks_msec()<end:
		var mine=n.room_view.room.find(n.room_view.room.me)
		if mine and absf(mine.x-1.)<.01:break
		g.pilot.position=Vector3(1.,.2,4)
		n.room_view.send_at=0.
		await create_timer(.2).timeout
	var confirmed=n.room_view.room.find(n.room_view.room.me)
	if not confirmed or absf(confirmed.x-1.)>.01:return fail("own position not accepted: "+str(confirmed)+" pilot "+str(g.pilot.position))
	n.room_view.room.emote("wave")
	end=Time.get_ticks_msec()+10000
	while Time.get_ticks_msec()<end and absf(n.room_view.ghosts[other].get_meta("target").x+1.)>.01:await process_frame
	if absf(n.room_view.ghosts[other].get_meta("target").x+1.)>.01:return fail("ghost did not move")
	for i in 30:await process_frame
	g.pilot.rotation.y=PI
	await capture("harbor-room")
	if g.checkpoints.writes!=0:return fail("room wrote a local save")
	print("ROOM VIEW PASS ghost ",other," at ",n.room_view.ghosts[other].position.x," label ",n.room_view.labels[other].text.replace("\n"," / "))
	# Stay until the other participant has finished its own checks and left.
	end=Time.get_ticks_msec()+15000
	while n.room_view.ghosts.has(other) and Time.get_ticks_msec()<end:await process_frame
	# Walk to the Service station: the prompt changes and use opens the Works panel online.
	g.pilot.position=Vector3(g.world.STATIONS.Service.x,.2,g.world.STATIONS.Service.y)
	await create_timer(.2).timeout
	if not "Press and fabrication" in g.prompt():return fail("station prompt "+g.prompt())
	g.action("use")
	if n.practice or n.room_view or n.tab!="Works" or g.ui.page!="online":return fail("station did not open Works")
	print("ROOM STATION PASS Service -> ",n.tab)
	await create_timer(.3).timeout
	quit()
