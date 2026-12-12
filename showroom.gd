extends SceneTree

func _initialize():
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(.48,.57,.64)
	root.add_child(env)
	var sun = DirectionalLight3D.new()
	sun.rotation = Vector3(-1.,1.,0.)
	sun.shadow_enabled = true
	root.add_child(sun)
	var floor_body = StaticBody3D.new()
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1000,1,1000)
	shape.position.y = -.5
	floor_body.add_child(shape)
	root.add_child(floor_body)
	var plane = MeshInstance3D.new()
	plane.mesh = PlaneMesh.new()
	plane.mesh.size = Vector2(30,30)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(.3,.3,.3)
	plane.material_override = mat
	root.add_child(plane)
	var cam = Camera3D.new()
	root.add_child(cam)
	cam.fov = 34.
	cam.position = Vector3(-6,7,-9)
	cam.look_at_from_position(cam.position,Vector3(0,.68,0))
	for k in 3:
		var car = preload("car.gd").new()
		car.kind = k
		car.position = Vector3(3.35*(1-k),.85,0.)
		root.add_child(car)
	call_deferred("capture")

func capture():
	for f in 7: await process_frame
	root.get_texture().get_image().save_png("res://artifacts/lineup.png")
	quit()
