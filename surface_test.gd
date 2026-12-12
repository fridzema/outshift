extends SceneTree

const Surface = preload("res://surface.gd")
var cars := []
var frame := 0
var failed := false

func check(ok: bool, label: String):
	if !ok:
		failed = true
		push_error(label)

func _initialize():
	for x in [-79.,-11.]:
		check(is_equal_approx(Surface.gravel_at(Vector3(x,0,-61)),.5),"half-grip blend at yard edge")
	check(Surface.gravel_at(Vector3(-45,0,-26))==0.,"outside driveway")
	check(Surface.gravel_at(Vector3(-45,0,-28))==1.,"inside driveway")
	check(Surface.crossing_at(Vector3(3,0,-8))==1.,"stripe")
	check(Surface.crossing_at(Vector3(3.5,0,-8))==0.,"gap")
	check(Surface.crossing_at(Vector3(-98,0,74))==1.,"rotated stripe")
	check(Surface.friction(true,0,1)<Surface.friction(true,0,0),"wet paint")
	var floor_body := StaticBody3D.new()
	floor_body.add_to_group("pavement")
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(300,1,300)
	shape.position.y = -.5
	floor_body.add_child(shape)
	root.add_child(floor_body)
	for x in [-45.,-30.,40.,-11.]:
		var car = preload("res://car.gd").new()
		car.wet = x==-30.
		car.position = Vector3(x,.85,-50.)
		root.add_child(car)
		cars.append(car)

func _physics_process(_dt):
	frame += 1
	if frame==100:
		check(cars[3].loose[0]==1. and cars[3].loose[1]==0.,"split contact")
		for i in 3: cars[i].throttle = 1.
	if frame==320:
		var soil = cars[0]
		var mud = cars[1]
		var road = cars[2]
		print("Vela m/s on road, gravel and wet soil ",road.linear_velocity.length()," ",soil.linear_velocity.length()," ",mud.linear_velocity.length())
		check(road.linear_velocity.length()>soil.linear_velocity.length()+1.,"traction")
		check(soil.linear_velocity.length()>mud.linear_velocity.length(),"mud")
		check(soil.dirt>road.dirt,"dust accumulation")
		check(soil.dust[0].emitting and soil.dust[1].emitting,"dust")
		check(!mud.dust[0].emitting and !road.dust[0].emitting,"no dust away from dry gravel")
		print("FAIL" if failed else "PASS surface")
		quit(1 if failed else 0)
	return false
