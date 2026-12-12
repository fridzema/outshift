extends SceneTree
func _initialize():call_deferred("run")
func run():
	var g=preload("main.tscn").instantiate()
	root.add_child(g)
	g.ui.menu("")
	g.seat(1)
	var c=g.car()
	c.position=Vector3(128,.85,57)
	var peak=0.
	var points=0.
	for i in 720:
		await physics_frame
		g.pad.holds.Gas=i>60 and i<370
		g.pad.stick.x=.75 if i>265 and i<365 else 0.
		g.pad.holds.Slide=i>295 and i<340
		peak=maxf(peak,c.slip)
		points=maxf(points,g.life.chain)
		if i%100==0:print(i," ",g.flat()," v ",c.linear_velocity.length()," slip ",c.slip," chain ",g.life.chain)
	print("peak ",peak," points ",points," cash ",g.state.cash)
	if g.state.cash>320:print("DRIFT PASS")
	quit(int(g.state.cash<=320))
