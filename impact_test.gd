extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=preload("main.tscn").instantiate()
	root.add_child(g)
	g.ui.menu("")
	g.pad.stick=Vector2(1,0)
	for i in 55:await physics_frame
	assert(g.pilot.position.x>1.)
	g.pad.stick=Vector2.ZERO
	g.seat(1)
	var c=g.car()
	c.position=Vector3(9,.85,-14)
	c.rotation.y=PI
	var id="crate_9_2"
	assert(g.world.crates.has(id))
	for i in 390:
		await physics_frame
		g.pad.holds.Gas=i>60
		if id in g.state.opened:
			print("Crate hit at ",c.position," speed ",c.linear_velocity.length()," loot ",g.drops.back().get_meta("key"))
			print("IMPACT PASS")
			quit()
			return
	print("missed ",c.position)
	quit(1)
