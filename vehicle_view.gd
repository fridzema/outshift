extends Node3D

# Render-only children. The chassis owns inputs, wheel contact and car.condition.
var car: RigidBody3D
var kind: int
var spec: Dictionary
var rays: Array[RayCast3D]
var wheels: Array[Node3D] = []
var contact_shadow: MeshInstance3D
var paint: StandardMaterial3D
var trim: StandardMaterial3D
var stop: StandardMaterial3D
var blink := []
var base: Color
var nose: Node3D
var marks: Array[Node3D] = []
var mark_index := 0
var rubber: StandardMaterial3D
var smoke: CPUParticles3D
var dust: Array[CPUParticles3D] = []

func mount(source):
	car = source
	kind = car.kind
	spec = car.spec
	rays = car.rays
	_build()
	refresh()

func refresh():
	base = Color(spec.color) if !car.mods[5] else Color(["eb4045","1dd8ac","486ec8"][kind])
	trim.albedo_color = Color("c2c6cf") if !car.mods[6] else Color("d69541")
	_finish()

func _finish():
	paint.albedo_color = base.lerp(Color("665949"),car.dirt*.73).darkened(.003*(100-car.condition[5]))
	paint.roughness = .21+car.dirt*.55
	nose.position.z = (100-car.condition[5])*.0027
	nose.rotation.x = (100-car.condition[5])*.002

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
	var y: float = spec.height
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
	rubber = _mat("121416")
	if kind==1:
		_kestrel()
	else:
		_procedural_body()
	for s in [-1.,1.]:
		var beam := SpotLight3D.new()
		nose.add_child(beam)
		beam.position = Vector3(s*.63,.12,-spec.length*.5-.07)
		beam.rotation.x = -.19
		beam.spot_angle = 33
		beam.spot_range = 17
		beam.light_energy = 5.
		beam.light_color = Color("dceeff")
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

func mark(pt: Vector3, f: Vector3):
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
	mark.scale.z = maxf(.36,car.linear_velocity.length()*3.2/Engine.physics_ticks_per_second)

func _process(_dt):
	# A soft contact patch for the district's flat road plane.
	var pose := get_global_transform_interpolated()
	contact_shadow.visible = pose.origin.y < spec.height+.7
	contact_shadow.position = Vector3(pose.origin.x,.049,pose.origin.z)
	contact_shadow.rotation.y = pose.basis.get_euler().y
	stop.emission_energy_multiplier = 6. if car.braking or car.handbrake else 1.55
	for i in 2:
		blink[i].emission_energy_multiplier = 4. if car.steer*(2*i-1)>.55 and Time.get_ticks_msec()%700<360 else 0.
	smoke.emitting = car.skid>.1 and car.loose[2]+car.loose[3]<1.
	for i in 2:
		dust[i].emitting = !car.wet and car.loose[i+2]>.35 and car.linear_velocity.length_squared()>8.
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


# The GLB is shared, but finish, lamps and rim overrides belong to this car.
func _kestrel():
	var model := preload("res://assets/vehicles/kestrel.glb").instantiate()
	add_child(model)
	nose = model.get_node("Fascia")
	var template: MeshInstance3D = model.get_node("WheelTemplate")
	blink = [_mat("ff940e",.1,.1),_mat("ff940e",.1,.1)]
	var dynamic := {"Enamel":paint, "Wheel":trim, "Brake":stop,
		"Right":blink[1],"Left":blink[0]}
	for part in model.get_children():
		for i in part.mesh.get_surface_count():
			var key = part.mesh.surface_get_material(i).resource_name
			if key in dynamic: part.set_surface_override_material(i,dynamic[key])
	for ray in rays:
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.position = ray.position
		wheels.append(pivot)
		var rotor := Node3D.new()
		pivot.add_child(rotor)
		var wheel := template.duplicate() as MeshInstance3D
		rotor.add_child(wheel)
		wheel.position = Vector3.ZERO
		wheel.rotation.y = PI if ray.position.x<0 else 0.
	template.queue_free()

func _procedural_body():
	var w: float = spec.width*.5
	var l: float = spec.length*.5
	var r: float = spec.radius
	var y: float = spec.height
	var roof: float = [.85,.735,1.08][kind]
	var rear: float = [l-.19,l-.76,.52][kind]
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
