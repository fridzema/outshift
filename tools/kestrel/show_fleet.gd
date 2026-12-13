extends SceneTree
# Standalone asset inspection rig for artists. No game session or saves.
func _initialize():call_deferred("run")

func run():
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-47,132,0)
	sun.light_energy=1.65
	sun.shadow_enabled=true
	root.add_child(sun)
	var cam=Camera3D.new()
	cam.environment=Environment.new()
	var env=cam.environment
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("678499")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("dce6f3")
	env.ambient_light_energy=.75
	cam.fov=39.
	root.add_child(cam)
	var floor_mesh=MeshInstance3D.new()
	floor_mesh.mesh=PlaneMesh.new()
	floor_mesh.mesh.size=Vector2(200,200)
	floor_mesh.material_override=StandardMaterial3D.new()
	floor_mesh.material_override.albedo_color=Color("3e4655")
	root.add_child(floor_mesh)
	var floor_body=StaticBody3D.new()
	var collision=CollisionShape3D.new()
	collision.shape=WorldBoundaryShape3D.new()
	floor_body.add_child(collision)
	root.add_child(floor_body)
	for k in 3:
		var c=preload("res://car.gd").new()
		c.kind=k
		c.wet=false
		c.position=Vector3(0,.82,0)
		root.add_child(c)
		for frame in 36:await physics_frame
		assert(c.view.wheels.size()==4)
		for p in c.view.wheels:
			assert(p.get_child_count()==2 and p.get_child(0).get_child_count()==2)
		for name in ["front","rear","side"]:
			var v=Vector3(3.35,1.4,-3.93) if name=="front" else Vector3(-3.65,2.1,3.8) if name=="rear" else Vector3(5,1.1,.2)
			cam.position=v*c.spec.length/4.55
			cam.look_at(Vector3(0,c.spec.height+.085,0))
			for frame in 2:await process_frame
			await RenderingServer.frame_post_draw
			var out="res://.godot/%s-%s.png"%[["vela","kestrel","atlas"][k],name]
			assert(root.get_texture().get_image().save_png(out)==OK)
		c.queue_free()
		await process_frame
	print("FLEET INSPECTION PASS")
	quit()
