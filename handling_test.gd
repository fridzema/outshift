extends SceneTree

# Input changes only after the rolling-start fixtures are initialized.
var frame := 0
var cars := []
var stopped := -1
var reversed := -1
var distance := 0.
var locked := 0
var manual_locked := 0
var spin_stop := -1
var angle_at_speed := 0.
var failed := false

func check(ok: bool, label: String):
	if !ok:
		push_error(label)
		failed = true

func _initialize():
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1000,1,1000)
	shape.position.y = -.5
	floor_body.add_child(shape)
	root.add_child(floor_body)
	for i in 8:
		var car = preload("car.gd").new()
		car.kind = 1
		car.position = Vector3(i*60,.85,0.)
		root.add_child(car)
		cars.append(car)

func launch(car, velocity: Vector3):
	car.linear_velocity = velocity
	car.previous = velocity
	car.spin.fill(-velocity.z/car.spec.radius)
	car.gear = 2 if -velocity.z>12 else 1

func _physics_process(_dt):
	frame += 1
	var straight = cars[0]
	var swerve = cars[1]
	var parking = cars[2]
	var spin = cars[3]
	var start = cars[4]
	var reverse_turn = cars[5]
	var manual = cars[6]
	var reverse_brake = cars[7]
	if frame==100:
		manual.assists = false
		for car in [straight,swerve,manual]:
			launch(car,Vector3(0,0,-20))
			car.throttle = -1.
		swerve.steer = .65
		launch(parking,Vector3(0,0,-3))
		parking.steer = 1.
		launch(spin,Vector3(-10,0,-3))
		spin.angular_velocity = Vector3(0,-1.3,0)
		spin.throttle = -1.
		start.throttle = -1.
		launch(reverse_turn,Vector3(0,0,3))
		reverse_turn.gear = -1
		reverse_turn.steer = 1.
		launch(reverse_brake,Vector3(0,0,9))
		reverse_brake.gear = -1
		reverse_brake.throttle = 1.
	if frame<100: return false
	if frame==105:
		print("stationary reverse gear ",start.gear)
		check(start.gear==-1,"reverse on demand at rest")
	if straight.linear_velocity.length()>5. and frame<300:
		if absf(straight.spin[2])*straight.spec.radius<straight.linear_velocity.length()*.45:
			locked += 1
	if manual.linear_velocity.length()>5. and frame<300:
		if absf(manual.spin[2])*manual.spec.radius<manual.linear_velocity.length()*.45:
			manual_locked += 1
	if spin_stop==-1 and spin.linear_velocity.length()<.22:
		spin_stop = frame
	if spin.gear<0 and spin_stop<0: check(false,"gear change mid-spin")
	if stopped==-1 and straight.linear_velocity.length()<.22:
		stopped = frame
		distance = -straight.position.z
	if reversed==-1 and straight.gear<0:
		reversed = frame
	if frame==145:
		angle_at_speed = parking.angle
	if frame==200:
		print("swerve m ",swerve.position.x-60.," speed ",swerve.linear_velocity.length()," slip ",swerve.slip)
		print("parking lock deg ",rad_to_deg(angle_at_speed)," yaw deg ",rad_to_deg(-parking.rotation.y)," reverse yaw deg ",rad_to_deg(reverse_turn.rotation.y))
		check(swerve.position.x-60.>1.3 and swerve.linear_velocity.length()<13.,"brake and steer")
		check(absf(swerve.slip)<5.,"maintain control")
		check(rad_to_deg(angle_at_speed)>33. and -parking.rotation.y>.49,"parking lock")
		check(reverse_turn.rotation.y>.49,"reverse parking")
	if frame==250:
		print("spin recovery m/s ",spin.linear_velocity.length()," yaw rate ",spin.angular_velocity.y," gear ",spin.gear)
		check(spin.linear_velocity.length()<1. and absf(spin.angular_velocity.y)<.06,"spin recovery")
		check(reverse_brake.gear>0,"braking in reverse selects forward after stopping")
	if frame==420:
		check(stopped>100 and distance<22.,"straight stopping distance")
		check(reversed-stopped>=16 and reversed-stopped<=21,"stop before reversing")
		check(locked<=3 and manual_locked>100,"brake modulation toggles with assists")
		print("manual locked ticks ",manual_locked," spin stop tick ",spin_stop)
		print("stopped tick ",stopped," reverse tick ",reversed," distance ",distance," locked ticks ",locked)
		print("FAIL" if failed else "PASS handling")
		quit(1 if failed else 0)
	return false
