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
var glazing := ShaderMaterial.new()
var storm := true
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
	_mount_body()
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
	if storm != car.wet:
		storm = car.wet
		glazing.set_shader_parameter("storm",storm)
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

const BODIES = [
	preload("res://assets/vehicles/vela.glb"),
	preload("res://assets/vehicles/kestrel.glb"),
	preload("res://assets/vehicles/atlas.glb")
]

# Templates are imported once per model. The finish and light state are unique.
func _mount_body():
	var model: Node3D = BODIES[kind].instantiate()
	add_child(model)
	nose = model.get_node("Fascia")
	glazing.shader = preload("res://assets/vehicles/glazing.gdshader")
	glazing.set_shader_parameter("hifi",1. if RenderingServer.get_current_rendering_method()=="forward_plus" else 0.)
	blink = [_mat("ff940e",.1,.1),_mat("ff940e",.1,.1)]
	var dynamic := {"Enamel":paint, "Wheel":trim, "Brake":stop,
		"Right":blink[1],"Left":blink[0],"Glazing":glazing}
	for part in model.get_children():
		for i in part.mesh.get_surface_count():
			var key = part.mesh.surface_get_material(i).resource_name
			if key in dynamic: part.set_surface_override_material(i,dynamic[key])
	var templates := [model.get_node("WheelTemplate"),model.get_node("DiscTemplate"),model.get_node("ClampTemplate")]
	for ray in rays:
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.position = ray.position
		wheels.append(pivot)
		# Child 0 spins at physical wheel speed. The caliper only steers.
		var rotor := Node3D.new()
		pivot.add_child(rotor)
		var left := ray.position.x<0
		for i in templates.size():
			var part := templates[i].duplicate() as MeshInstance3D
			var fixed := i==2
			var parent := pivot if fixed else rotor
			parent.add_child(part)
			part.position = Vector3.ZERO
			part.rotation.y = PI if left else 0.
			if i>0:
				# Brakes are occluded behind the rim at the gameplay camera scale.
				part.visibility_range_end = 16.
				part.visibility_range_end_margin = 1.
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for template in templates: template.queue_free()
