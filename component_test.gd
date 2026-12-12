extends SceneTree

func _initialize():call_deferred("run")

func run():
	var g=preload("main.tscn").instantiate()
	root.add_child(g)
	g.ui.menu("")
	assert(g.checkpoints.path=="")
	g.checkpoints.path="user://component-test.json"
	for i in 60:await physics_frame
	for station in g.world.STATIONS:
		var p=g.world.STATIONS[station]
		g.pilot.position=Vector3(p.x,.2,p.y)
		g.action("use")
		assert(g.ui.page=={"Inventory":"pack","Service":"shop","Wash":"wash"}[station])
		g.ui.menu("")
	g.seat(1)
	var c=g.car()
	c.condition[3]=62.
	g.fit_tires("slide")
	assert(g.state.cash==250 and c.grip_rear==.83 and c.grip_front==1.04)
	assert(g.state.tires.kestrel.rack.road==62.)
	assert(not g.TireShop.swap(g.state,c,"slide") and not g.life.service(c,1))
	c.condition[3]=75.
	g.fit_tires("sport")
	assert(g.state.cash==165 and c.grip_rear==1.16)
	assert(g.checkpoints.available())
	g.state.cash=0
	g.action("resume_auto")
	assert(g.state.cash==165 and c.compound=="sport")
	g.fit_tires("road")
	assert(c.condition[3]==62. and g.state.cash==165)
	g.fit_tires("slide")
	assert(c.condition[3]==75. and g.state.cash==165)
	assert(not g.TireShop.valid({"kestrel":{"mounted":"slide","rack":{"slide":100}}}))
	g.ui.menu("")
	g.checkpoints.suspend(g)
	assert(g.ui.page=="pause")
	g.action("resume_auto")
	assert(g.state.cash==165 and c.compound=="slide" and c.condition[3]==75.)
	c.condition.fill(100.)
	c.damage(10.,1.,0.)
	var front=c.condition.duplicate()
	c.condition.fill(100.)
	c.damage(10.,0.,1.)
	assert(front[0]<c.condition[0] and front[3]>c.condition[3])
	c.condition[0]=0.
	g.debug=true
	g.pad.holds.Gas=true
	for i in 100:await physics_frame
	assert(c.linear_velocity.length()<.2 and c.telemetry[2].load_n>0)
	assert(g.life.service(c,10))
	for i in 100:await physics_frame
	assert(c.linear_velocity.length()>2. and c.telemetry[2].torque>0)
	c.park(Vector3(0,20,0),0.)
	for i in 12:await physics_frame
	assert(c.telemetry[2].load_n==0 and c.spin[2]>5. and absf(c.spin[0])<.1)
	g.pad.holds.Gas=false
	g.pad.holds.Slide=true
	for i in 10:await physics_frame
	assert(c.spin[2]==0. and c.telemetry[2].brake>0)
	print("COMPONENT PASS")
	quit()
