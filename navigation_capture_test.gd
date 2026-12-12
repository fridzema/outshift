extends SceneTree
var game
func _initialize():call_deferred("run")

func capture(name):
	for i in 10:await process_frame
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	var err=image.save_png("res://artifacts/"+name+".png")
	assert(err==OK)
	print(name," FPS ",Engine.get_frames_per_second()," draw calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func run():
	game=preload("main.tscn").instantiate()
	root.add_child(game)
	game.ui.menu("")
	for i in 5:await process_frame
	game.interact()
	game.interact()
	game.navigate("crew")
	game.action("map")
	await capture("district")
	game.action("map")
	game.life.trade("Detail",true)
	game.dispatch("valet")
	game.car().park(Vector3(29,.65,-16),-PI/2.)
	game.zoom=1.6
	game.camera(1.,true)
	await capture("approach")
	game.car().park(Vector3(45,.65,-34),0.)
	game.zoom=1.98
	game.camera(1.,true)
	await capture("fuel")
	game.life.jobs.cancel()
	game.state.night=false
	game.settings()
	game.navigate("crew")
	game.car().park(Vector3(107,.65,29),-PI/2.)
	game.zoom=1.55
	game.camera(1.,true)
	await capture("crew")
	game.state.night=true
	game.settings()
	game.car().park(Vector3(129,.65,14),0.)
	game.zoom=2.
	game.camera(1.,true)
	await capture("arena")
	game.close_game()
