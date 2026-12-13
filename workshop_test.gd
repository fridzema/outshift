extends SceneTree

# The outside service desk used to obstruct this route. Move the character
# and a pickup through the actual shutter, with the district colliders enabled.
func _initialize():
	call_deferred("run")

func run():
	var district=preload("world.gd").new()
	root.add_child(district)
	var pilot=preload("pilot.gd").new()
	pilot.position=Vector3(0,.15,4)
	root.add_child(pilot)
	for i in 410:
		await physics_frame
		pilot.walk(Vector3.BACK*3.,.01)
	assert(district.under_cover(pilot.position))
	assert(pilot.position.z>15.8)
	for i in 90:
		await physics_frame
		pilot.walk(Vector3.RIGHT*3.,.01)
	assert(Vector2(pilot.position.x,pilot.position.z).distance_to(district.INDOOR.Inspect)<.6)
	var query=PhysicsRayQueryParameters3D.new()
	for spot in district.INDOOR.values():
		query.from=Vector3(spot.x,2.,spot.y)
		query.to=query.from-Vector3.UP*2.2
		query.exclude=[pilot.get_rid()]
		var hit=pilot.get_world_3d().direct_space_state.intersect_ray(query)
		assert(hit.collider.is_in_group("pavement"))
	for i in 350:
		await physics_frame
		pilot.walk(Vector3.BACK*3.,.01)
	assert(pilot.position.z>23. and pilot.position.z<24.6)
	var car=preload("car.gd").new()
	car.kind=2
	car.position=Vector3(0,.85,3)
	car.rotation.y=PI
	root.add_child(car)
	for i in 90:await physics_frame
	for i in 350:
		await physics_frame
		if car.position.z>15.:break
		car.throttle=.6
	assert(car.position.z>15. and absf(car.position.x)<.12 and car.condition[5]==100.)
	car.park(Vector3(0,.85,16),PI)
	district.traffic_center=car.position
	var camera=Camera3D.new()
	root.add_child(camera)
	camera.position=Vector3(8,15,7)
	camera.look_at(Vector3(0,0,17))
	for i in 4:await process_frame
	assert(not district.blocks[0][0].visible)
	for node in [district,pilot,car,camera]:node.queue_free()
	await process_frame
	await process_frame
	var g=preload("main.tscn").instantiate()
	root.add_child(g)
	assert(g.checkpoints.prefix.is_empty())
	g.ui.menu("")
	g.cars[1].park(Vector3(0,.68,16),PI)
	var pages={"Inspect":"build","Tires":"tires","Parts":"pack","Repair":"shop","Detail":"wash"}
	for key in g.world.INDOOR:
		var p:Vector2=g.world.INDOOR[key]
		g.pilot.position=Vector3(p.x,.17,p.y)
		for i in 12:await physics_frame
		for pressed in [true,false]:
			var event=InputEventKey.new()
			event.keycode=KEY_E
			event.pressed=pressed
			Input.parse_input_event(event)
			Input.flush_buffered_events()
		assert(g.ui.page==pages[key])
		if key!="Parts":assert(g.selected()==g.cars[1])
		g.ui.menu("")
	print("WORKSHOP PASS | walked to inspection and rear bench, opened five stations using E, Atlas crossed threshold without damage")
	quit()
