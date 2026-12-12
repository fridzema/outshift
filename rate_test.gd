extends SceneTree
# Controlled rate experiment. Match --fixed-fps to the argument after --.
var hz:int
var frame=0
var cars=[]
var start=0

func _initialize():
	hz=int(OS.get_cmdline_user_args()[0])
	assert(hz in [60,100,120])
	Engine.physics_ticks_per_second=hz
	var ground=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(500,1,500)
	shape.position.y=-.5
	ground.add_child(shape)
	root.add_child(ground)
	for i in 2:
		var c=preload("car.gd").new()
		c.kind=1
		c.position=Vector3(i*90,.85,0.)
		root.add_child(c)
		cars.append(c)

func _physics_process(dt):
	frame+=1
	var c=cars[0]
	var b=cars[1]
	if frame==hz:
		assert(is_equal_approx(dt,1./hz))
		start=Time.get_ticks_usec()
		c.throttle=1.
		b.linear_velocity=Vector3(0,0,-20)
		b.previous=b.linear_velocity
		b.spin.fill(20./b.spec.radius)
		b.gear=2
		b.throttle=-1.
	if frame>hz and b.throttle<0 and b.linear_velocity.length()<.5:
		print(hz," Hz wet stop to <0.5 m/s ",-b.position.z," m")
		b.throttle=0.
	if frame==5*hz:
		print(hz," Hz four seconds ",-c.linear_velocity.z," m/s  elapsed_us ",Time.get_ticks_usec()-start)
		assert(b.throttle==0. and c.linear_velocity.z< -10.)
		quit()
	return false
