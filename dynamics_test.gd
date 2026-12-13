extends SceneTree

const CAR=preload("car.gd")
var fleet=[]
var starts=[]

func _initialize():call_deferred("run")

func slab(at:Vector3,size:Vector3,gravel=false):
	var body=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	body.position=at
	body.add_child(shape)
	if gravel:body.add_to_group("gravel")
	root.add_child(body)

func launch(c,velocity:Vector3):
	c.handbrake=false
	c.linear_velocity=velocity
	c.previous=velocity
	c.spin.fill(-velocity.z/c.spec.radius)
	c.gear=2 if velocity.z<0 else -1

func run():
	for k in 6:
		var x=float(k-3)*80.
		starts.append(x)
		for side in [-1,1]:
			slab(Vector3(x+19.5*side,-.5,0.),Vector3(39.,1.,320.),side==(-1 if k%2==0 else 1))
		var c=CAR.new()
		c.kind=k/2
		root.add_child(c)
		fleet.append(c)
	for compound in ["road","sport","slide"]:
		await split_braking(compound)
	await slalom()
	await powertrain()
	await impacts()
	print("DYNAMICS PASS")
	quit()

func settle():
	for i in 100:await physics_frame

func split_braking(compound:String):
	var yaw=[0.,0.,0.,0.,0.,0.]
	var stop=[0.,0.,0.,0.,0.,0.]
	for k in 6:
		var c=fleet[k]
		c.park(Vector3(starts[k],.85,0.),0.)
		c.compound=compound
		c.refresh()
	await settle()
	for c in fleet:
		launch(c,Vector3(0.,0.,-20.))
		c.throttle=-1.
	for tick in 430:
		await physics_frame
		for k in 6:
			var c=fleet[k]
			if stop[k]>0.:continue
			yaw[k]=maxf(yaw[k],absf(rad_to_deg(c.rotation.y)))
			if c.linear_velocity.length()<.5:
				stop[k]=-c.position.z
				c.throttle=0.
				c.handbrake=true
	print(compound," split yaw deg ",yaw," stop m ",stop)
	for k in 6:
		assert(yaw[k]<6. and stop[k]>27. and stop[k]<37.)
		assert(absf(stop[k]-stop[k^1])<.25 and absf(yaw[k]-yaw[k^1])<.5)

func slalom():
	slab(Vector3(0.,-.5,-340.),Vector3(500.,1.,340.))
	for k in 3:
		var c=fleet[2*k]
		c.park(Vector3(starts[2*k],.85,-200.),0.)
		c.compound="road"
		c.refresh()
	await settle()
	for k in 3:
		launch(fleet[k*2],Vector3(0.,0.,-25.))
	var crossings=[0,0,0]
	var peak=[0.,0.,0.]
	for tick in 520:
		for k in 3:
			var c=fleet[k*2]
			c.steer=.48*sin(TAU*tick/150.)
			peak[k]=maxf(peak[k],c.slip)
			if absf(c.angular_velocity.y)>.09 and signf(c.angular_velocity.y)==(-1 if crossings[k]%2==0 else 1):
				crossings[k]+=1
		await physics_frame
	print("25 m/s slalom yaw reversals ",crossings," peak slip deg ",peak)
	for k in 3:
		assert(crossings[k]>=6 and peak[k]<9.)
		assert(fleet[k*2].linear_velocity.length()>12.)

func impacts():
	var directions=[Vector3.FORWARD,Vector3.BACK,Vector3.RIGHT]
	var damage=[]
	var c=fleet[2]
	for k in 3:
		var origin=Vector3(starts[k],0.,-220.)
		c.park(origin+Vector3.UP*.85,0.)
		c.condition.fill(100.)
		c.refresh()
		slab(origin+Vector3.UP+directions[k]*7.,Vector3(2.,2.,2.))
		await settle()
		# Allow extra launch speed for sideways scrubbing before contact.
		launch(c,directions[k]*(14. if k==2 else 11.))
		await settle()
		print("Impact ",directions[k]," delta v ",c.impact," condition ",c.condition)
		assert(c.impact>4. and c.condition[5]<95.)
		damage.append(c.condition.duplicate())
	assert(damage[0][0]<damage[1][0])
	assert(damage[1][1]<damage[0][1])
	assert(damage[2][3]<damage[0][3])

func powertrain():
	# Compare the first loaded tick, before wheel speed feedback changes RPM.
	var catalog=preload("res://src/gameplay/fleet.gd")
	var c=fleet[2]
	var values=[]
	for part in ["stock6","close6","tour6","rs"]:
		c.park(Vector3(0.,.85,-270.),0.)
		catalog.apply({"gearbox":part if part!="rs" else "stock6","engine":"rs" if part=="rs" else "factory"},c)
		await settle()
		c.handbrake=false
		c.throttle=.6
		await physics_frame
		values.append(c.telemetry[2].torque)
	print("Kestrel RL launch Nm factory / close / tour / RS ",values)
	assert(values[0]>0.)
	assert(is_equal_approx(values[1]/values[0],1.18))
	assert(is_equal_approx(values[2]/values[0],.88))
	assert(is_equal_approx(values[3]/values[0],1.22))
	catalog.apply({"gearbox":"stock6","engine":"factory"},c)
