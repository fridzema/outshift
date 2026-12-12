extends SceneTree
var cars = []
var frame = 0
var failed := false
var prior_gear = [1,1,1]
var reversed = [false,false,false]

func expect(ok: bool, message: String):
	if !ok:
		push_error(message)
		failed = true

func _initialize():
	var floor_body = StaticBody3D.new()
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1000,1,1000)
	shape.position.y = -.5
	floor_body.add_child(shape)
	root.add_child(floor_body)
	var wall = CollisionShape3D.new()
	wall.shape = BoxShape3D.new()
	wall.shape.size = Vector3(30,4,1)
	wall.position = Vector3(-200,1,-38)
	floor_body.add_child(wall)
	for k in range(-1,3):
		var car = preload("car.gd").new()
		car.kind = maxi(k,0)
		car.position = Vector3(200*k,.85,0)
		root.add_child(car)
		cars.append(car)

func _physics_process(_dt):
	frame += 1
	for car in cars:
		if frame==100: expect(abs(car.position.y-car.spec.height)<.03,"ride height")
		if car==cars[0]:
			car.throttle = 1. if frame>=100 and frame<550 else 0.
			if frame==580:
				print("wall hit ",car.impact," body ",car.condition[5])
				expect(car.impact>8 and car.condition[5]<85,"wall damage")
			continue
		if prior_gear[car.kind]>0 and car.gear<0:
			expect(car.linear_velocity.length()<1.5,"reverse engaged during slide")
			reversed[car.kind]=true
		prior_gear[car.kind]=car.gear
		if frame==500: expect(car.linear_velocity.length()>14 and car.gear>1,"acceleration + gear")
		if frame==700:
			expect(car.position.x>200*car.kind+2 and car.slip>14,"turn + slide")
			expect(cars[2].slip>cars[1].slip+10,"RWD response")
		if frame==830: expect(car.linear_velocity.length()<16,"deceleration")
		if frame%100==0: print(frame,' ',car.kind,' ',car.position.snapped(Vector3.ONE*.01),' speed ',snapped(car.linear_velocity.length(),.1),' rpm ',int(car.rpm),' gear ',car.gear,' slip ',int(car.slip),' up ',snapped(car.global_basis.y.y,.01))
		car.throttle = 0. if frame<100 else (1. if frame<760 else (-1. if frame<1060 else 0.))
		car.steer = .65 if frame>580 and frame<710 else 0.
		car.handbrake = frame>625 and frame<668
	if frame>=1100:
		expect(reversed[0],"holding brake after stopping should engage reverse")
		print("FAIL" if failed else "PASS")
		quit(1 if failed else 0)
	return false
