extends SceneTree

const SLOT="user://dispatch-test.json"
func _initialize():call_deferred("run")

func run():
	var g=preload("main.tscn").instantiate()
	root.add_child(g)
	g.ui.menu("")
	for i in 60:await physics_frame
	var jobs=g.life.jobs
	assert(not jobs.accept("breaker",g.state.bag))
	g.interact()
	assert(g.life.craft("ECU"))
	g.interact()
	g.action("shop")
	g.ui.menu("deliveries")
	g.dispatch("breaker")
	assert(jobs.active=="breaker" and not g.ui.page)
	g.action("race")
	assert(g.life.gate==-1)
	assert(g.save_game(SLOT))
	jobs.cancel()
	assert(g.life.read_save(SLOT))
	g.restore()
	assert(jobs.active=="breaker" and g.state.bag.ECU==1)
	var c=g.car()
	var target=Vector2(0,-68)
	for i in 3300:
		await physics_frame
		if i%10:continue
		if not jobs.active:break
		if g.flat().distance_to(target)<8:target=g.goal()
		var diff=target-g.flat()
		var local=c.basis.inverse()*Vector3(diff.x,0,diff.y)
		var heading=atan2(local.x,-local.z)
		var speed=c.linear_velocity.length()
		var parking=diff.length()<4 and target==g.goal()
		var limit=minf(11.,diff.length()*.6)
		if abs(heading)>.5:limit=minf(5.,limit)
		g.pad.stick.x=clampf(heading*1.6+c.angular_velocity.y*.23,-1,1)
		g.pad.holds.Gas=not parking and speed<limit
		g.pad.holds.Rev=not parking and speed>limit+1.
		g.pad.holds.Slide=parking
		if i%300==0:print("Approach ",g.flat()," v ",speed)
	assert(jobs.completed==1 and not g.state.bag.has("ECU"))
	assert(g.state.cash==475 and g.state.xp.Driving>=40)
	print("Stopped ",g.flat()," cash ",g.state.cash)
	assert(g.life.trade("Detail",true))
	assert(jobs.accept("valet",g.state.bag))
	var point=g.goal()
	var cash=g.state.cash
	assert(not jobs.tick(2,point,8,7,g.life))
	assert(not jobs.tick(1,point,0,0,g.life))
	assert(not jobs.tick(1,Vector2.ZERO,0,0,g.life))
	assert(not jobs.tick(1,point,0,0,g.life))
	assert(jobs.tick(.6,point,0,0,g.life))
	assert(g.state.cash==cash+75 and jobs.completed==2)
	assert(not jobs.tick(3,point,0,0,g.life))
	print("DELIVERY PASS")
	g.close_game()
