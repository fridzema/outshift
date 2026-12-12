extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.ui.menu("")
	for i in 6:await process_frame
	g.action("use")
	g.action("use")
	assert(g.car().kind==1)
	assert(g.checkpoints.path=="")
	g.action("shop")
	g.fit_tires("slide")
	g.camera(1.,true)
	for i in 7:await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OS.get_environment("EVIDENCE")+"/rack.png")==OK)
	g.ui.menu("")
	g.action("debug")
	g.pad.holds.Gas=true
	for i in 13:await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OS.get_environment("EVIDENCE")+"/telemetry.png")==OK)
	print("PACK INSPECTION PASS ",g.state.cash," ",g.car().compound," ",g.car().linear_velocity.length())
	g.close_game()
