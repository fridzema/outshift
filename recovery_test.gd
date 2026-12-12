extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var g=preload("main.tscn").instantiate()
	root.add_child(g)
	g.ui.menu("")
	g.seat(1)
	var c=g.car()
	# Another car is parked in the coupe's usual tow bay.
	g.cars[0].position=Vector3(0,.85,-6)
	for i in 80:await physics_frame
	c.gear=-1
	c.spin.fill(-35.)
	c.rpm=4500.
	c.angle=.45
	c.previous=Vector3(0,0,18)
	c.impact=12.
	g.life.gate=2
	g.life.chain=40.
	var health=c.condition.duplicate()
	g.action("tow")
	print("recovery ",c.position," gear ",c.gear," spin ",c.spin)
	assert(abs(c.position.x-g.cars[0].position.x)>2.1)
	assert(c.gear==1 and c.spin.max()==0. and c.spin.min()==0.)
	assert(c.angle==0. and c.impact==0. and c.previous==Vector3.ZERO)
	assert(g.life.gate==-1 and g.life.chain==0.)
	for i in 100:await physics_frame
	assert(g.near_shop() and c.linear_velocity.length()<.5)
	assert(c.condition==health)
	# A failed tow must leave both the car and the active race alone.
	c.park(Vector3(0,.6,-16),0.)
	for z in [-6,0]:
		for x in [-4,0,4]:
			g.drop("Bolt",Vector3(x,.3,z))
	for i in 10:await physics_frame
	var before=c.position
	g.life.gate=1
	g.action("tow")
	assert(c.position==before and g.life.gate==1)
	assert(g.notice.contains("occupied"))
	print("RECOVERY PASS")
	quit()
