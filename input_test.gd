extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=preload("main.tscn").instantiate()
	root.add_child(g)
	g.ui.menu("")
	g.state.touch=true
	g.ui.update()
	await process_frame
	var stick=InputEventScreenTouch.new()
	stick.pressed=true
	stick.position=Vector2(150,520)
	g._input(stick)
	var drag=InputEventScreenDrag.new()
	drag.position=Vector2(210,520)
	g._input(drag)
	var gas=InputEventScreenTouch.new()
	gas.pressed=true
	gas.index=1
	gas.position=g.ui.pedals.Gas.global_position+Vector2(40,40)
	g._input(gas)
	assert(g.pad.motion(true).is_equal_approx(Vector2(.8,-1)))
	gas.pressed=false
	g._input(gas)
	stick.pressed=false
	g._input(stick)
	assert(g.pad.motion(true)==Vector2.ZERO)
	print("MULTITOUCH PASS")
	quit()
