extends SceneTree
# Standalone district generation, parking regression, and render check.
func _initialize():
	call_deferred("capture")

func capture():
	var w=preload("world.gd").new()
	root.add_child(w)
	var env=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color(.44,.55,.67)
	root.add_child(env)
	var cam=Camera3D.new()
	root.add_child(cam)
	cam.fov=39.
	cam.position=Vector3(11,20,10)
	cam.look_at(Vector3.ZERO)
	var cars=[]
	for k in 3:
		var car=preload("car.gd").new()
		car.kind=k
		car.position=Vector3((k-1)*4,.85,0.)
		car.handbrake=true
		root.add_child(car)
		cars.append(car)
	for i in 150:await physics_frame
	for k in 3:
		if cars[k].position.distance_to(Vector3((k-1)*4,.85,0.))>.5:
			printerr("Parking regression: ",cars[k].position)
			quit(1)
			return
	# Moving the view alone must not disable nearby traffic collisions.
	var active=w.traffic.filter(func(n):return n.body.visible)
	assert(not active.is_empty())
	cam.position.x+=500
	for i in 12:await physics_frame
	assert(active.any(func(n):return n.body.collision_layer!=0))
	cam.position.x-=500
	await process_frame
	print("District parking test passed. ",w.blocks.size()," occlusion volumes, ",w.traffic.size()," NPCs, ",w.lamps.size()," lights")
	if DisplayServer.get_name()!="headless":
		root.get_texture().get_image().save_png("res://.godot/district.png")
	quit()
