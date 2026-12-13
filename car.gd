extends RigidBody3D

# SI units, front axle first, left then right.
const Surface = preload("res://surface.gd")
const SPECS = [
	{kg=1060., torque=153., front=1., length=4.02, width=1.76, wb=2.49, bias=.59, radius=.31, height=.64, color="59b9c9", final_drive=4.1},
	{kg=1390., torque=382., front=0., length=4.53, width=1.89, wb=2.72, bias=.51, radius=.33, height=.60, color="ff5022", final_drive=3.72},
	{kg=2150., torque=375., front=.43, length=5.28, width=2.06, wb=3.21, bias=.55, radius=.40, height=.81, color="e6bd77", final_drive=4.25},
]
const RATIOS = [3.25, 3.48, 2.19, 1.53, 1.16, .91, .75]
const Tires=preload("res://tire_shop.gd")
const WheelSample=preload("res://wheel_sample.gd")
var telemetry: Array[WheelSample]=[]
var acceleration:=Vector3.ZERO
var compound: String="road"
var grip_front:=1.
var grip_rear:=1.
var wear_rate:=1.
var kind := 0
var throttle := 0.
var steer := 0.
var handbrake := false
var assists := true
var rpm := 850.
var gear := 1
var gearing := 1.
var engine_gain := 1.
var occupied := false:
	set(value):
		occupied=value
		if occupied:_wake_chassis()
var _settled_seconds := 0.
var _dormant := false
var _rest_pose := Transform3D.IDENTITY
var _probe := 0
var slip := 0.
var impact := 0.
var condition := [100.,100.,100.,100.,100.,100.]
var dirt := .06
var mods := [0,0,0,0,0,0,0,0]
var wet := true
var spec: Dictionary
var refresh_contacts := false
var rays: Array[RayCast3D] = []
var spin := [0.,0.,0.,0.]
var angle := 0.
var shift := 0.
var braking := false
var direction_hold := 0.
var previous := Vector3.ZERO
var cooldown := 0.
var skid := 0.
var prior_mu := PackedFloat32Array([0.,0.,0.,0.])
var loose := PackedFloat32Array([0.,0.,0.,0.])
var view := preload("res://vehicle_view.gd").new()
var dust: Array[CPUParticles3D]:
	get: return view.dust

func _ready():
	spec = SPECS[kind]
	mass = spec.kg
	center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.,-.13,spec.wb*(.5-spec.bias))
	linear_damp_mode = DAMP_MODE_REPLACE
	angular_damp_mode = DAMP_MODE_REPLACE
	linear_damp = .015
	angular_damp = .48
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 6
	can_sleep = false
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = .25
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(spec.width*.97, spec.height*1.72, spec.length*.97)
	shape.shape = box
	shape.position.y = .40*spec.height
	add_child(shape)
	for i in 4:
		telemetry.append(WheelSample.new())
		var ray := RayCast3D.new()
		ray.position = Vector3((-1 if i%2==0 else 1)*(spec.width*.5-.118), .12, (-.5 if i<2 else .5)*spec.wb)
		ray.target_position = Vector3.DOWN*(spec.height+.32)
		add_child(ray)
		rays.append(ray)
	add_child(view)
	view.mount(self)

# Retain a dynamic chassis and collision shape in the physics space. Only
# sleep on static, nearly horizontal support with all four wheels loaded.
func _consider_rest(dt:float):
	if occupied or not handbrake or throttle!=0. or steer!=0. or linear_velocity.length_squared()>.0004 or angular_velocity.length_squared()>.0004:
		_settled_seconds=0.
		return
	_settled_seconds+=dt
	if _settled_seconds<1.5:return
	_settled_seconds=0.
	for i in 4:
		if telemetry[i].load_n<100. or not _stable_support(i):return
	_rest_pose=global_transform
	linear_velocity=Vector3.ZERO
	angular_velocity=Vector3.ZERO
	previous=Vector3.ZERO
	spin.fill(0.)
	for ray in rays:ray.enabled=false
	can_sleep=true
	sleeping=true
	_dormant=true

func _stable_support(i:int) -> bool:
	var ray:=rays[i]
	if not ray.get_collider() is StaticBody3D or ray.get_collision_normal().y<.999:return false
	var depth:float=(global_position-ray.get_collision_point()).dot(global_basis.y)
	return absf(depth-(spec.height-.055*mods[7]-telemetry[i].travel))<.01

func _remains_parked() -> bool:
	if not sleeping or not handbrake or throttle!=0. or steer!=0. or not global_transform.is_equal_approx(_rest_pose):
		return false
	# Physics wakes the body for chassis contact. A ray-only support change
	# cannot do that, so probe one tire every 3 ticks (all four in 120 ms).
	if (Engine.get_physics_frames()+kind)%3!=0:return true
	_probe=(_probe+1)%4
	rays[_probe].force_raycast_update()
	return _stable_support(_probe)

func _wake_chassis():
	_settled_seconds=0.
	if not _dormant:return
	_dormant=false
	can_sleep=false
	sleeping=false
	for ray in rays:ray.enabled=true
	refresh_contacts=true

func park(at: Vector3, heading: float):
	_wake_chassis()
	refresh_contacts = true
	position = at
	rotation = Vector3.UP*heading
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	previous = Vector3.ZERO
	spin.fill(0.)
	loose.fill(0.)
	prior_mu.fill(0.)
	gear = 1
	rpm = 850.
	shift = 0.
	angle = 0.
	steer = 0.
	throttle = 0.
	braking = false
	direction_hold = 0.
	handbrake = true
	impact = 0.
	cooldown = 0.
	slip = 0.
	skid = 0.
	reset_physics_interpolation()

func refresh():
	_wake_chassis()
	var definition=Tires.TYPES[compound]
	grip_front=definition.front
	grip_rear=definition.rear
	wear_rate=definition.wear
	view.refresh()

func _physics_process(dt: float):
	if _dormant:
		if _remains_parked():return
		_wake_chassis()
	# A tow or reload can move the wheel far away from its cached contact.
	if refresh_contacts:
		for ray in rays: ray.force_raycast_update()
		refresh_contacts = false
	var v := linear_velocity
	var forward := -global_basis.z
	var speed := v.dot(forward)
	var lateral := v.dot(global_basis.x)
	slip = rad_to_deg(atan2(absf(lateral),maxf(.1,absf(speed))))
	cooldown -= dt
	acceleration=(v-previous)/dt
	var delta_v := v.distance_to(previous)
	previous = v
	if get_contact_count() and delta_v>1.8 and cooldown<=0:
		impact = maxf(impact,delta_v)
		cooldown = .35
		# Deceleration along local +Z indicates a nose impact. Lateral hits
		# load the running gear more severely than the engine.
		var impulse=global_basis.inverse()*acceleration.normalized()
		damage(delta_v,impulse.z,absf(impulse.x))
		view._finish()
	var command := clampf(throttle,-1,1)
	# A spin can reverse the longitudinal projection while still moving fast.
	# Keep braking until ground speed permits a direction change.
	var switching := (command < -.02 and gear > 0) or (command > .02 and gear < 0)
	var ground_speed_sq := v.x*v.x+v.z*v.z
	# A held pedal should give the driver a brief stop before backing up.
	# Releasing and pressing again at rest selects the gear immediately.
	if !switching:
		direction_hold = 0.
	elif ground_speed_sq > .22*.22:
		direction_hold = .18
	else:
		direction_hold = maxf(0.,direction_hold-dt)
	braking = command*speed < -.45 or direction_hold>0.
	if !braking and absf(command)>.02:
		if command<0: gear = -1
		elif gear<0: gear = 1
	var power := 0. if braking else absf(command)
	var ratio: float = spec.final_drive*gearing*RATIOS[maxi(0,gear)]
	var shaft: float = lerpf((spin[2]+spin[3])*.5,(spin[0]+spin[1])*.5,spec.front)
	rpm = lerpf(rpm,clampf(maxf(850+power*1450,absf(shaft)*9.55*ratio),850.,7200.),minf(dt*14,1))
	shift -= dt
	if shift<=0 and gear>0:
		if rpm>6300 and gear<6 and speed>4400.*spec.radius/(9.55*ratio):
			gear += 1
			shift = .19
		elif rpm<2450 and gear>1:
			gear -= 1
			shift = .16
	var torque: float = spec.torque*engine_gain*(1.-.32*pow((rpm-4200)/3600.,2))
	torque *= (1+.26*mods[0])*(.45+.0055*condition[0])*(.7+.003*condition[1])
	var drive := torque*power*ratio*.89*signf(gear)
	if condition[0]<=0. or condition[1]<=0. or shift>0 or rpm>=7100 or (gear<0 and speed < -12): drive = 0.
	# Blend out the faster parking rack by ground speed so crossing zero
	# longitudinal speed during a slide cannot enable the parking response.
	var ground_speed := sqrt(ground_speed_sq)
	var parking := 1.-smoothstep(3.,7.,ground_speed)
	var lock := .59/(1.+(1.-parking)*absf(speed)*(.064 if assists else .024))
	var target := lock*steer
	if assists and speed>3.:
		target += smoothstep(3.,5.,speed)*clampf(atan2(lateral,speed)*.36,-.18,.18)
	angle = move_toward(angle,target,dt*(2.7+parking*1.6))
	skid = 0.
	for i in 4:
		_contact(i,drive,speed,dt)
	for i in 4:
		var sample=telemetry[i]
		prior_mu[i]=sample.mu
		var wheel=view.wheels[i]
		wheel.rotation.y=-sample.steering
		wheel.position.y=sample.center_y
		wheel.get_child(0).rotate_x(-spin[i]*dt)
	apply_central_force(-v*(.46*v.length()+minf(125.,mass*.12/maxf(1.,v.length()))))
	var soil := .25*(loose[0]+loose[1]+loose[2]+loose[3])
	dirt = minf(1.,dirt+dt*v.length()*(.00033+soil*(.004 if wet else .002)))
	condition[3] = maxf(0.,condition[3]-skid*dt*.16*wear_rate)
	if braking: condition[4] = maxf(0.,condition[4]-absf(speed)*dt*.002)
	if rpm>6100: condition[0] = maxf(0.,condition[0]-.05*dt)

	_consider_rest(dt)

func _free_wheel(i:int,drive:float,dt:float):
	# A wheel in flight still has inertia and a connection to the axle.
	var w=telemetry[i]
	var front=i<2
	var share:float=spec.front if front else 1.-spec.front
	w.torque=drive*.5*share+(spin[i^1]-spin[i])*(3.+mods[4]*10.)
	w.brake=brake_request(front)
	if handbrake and not front:w.brake+=mass*7.
	var step=dt/(mass*.00145)
	spin[i]=clampf(move_toward(spin[i]+w.torque*step,0.,(w.brake+1.5)*step),-185.,185.)

func brake_request(front:bool) -> float:
	return mass*(1.9 if front else 1.29)*absf(throttle)*(.4+.006*condition[4])*(1.+mods[3]*.28) if braking else 0.

func _contact(i: int, drive: float, speed: float, dt: float):
	loose[i] = 0.
	var sample=telemetry[i]
	sample.reset()
	var ray := rays[i]
	var front := i<2
	var turn := 0.
	if front:
		turn = atan(tan(angle)/(1.-ray.position.x*tan(angle)/spec.wb))
	sample.steering=turn
	var r: float = spec.radius
	var rest: float = spec.height-.055*mods[7]
	sample.center_y = r-rest-.11
	if !ray.is_colliding():return _free_wheel(i,drive,dt)
	var pt := ray.get_collision_point()
	var n := ray.get_collision_normal()
	var depth := (global_position-pt).dot(global_basis.y)
	sample.center_y = clampf(r-depth,r-rest-.11,r-rest+.16)
	if n.dot(global_basis.y)<.45:return _free_wheel(i,drive,dt)
	var arm := pt-global_position
	var vel := linear_velocity+angular_velocity.cross(arm-global_basis*center_of_mass)
	var share: float = mass*.5*(spec.bias if front else 1.-spec.bias)
	var k: float = share*[94.,114.,72.][kind]*(1.+mods[2]*.32)*(.64+.0036*condition[2])
	var load := clampf(share*9.81+k*(rest-depth)-vel.dot(global_basis.y)*1.34*sqrt(share*k),0.,share*36)
	var heading := global_basis*Basis(Vector3.UP,-turn)
	var f := (-heading.z).slide(n).normalized()
	var side := f.cross(n)
	var u := vel.dot(f)
	var w := vel.dot(side)
	var ground := ray.get_collider()
	var gravel := 0.
	var crossing := 0.
	if ground is Node and ground.is_in_group("pavement"):
		gravel = Surface.gravel_at(pt)
		crossing = Surface.crossing_at(pt)
	elif ground is Node and ground.is_in_group("gravel"):
		gravel = 1.
	if load>0.: loose[i] = gravel
	var mu: float = Surface.friction(wet,gravel,crossing)*(grip_front if front else grip_rear)*(.59+.0041*condition[3])*minf(1.,.27+condition[3]*.073)
	sample.mu=mu if load>0 else 0.
	var peak := load*mu
	var t: float = drive*.5*(spec.front if front else 1.-spec.front)
	if assists and absf(steer)<.32 and !handbrake:
		t *= clampf(1.25-absf(spin[i]*r-u)/maxf(2.4,absf(u)*.21),.08,1.)
	var diff: float = (spin[i^1]-spin[i])*(3.+mods[4]*10.)
	var inertia_w := mass*.00145
	var omega: float = spin[i]+dt*(t+diff)/inertia_w
	var brake: float = brake_request(front)
	if assists and braking and !handbrake:
		# Approximate ABS by modulating brake torque at each contact. Leave
		# lateral capacity for steering and restoring rear slip during a spin.
		var turn_demand := maxf(absf(steer),smoothstep(.15,.55,absf(w)/maxf(1.,absf(u))))
		# Include torque needed to slow the wheel itself at the estimated deceleration.
		# Select-low ABS across a sharp surface transition. Both wheels use
		# the previous complete axle sample to avoid left/right order bias.
		var brake_mu:float=mu
		if prior_mu[i^1]>0. and prior_mu[i]-prior_mu[i^1]>.22:
			brake_mu=minf(mu,prior_mu[i^1]+.045)
		var limit := (load*brake_mu*r+brake_mu*9.81*inertia_w/r)*lerpf(.985,.68,turn_demand)
		brake = lerpf(brake,minf(brake,limit),smoothstep(1.,3.,absf(u)))
	if handbrake:
		brake += mass*(7. if !front else (3. if absf(speed)<.8 else 0.))
	omega = move_toward(omega,0.,brake*dt/inertia_w)
	# Semi-implicit rolling constraint with finite tire stiffness.
	var slip_speed := omega*r-u
	var fx := clampf(slip_speed/(dt*(r*r/inertia_w+1./mass)+maxf(absf(u),2.)/maxf(1.,peak*12.)),-peak,peak)
	spin[i] = clampf(omega-dt*fx*r/inertia_w,-185,185)
	var alpha := atan2(w,maxf(absf(u),3.4))
	var grip := sqrt(maxf(0.,peak*peak-.93*fx*fx))
	if handbrake and !front: grip *= .32
	var fy := clampf(-peak*alpha*8.6,-grip,grip)
	fy = clampf(fy,-share*absf(w)*.68/dt,share*absf(w)*.68/dt)
	sample.travel=rest-depth
	sample.load_n=load
	sample.longitudinal_n=fx
	sample.lateral_n=fy
	sample.slip_angle=alpha
	sample.ratio=slip_speed/maxf(2.,absf(u))
	sample.torque=t+diff
	sample.brake=brake
	apply_force(n*load+f*fx+side*fy,arm)
	if absf(speed)>3 and (absf(alpha)>.21 or absf(spin[i]*r-u)>4.):
		skid = 1.
		if gravel<.5 and Engine.get_physics_frames()%3==0: view.mark(pt,f)



func damage(severity:float,nose:float,side:float):
	var front=maxf(nose,0.)
	condition[0]=maxf(0.,condition[0]-severity*(.18+front*.95))
	condition[1]=maxf(0.,condition[1]-severity*(.4+maxf(-nose,0.)*.6))
	condition[2]=maxf(0.,condition[2]-severity*(.8+side*.9))
	condition[3]=maxf(0.,condition[3]-severity*(.2+side*.95))
	condition[4]=maxf(0.,condition[4]-severity*(.15+side*.25))
	condition[5]=maxf(0.,condition[5]-severity*2.4)
