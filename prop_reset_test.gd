extends SceneTree
# Move every original rigid prop, fracture a crate, and check two consecutive
# resets for duplicate actors, leftover impulses and deferred debris.

func _initialize():
	call_deferred("run")

func run():
	var district=preload("res://world.gd").new()
	root.add_child(district)
	var initial={}
	var kinds={}
	for body in district.get_children():
		if body is RigidBody3D:
			assert(body.has_meta("prop_kind"))
			kinds[body.get_meta("prop_kind")]=true
			var key=body.get_meta("stock") if body.has_meta("stock") else body
			initial[key]=body.transform
	assert(kinds.size()==8)
	assert(district.benches.size()>0)
	for pass_index in 2:
		for key in initial:
			var body=district.crates[key] if key is String else key
			body.sleeping=false
			body.position+=Vector3(1,5,1)
			body.rotation=Vector3(.4,.6,.1)
			body.linear_velocity=Vector3(9,1,1)
			body.angular_velocity=Vector3(1,-2,3)
		district.fracture(district.benches[0],district.crates["crate_9_2"])
		assert(not district.crates.has("crate_9_2"))
		assert(get_nodes_in_group("crate_debris").size()==7)
		await physics_frame
		district.reset_props()
		for key in initial:
			var body=district.crates[key] if key is String else key
			assert(body.transform.is_equal_approx(initial[key]),str(body.name," ",body.position))
			assert(body.linear_velocity.is_zero_approx() and body.angular_velocity.is_zero_approx())
			assert(body.sleeping)
		# Newly inserted crate shapes can settle the 5 mm ground clearance.
		for i in 100:await physics_frame
		assert(get_nodes_in_group("crate_debris").is_empty())
		for key in initial:
			var body=district.crates[key] if key is String else key
			assert(body.position.distance_to(initial[key].origin)<.025,str(body.name," ",body.position))
			assert(body.linear_velocity.length()<.05)
		assert(district.get_children().filter(func(n):return n is RigidBody3D).size()==initial.size())
	print("PROP RESET PASS | ",initial.size()," props, ",kinds.size()," kinds, 2 resets")
	quit()
