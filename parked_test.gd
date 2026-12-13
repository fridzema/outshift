extends SceneTree

# Compare the same parked cars with a driver at the controls and without.
# Times are wall clock for the whole headless process, not GPU frame times.
const CAR=preload("car.gd")
const INTERVAL=500
var cars=[]
var floor_body:StaticBody3D

func _initialize():
	call_deferred("run")

func block(body:PhysicsBody3D,size:Vector3,at:Vector3):
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	body.position=at
	body.add_child(shape)
	root.add_child(body)

func ticks(n:int):
	for i in n:await physics_frame

func run():
	var baseline=OS.get_cmdline_user_args().has("baseline")
	floor_body=StaticBody3D.new()
	block(floor_body,Vector3(120,1,100),Vector3(0,-.5,0))
	for model in 3:
		var c=CAR.new()
		c.kind=model
		root.add_child(c)
		c.park(Vector3((model-1)*25.,.85,0.),0.)
		cars.append(c)
	for occupied in [true,false]:
		if not baseline:
			for c in cars:c.occupied=occupied
		await ticks(300)
		var timings=[]
		for trial in 3:
			var start=Time.get_ticks_usec()
			await ticks(INTERVAL)
			timings.append((Time.get_ticks_usec()-start)/float(INTERVAL))
		timings.sort()
		var enabled=0
		for c in cars:
			for ray in c.rays:enabled+=int(ray.enabled)
			if not baseline:assert(c.sleeping!=occupied)
		print("Three cars occupied ",occupied," median us/tick ",timings[1]," trials ",timings," active rays ",enabled)
		if baseline:
			quit()
			return
		assert(enabled==(12 if occupied else 0))
	var player=cars[0]
	player.occupied=true
	assert(not player.sleeping and player.rays[0].enabled)
	player.handbrake=false
	player.throttle=1.
	await ticks(100)
	assert(player.linear_velocity.length()>2.)
	var towed=cars[1]
	towed.park(Vector3(0.,2.,-8.),.25)
	assert(not towed.sleeping and towed.rays[0].enabled)
	await ticks(300)
	assert(towed.sleeping and absf(towed.position.y-towed.spec.height)<.03)
	var target=cars[2]
	var striker=RigidBody3D.new()
	striker.mass=1800.
	striker.linear_velocity=Vector3.RIGHT*15.
	block(striker,Vector3.ONE,Vector3(20.,.75,0.))
	await ticks(30)
	assert(not target.sleeping and target.rays[0].enabled)
	assert(target.position.x>25.1 and target.condition[5]<100.)
	print("Impact wake displacement ",target.position.x-25.," body ",target.condition[5])
	floor_body.queue_free()
	await ticks(40)
	assert(not towed.sleeping and towed.linear_velocity.y< -1.)
	print("PARKED PASS")
	quit()
