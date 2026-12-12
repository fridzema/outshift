extends SceneTree

func _initialize():call_deferred("run")

func run():
	var g=preload("main.tscn").instantiate()
	root.add_child(g)
	g.ui.menu("")
	for i in 60:await physics_frame
	var nav=g.nav
	var jobs=g.life.jobs
	for key in nav.STOPS:
		var points=nav.path(Vector2.ZERO,key)
		print(key," ",points)
		assert(points[-1]==nav.STOPS[key].point)
	assert(nav.path(Vector2(0,74),"home").size()>=3)
	assert(nav.path(Vector2.ZERO,"crew").size()==4)
	g.action("map")
	assert(g.ui.page=="map" and paused)
	g.navigate("crew")
	assert(not paused and nav.current=="crew")
	assert(nav.cue(g.flat()).begins_with("RIGHT"))
	nav.refresh(Vector2(90,74),jobs,-1)
	assert(nav.route[0]==Vector2(90,29))
	assert(nav.refresh(Vector2(113,28),jobs,-1)=="Drift Crew")
	assert(not nav.selected)
	for key in ["valet","crew","breaker"]:
		if jobs.completed:
			g.action("tow")
			for i in 65:await physics_frame
			assert(g.car().basis.y.y>.99)
		else:
			g.interact()
			g.interact()
		var item=jobs.ORDERS[key].item
		assert(g.life.trade(item,true))
		var cash=g.state.cash
		g.dispatch(key)
		var c=g.car()
		var last=Vector2.INF
		for i in 3300:
			await physics_frame
			if i%10:continue
			if not jobs.active:break
			var target=nav.route[0]
			if last!=target:
				print("  ",g.flat()," -> ",target," ",nav.cue(g.flat()))
				last=target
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
		g.pad.release_touch()
		print("End ",key," ",g.flat()," paid ",g.state.cash-cash)
		assert(not jobs.active and g.state.cash-cash==jobs.ORDERS[key].pay+30)
		assert(not g.state.bag.has(item))
	assert(jobs.completed==3)
	print("NAVIGATION PASS")
	g.close_game()
