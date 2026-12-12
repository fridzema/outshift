extends SceneTree
var game
func _initialize():call_deferred("run")

func capture(name):
	for i in 8:await process_frame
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
	game.life.craft("ECU")
	game.interact()
	game.action("shop")
	game.ui.menu("deliveries")
	await capture("dispatch")
	game.dispatch("breaker")
	game.car().park(Vector3(-26,.65,-42),0.)
	game.zoom=1.6
	game.camera(1.,true)
	await capture("salvage")
	game.state.night=false
	game.settings()
	game.car().park(Vector3(-23,.65,-62),0.)
	game.camera(1.,true)
	await capture("yard")
	game.close_game()
