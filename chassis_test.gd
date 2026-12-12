extends SceneTree

var cars=[]
var yaw=0.
var travel=0.
var roll=0.
var settled=false
var stops=[0.,0.]

func slab(at:Vector3,size:Vector3,gravel=false):
	var body=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	body.position=at
	body.add_child(shape)
	if gravel:body.add_to_group("gravel")
	root.add_child(body)

func _initialize():call_deferred("run")

func run():
	slab(Vector3(-25,-.5,0),Vector3(50,1,240),true)
	slab(Vector3(75,-.5,0),Vector3(150,1,240))
	slab(Vector3(80.85,.04,-14),Vector3(1.,.08,7))
	for x in [0,40,80]:
		var car=preload("car.gd").new()
		car.kind=1
		car.position=Vector3(x,.85,0.)
		root.add_child(car)
		cars.append(car)
	for i in 100:await physics_frame
	for c in cars:
		c.linear_velocity=Vector3(0,0,-20)
		c.previous=c.linear_velocity
		c.spin.fill(20./c.spec.radius)
		c.gear=2
		c.throttle=0. if c==cars[2] else -1.
	for tick in 450:
		await physics_frame
		var split=cars[0]
		var curb=cars[2]
		for i in 2:
			if not stops[i] and cars[i].linear_velocity.length()<.5:
				stops[i]=-cars[i].position.z
				cars[i].throttle=0.
		yaw=maxf(yaw,absf(split.rotation.y))
		travel=maxf(travel,absf(curb.telemetry[1].travel-curb.telemetry[0].travel))
		roll=maxf(roll,absf(curb.rotation.z))
		if tick==150:
			settled=absf(curb.rotation.z)<.02 and curb.telemetry.all(func(w):return w.load_n>0)
	print("split and wet stops m ",stops," peak split yaw deg ",rad_to_deg(yaw))
	print("80 mm strip peak axle delta m ",travel," roll deg ",rad_to_deg(roll)," settled ",settled)
	assert(stops[1]>20. and stops[0]>stops[1] and stops[0]<36.)
	assert(yaw<deg_to_rad(6.))
	assert(travel>.06 and roll>.005 and roll<.2 and settled)
	print("CHASSIS PASS")
	quit()
