extends RigidBody3D

# SI units, front axle first, left then right.
const Surface = preload("res://surface.gd")
const SPECS = [
	{kg=1060., torque=153., front=1., length=4.02, width=1.76, wb=2.49, bias=.59, radius=.31, height=.64, color="59b9c9", final_drive=4.1},
	{kg=1390., torque=382., front=0., length=4.53, width=1.89, wb=2.72, bias=.51, radius=.33, height=.60, color="ff5022", final_drive=3.72},
	{kg=2150., torque=375., front=.43, length=5.28, width=2.06, wb=3.21, bias=.55, radius=.40, height=.81, color="e6bd77", final_drive=4.25},
]
const RATIOS = [3.25, 3.48, 2.19, 1.53, 1.16, .91, .75]
var kind := 0
var throttle := 0.
var steer := 0.
var handbrake := false
var assists := true
var rpm := 850.
var gear := 1
var slip := 0.
var impact := 0.
var condition := [100.,100.,100.,100.,100.,100.]
var dirt := .06
var mods := [0,0,0,0,0,0,0,0]
var wet := true
var spec: Dictionary
var refresh_contacts := false
var rays: Array[RayCast3D] = []
var wheels: Array[Node3D] = []
var spin := [0.,0.,0.,0.]
var paint: StandardMaterial3D
var trim: StandardMaterial3D
var stop: StandardMaterial3D
var blink := []
var base: Color
var nose: Node3D
var angle := 0.
var shift := 0.
var braking := false
var direction_hold := 0.
var previous := Vector3.ZERO
var cooldown := 0.
var skid := 0.
var marks: Array[Node3D] = []
var mark_index := 0
var rubber: StandardMaterial3D
var smoke: CPUParticles3D
var dust: Array[CPUParticles3D] = []
var loose := PackedFloat32Array([0.,0.,0.,0.])
var contact_shadow: MeshInstance3D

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
		var ray := RayCast3D.new()
		ray.position = Vector3((-1 if i%2==0 else 1)*(spec.width*.5-.118), .12, (-.5 if i<2 else .5)*spec.wb)
		ray.target_position = Vector3.DOWN*(spec.height+.32)
		add_child(ray)
		rays.append(ray)
	_build()
	refresh()

func park(at: Vector3, heading: float):
	refresh_contacts = true
	position = at
	rotation = Vector3.UP*heading
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	previous = Vector3.ZERO
	spin.fill(0.)
	loose.fill(0.)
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
	base = Color(spec.color) if !mods[5] else Color(["eb4045","1dd8ac","486ec8"][kind])
	trim.albedo_color = Color("c2c6cf") if !mods[6] else Color("d69541")
	_finish()

func _finish():
	paint.albedo_color = base.lerp(Color("665949"),dirt*.73).darkened(.003*(100-condition[5]))
	paint.roughness = .21+dirt*.55
	nose.position.z = (100-condition[5])*.0027
	nose.rotation.x = (100-condition[5])*.002

func _physics_process(dt: float):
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
	var delta_v := v.distance_to(previous)
	previous = v
	if get_contact_count() and delta_v>1.8 and cooldown<=0:
		impact = maxf(impact,delta_v)
		cooldown = .35
		for i in 6:
			condition[i] = maxf(0.,condition[i]-delta_v*[.9,.45,1.1,.3,.2,2.4][i])
		_finish()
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
	var ratio: float = spec.final_drive*RATIOS[maxi(0,gear)]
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
	var torque: float = spec.torque*(1.-.32*pow((rpm-4200)/3600.,2))
	torque *= (1+.26*mods[0])*(.45+.0055*condition[0])*(.7+.003*condition[1])
	var drive := torque*power*ratio*.89*signf(gear)
	if shift>0 or rpm>=7100 or (gear<0 and speed < -12): drive = 0.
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
	apply_central_force(-v*(.46*v.length()+minf(125.,mass*.12/maxf(1.,v.length()))))
	var soil := .25*(loose[0]+loose[1]+loose[2]+loose[3])
	dirt = minf(1.,dirt+dt*v.length()*(.00033+soil*(.004 if wet else .002)))
	condition[3] = maxf(0.,condition[3]-skid*dt*.16)
	if braking: condition[4] = maxf(0.,condition[4]-absf(speed)*dt*.002)
	if rpm>6100: condition[0] = maxf(0.,condition[0]-.05*dt)

func _contact(i: int, drive: float, speed: float, dt: float):
	loose[i] = 0.
	var ray := rays[i]
	var wheel := wheels[i]
	var front := i<2
	var turn := 0.
	if front:
		turn = atan(tan(angle)/(1.-ray.position.x*tan(angle)/spec.wb))
	wheel.rotation.y = -turn
	var r: float = spec.radius
	var rest: float = spec.height-.055*mods[7]
	wheel.position.y = r-rest-.11
	if !ray.is_colliding(): return
	var pt := ray.get_collision_point()
	var n := ray.get_collision_normal()
	var depth := (global_position-pt).dot(global_basis.y)
	wheel.position.y = clampf(r-depth,r-rest-.11,r-rest+.16)
	if n.dot(global_basis.y)<.45: return
	var arm := pt-global_position
	var vel := linear_velocity+angular_velocity.cross(arm-global_basis*center_of_mass)
	var share: float = mass*.5*(spec.bias if front else 1.-spec.bias)
	var k: float = share*[94.,114.,72.][kind]*(1.+mods[2]*.32)*(.64+.0036*condition[2])
	var load := clampf(share*9.81+k*(rest-depth)-vel.dot(global_basis.y)*1.34*sqrt(share*k),0.,share*36)
	var f := (-wheel.global_basis.z).slide(n).normalized()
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
	var mu: float = Surface.friction(wet,gravel,crossing)*(1.+mods[1]*.16)*(.59+.0041*condition[3])
	var peak := load*mu
	var t: float = drive*.5*(spec.front if front else 1.-spec.front)
	if assists and absf(steer)<.32 and !handbrake:
		t *= clampf(1.25-absf(spin[i]*r-u)/maxf(2.4,absf(u)*.21),.08,1.)
	var diff: float = (spin[i^1]-spin[i])*(3.+mods[4]*10.)
	var inertia_w := mass*.00145
	var omega: float = spin[i]+dt*(t+diff)/inertia_w
	var brake: float = (mass*(1.9 if front else 1.29)*absf(throttle)*(.4+.006*condition[4])*(1.+mods[3]*.28)) if braking else 0.
	if assists and braking and !handbrake:
		# Approximate ABS by modulating brake torque at each contact. Leave
		# lateral capacity for steering and restoring rear slip during a spin.
		var turn_demand := maxf(absf(steer),smoothstep(.15,.55,absf(w)/maxf(1.,absf(u))))
		# Include torque needed to slow the wheel itself at the estimated deceleration.
		var limit := (peak*r+mu*9.81*inertia_w/r)*lerpf(.985,.68,turn_demand)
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
	apply_force(n*load+f*fx+side*fy,arm)
	wheel.get_child(0).rotate_x(-spin[i]*dt)
	if absf(speed)>3 and (absf(alpha)>.21 or absf(spin[i]*r-u)>4.):
		skid = 1.
		if gravel<.5 and Engine.get_physics_frames()%3==0: _mark(pt,f)

func _mat(c: String, metal:=0., emission:=0.) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.metallic = metal
	m.roughness = .36
	if emission:
		m.emission_enabled = true
		m.emission = Color(c)
		m.emission_energy_multiplier = emission
	return m

func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	parent.add_child(node)
	node.position = pos
	return node

func _box(p: Node3D, pos: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(p,b,pos,m)

# Stations are longitudinal offset, lower and upper height, bottom and top half-width.
func _loft(p: Node3D, rows: Array, mat: Material):
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	for row in rows:
		var z: float = row[0]
		var a: float = row[1]
		var b: float = row[2]
		var w: float = row[3]
		var h: float = row[4]
		var ring := PackedVector3Array([
			Vector3(-w*.93,a,z),Vector3(-w,a+.075,z),Vector3(-h,b-.055,z),Vector3(-h*.91,b,z),
			Vector3(h*.91,b,z),Vector3(h,b-.055,z),Vector3(w,a+.075,z),Vector3(w*.93,a,z)])
		if prev.size():
			for j in 8:
				var k := (j+1)%8
				for point in [prev[j],prev[k],ring[k],prev[j],ring[k],ring[j]]:
					tool.add_vertex(point)
		if row==rows.front() or row==rows.back():
			for j in range(1,7):
				for index in ([0,j+1,j] if row==rows.front() else [0,j,j+1]):
					tool.add_vertex(ring[index])
		prev = ring
	tool.generate_normals()
	_mesh(p,tool.commit(),Vector3.ZERO,mat)

func _build():
	var w: float = spec.width*.5
	var l: float = spec.length*.5
	var r: float = spec.radius
	var y: float = spec.height
	var roof: float = [.85,.735,1.08][kind]
	var rear: float = [l-.19,l-.76,.52][kind]
	var shadow_mat := ShaderMaterial.new()
	shadow_mat.shader = preload("res://contact.gdshader")
	var footprint := PlaneMesh.new()
	footprint.size = Vector2(spec.width*1.72,spec.length*1.37)
	contact_shadow = _mesh(self,footprint,Vector3.ZERO,shadow_mat)
	contact_shadow.top_level = true
	contact_shadow.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint = _mat(spec.color,.47)
	paint.clearcoat_enabled = true
	paint.clearcoat = .68
	paint.clearcoat_roughness = .18
	trim = _mat("adb0b7",.72)
	stop = _mat("ff1321",.1,2.)
	var glass := _mat("1e3244",.54)
	glass.roughness = .13
	var black := _mat("10141a")
	var light := _mat("e5faff",.1,3.)
	nose = Node3D.new()
	add_child(nose)
	var satin := _mat("394047",.42)
	_box(nose,Vector3(0,-.291,-l+.031),Vector3(w*1.76,.075,.165),black)
	_box(nose,Vector3(0,.177,-l-.022),Vector3(.138,.053,.035),trim)
	_box(self,Vector3(0,-.261,l-.04),Vector3(w*1.81,.091,.171),black)
	if kind==1:
		_box(self,Vector3(0,roof+.022,(rear-.61)*.5),Vector3(1.37,.065,rear-.16),glass).rotation.x=.014
	if kind==0:
		_box(self,Vector3(0,roof+.02,rear-.32),Vector3(1.38,.066,.18),black)
	if kind==2:
		_box(self,Vector3(0,roof+.04,.031),Vector3(1.68,.105,.17),black)
		for j in 6:
			_box(self,Vector3(-.69+.275*j,roof+.045,-.061),Vector3(.158,.068,.025),light)
	_loft(self,[[-l,-.32,.19,w*.86,w*.86],[-l+.24,-.39,.27,w,w*.96],[-.81,-.4,.34,w,w*.97],[rear,-.4,.36,w,w*.98],[l-.1,-.38,.33,w,w*.97],[l,-.32,.285,w*.92,w*.93]],paint)
	_loft(self,[[-1.,.28,.37,w*.91,w*.88],[-.38,.28,roof,w*.93,w*.78],[rear-.35,.28,roof,w*.93,w*.77],[rear,.28,.40,w*.89,w*.86]],glass)
	_loft(self,[[-.42,roof-.09,roof,w*.78,w*.76],[-.24,roof-.08,roof+.047,w*.79,w*.77],[rear-.37,roof-.09,roof+.025,w*.79,w*.77]],paint)
	if kind==2:
		_box(self,Vector3(0,.35,1.51),Vector3(1.82,.05,1.92),black)
		for j in 8: _box(self,Vector3(-.77+.22*j,.39,1.51),Vector3(.06,.03,1.83),glass)
	if kind==1:
		_box(self,Vector3(0,.455,l-.21),Vector3(1.8,.055,.19),black)
	for s in [-1.,1.]:
		_box(self,Vector3(s*w*.86,(roof+.32)*.5,.1),Vector3(.08,roof-.31,.098),black).rotation.z = s*.27
		_box(self,Vector3(s*(w+.04),.41,-.59),Vector3(.24,.116,.18),paint)
		_box(self,Vector3(s*w*.991,.19,.038),Vector3(.024,.043,.18),trim)
		_box(self,Vector3(s*(w-.018),-.302,0),Vector3(.064,.12,spec.wb-.54),black)
		_box(nose,Vector3(s*w*.64,.112,-l),Vector3(.435,.093,.092),light)
		_box(self,Vector3(s*w*.666,.14,l),Vector3(.44,.114,.069),stop)
		_box(nose,Vector3(s*w*.64,.112,-l+.018),Vector3(.498,.167,.112),black)
		_box(nose,Vector3(s*w*.612,-.153,-l+.033),Vector3(.262,.096,.109),satin)
		_box(nose,Vector3(s*w*.612,-.149,-l-.024),Vector3(.184,.026,.016),light)
		_box(self,Vector3(s*w*.979,.075,.03),Vector3(.015,.312,.013),satin).rotation.z = s*.042
		if kind==1:
			for j in 4:
				_box(self,Vector3(s*.43,.308+.007*j,-1.62+.086*j),Vector3(.21,.02,.055),black).rotation.y=-s*.18
		if kind==2:
			_box(self,Vector3(s*.667,roof+.082,-.195),Vector3(.076,.11,.47),black)
		for axle in [-1.,1.]:
			for j in 8:
				var a := PI*(j+.5)/8
				_box(self,Vector3(s*w,r-y+cos(a-PI/2)*(r+.019),axle*spec.wb*.5+cos(a)*(r+.019)),Vector3(.075,.054,.43*r),black).rotation.x=-a-PI/2
		var flasher := _mat("ff7700",.1,.1)
		blink.append(flasher)
		_box(self,Vector3(s*w*.868,.134,l),Vector3(.092,.11,.075),flasher)
		_box(self,Vector3(s*.61,-.304,l),Vector3(.19,.109,.13),trim)
		if kind==1: _box(self,Vector3(s*.65,.394,l-.21),Vector3(.063,.153,.13),black)
		var beam := SpotLight3D.new()
		nose.add_child(beam)
		beam.position = Vector3(s*.63,.12,-l-.03)
		beam.rotation.x = -.19
		beam.spot_angle = 33
		beam.spot_range = 17
		beam.light_energy = 5.
		beam.light_color = Color("dceeff")
	_box(nose,Vector3(0,-.076,-l),Vector3(w*.88,.325,.075),black)
	_box(self,Vector3(0,-.073,l),Vector3(.463,.125,.055),trim)
	_box(self,Vector3(0,.15,l+.012),Vector3(w*1.52,.17,.025),black)
	_box(self,Vector3(0,.165,l+.031),Vector3(.12,.05,.024),trim)
	for j in 6:
		_box(self,Vector3(-.14+j*.055,-.073,l+.031),Vector3(.031,.07,.009),black)
	for s in [-1.,1.]:
		_box(self,Vector3(s*w*.83,roof-.125,-.48),Vector3(.065,.48,.074),paint).rotation.x=.74
		_box(self,Vector3(s*w*.918,.303,.12),Vector3(.036,.033,1.81),satin)
		_box(self,Vector3(s*w*.50,.21,l+.036),Vector3(.29,.027,.02),stop)
		_box(nose,Vector3(s*w*.638,.173,-l-.051),Vector3(.42,.023,.022),light)
		for j in 4:
			_box(nose,Vector3(s*(.49+j*.067),.102,-l-.052),Vector3(.021,.088,.015),satin)
		_box(nose,Vector3(s*.61,-.23,-l-.016),Vector3(.36,.032,.066),black)
	for j in 4:
		_box(nose,Vector3(0,-.19+.078*j,-l-.04),Vector3(.74,.021,.015),glass)
	rubber = _mat("121416")
	for ray in rays:
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.position = ray.position
		wheels.append(pivot)
		var rotor := Node3D.new()
		pivot.add_child(rotor)
		for j in 3:
			var cylinder := CylinderMesh.new()
			cylinder.radial_segments = 24
			cylinder.top_radius = r*[1.,.676,.527][j]
			cylinder.bottom_radius = cylinder.top_radius
			cylinder.height = .278+.007*j
			_mesh(rotor,cylinder,Vector3.ZERO,[rubber,trim,black][j]).rotation.z = PI/2
		for j in 4:
			_box(rotor,Vector3.ZERO,Vector3(.311,r*1.17,.034),trim).rotation.x = j*PI/4
	smoke = CPUParticles3D.new()
	add_child(smoke)
	smoke.position = Vector3(0,-y+.11,spec.wb*.5)
	smoke.emitting = false
	smoke.amount = 32
	smoke.lifetime = .65
	smoke.direction = Vector3.UP
	smoke.gravity = Vector3.UP
	smoke.initial_velocity_min = .7
	smoke.initial_velocity_max = 2.
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	smoke.emission_box_extents = Vector3(.91,.03,.17)
	var puff := QuadMesh.new()
	var mist := _mat("d3dcdb30")
	mist.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var texture := GradientTexture2D.new()
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(.5,.5)
	texture.fill_to = Vector2(.5,0)
	texture.gradient = Gradient.new()
	texture.gradient.colors = PackedColorArray([Color.WHITE,Color.TRANSPARENT])
	mist.albedo_texture = texture
	puff.material = mist
	smoke.mesh = puff
	var dust_mesh := QuadMesh.new()
	dust_mesh.size = Vector2(1.42,1.42)
	var sand := mist.duplicate() as StandardMaterial3D
	sand.albedo_color = Color("cda67b70")
	dust_mesh.material = sand
	for i in [2,3]:
		var trail := CPUParticles3D.new()
		trail.emitting = false
		trail.mesh = dust_mesh
		trail.amount = 18
		trail.lifetime = .79
		trail.direction = Vector3.UP
		trail.spread = 66.
		trail.gravity = Vector3.UP*.43
		trail.initial_velocity_min = .48
		trail.initial_velocity_max = 1.45
		trail.color_ramp = Gradient.new()
		trail.color_ramp.colors = PackedColorArray([Color.WHITE, Color.TRANSPARENT])
		trail.position = Vector3(rays[i].position.x,-y+.11,rays[i].position.z)
		add_child(trail)
		dust.append(trail)
	_batch(self)
	_batch(nose)
	for pivot in wheels: _batch(pivot.get_child(0))

func _mark(pt: Vector3, f: Vector3):
	if marks.size()<88:
		var node := _box(self,Vector3.ZERO,Vector3(.21,.006,1.),rubber)
		node.top_level = true
		node.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marks.append(node)
	var mark := marks[mark_index]
	mark_index = (mark_index+1)%88
	mark.global_position = pt+Vector3.UP*.021
	mark.look_at(pt+f)
	mark.scale.z = maxf(.36,linear_velocity.length()*3.2/Engine.physics_ticks_per_second)

func _process(_dt):
	# A soft contact patch for the district's flat road plane.
	var pose := get_global_transform_interpolated()
	contact_shadow.visible = pose.origin.y < spec.height+.7
	contact_shadow.position = Vector3(pose.origin.x,.049,pose.origin.z)
	contact_shadow.rotation.y = pose.basis.get_euler().y
	stop.emission_energy_multiplier = 6. if braking or handbrake else 1.55
	for i in 2:
		blink[i].emission_energy_multiplier = 4. if steer*(2*i-1)>.55 and Time.get_ticks_msec()%700<360 else 0.
	smoke.emitting = skid>.1 and loose[2]+loose[3]<1.
	for i in 2:
		dust[i].emitting = !wet and loose[i+2]>.35 and linear_velocity.length_squared()>8.
	_finish()

# Combine fixed detail per material in each independently moving module.
func _batch(parent: Node3D):
	var batches := {}
	for part in parent.get_children():
		if part is MeshInstance3D and part.mesh is BoxMesh:
			var mat = part.material_override
			if !batches.has(mat):
				var t := SurfaceTool.new()
				t.begin(Mesh.PRIMITIVE_TRIANGLES)
				batches[mat] = t
			batches[mat].append_from(part.mesh,0,part.transform)
			part.queue_free()
	for mat in batches:
		_mesh(parent,batches[mat].commit(),Vector3.ZERO,mat)
