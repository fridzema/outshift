extends "res://district/geometry.gd"
# Greyhaven | metres, north -Z. Batch static details by footprint.
signal shattered(id,location)
var props=preload("res://district/props.gd").new(self)
var crates=props.crates
var benches=props.benches
var night=true
var quality=true
var street=ShaderMaterial.new()
var pool=[]
var population=preload("res://district/traffic.gd").new(self)
var traffic=population.traffic
var focus=Vector3.ZERO
var traffic_velocity=Vector3.ZERO
var traffic_center=Vector3.ZERO
var active_npcs:
	get:return population.active_npcs
var active_traffic:
	get:return population.active_traffic
const MotorWorks=preload("res://district/motor_works.gd")
const STATIONS=MotorWorks.STATIONS
const INDOOR=MotorWorks.INTERIOR.STATIONS

func under_cover(point:Vector3) -> bool:
	return absf(point.x)<12. and point.z>9. and point.z<27.

func reset_props():
	props.reset()

func restore_crates(ids):
	props.restore_crates(ids)

func prop(x,z,kind):
	props.spawn(x,z,kind)

func fracture(other,body):
	props.fracture(other,body)

func _physics_process(dt):
	population.step(dt,traffic_center,traffic_velocity,quality)

func roads():
	solid(0,-.3,-16,428,.6,428).add_to_group("pavement")
	var mesh=MeshInstance3D.new()
	mesh.mesh=PlaneMesh.new()
	mesh.mesh.size=Vector2(428,428)
	add_child(mesh)
	mesh.position.z=-16
	street.shader=preload("res://pavement.gdshader")
	var noise=NoiseTexture2D.new()
	noise.noise=FastNoiseLite.new()
	noise.noise.frequency=.085
	noise.seamless=true
	street.set_shader_parameter("grain",noise)
	var yard=preload("res://surface.gd").YARD
	var center=yard.get_center()
	street.set_shader_parameter("yard",Vector4(center.x,center.y,yard.size.x*.5,yard.size.y*.5))
	mesh.material_override=street
	for i in range(-2,3):
		for j in range(-2,3):
			start(90*i,90*j-16)
			for side in [-1,1]:
				for k in range(11,46,6):
					box(side*k,.017,0,3,.025,.13,"dfc286")
					if not (i==0 and ((j==0 and side==1) or (j==1 and side==-1))):
						box(0,.017,side*k,.13,.025,3,"dfc286")
				for k in range(-6,7,1):
					box(k,.018,side*8,.52,.025,2.45,"c2c7bc")
					box(side*8,.018,k,2.45,.025,.52,"c2c7bc")
				for m in [-1,1]:
					box(side*6.6,.017,m*27,.12,.018,34,TRIM)
					box(m*27,.017,side*6.6,34,.018,.12,TRIM)
					# Short curb runs leave the driveways, bevels and crosswalks flush.
					for offset in [12.5,17.5,22.5,27.5]:
						box(m*offset,.029,side*7.13,4.963,.067,.25,"858985")
						if not (i==0 and ((j==0 and m==1) or (j==1 and m==-1))):
							box(side*7.13,.029,m*offset,.25,.067,4.963,"858985")
					for axis in [-1,1]:
						var across=side*6.86
						var along=m*10.83
						box(along if axis>0 else across,.012,across if axis>0 else along,.94 if axis>0 else .22,.018,.22 if axis>0 else .94,IRON)
					lamp(m*10,side*10,GOLD if m==side else "acdfff")
			var original=batches
			var intersection=group
			for axis in 2:
				start(90*i,90*j-16)
				signals.append(group)
				group.visible=axis==0
				for sign_dir in [-1,1]:
					box(sign_dir*10,3.8,sign_dir*10,.46,.56,.47,RED if axis else CYAN,true)
					box(sign_dir*10,3.8,-sign_dir*10,.46,.56,.47,CYAN if axis else RED,true)
				flush(55)
			group=intersection
			batches=original
			if i<2:lamp(44,-8,"ffbd7d")
			if j<2 and not (i==0 and j==0):lamp(8,44,"88d5ff")
			flush()
	for s in [-1,1]:
		solid(s*199,1,-16,1,2,400)
		solid(0,1,-16+s*199,400,2,1)
		start(0,-16)
		box(s*199,.65,0,1,1.3,400,TRIM)
		box(0,.65,s*199,400,1.3,1,TRIM)
		flush(500)

func district():
	MotorWorks.new(self).forecourt()
	var sites=preload("res://district/destinations.gd").new(self)
	sites.drift_pad()
	sites.petrol()
	sites.salvage_yard()
	for i in range(-2,2):
		for j in range(-2,2):
			if j==0 and i>=-1: continue
			if j==-1 and i in [-1,0]:continue
			var x=45+90*i
			var z=29+90*j
			if i==-2:
				for n in 10:
					container(x-21+(n%3)*20,z-27+floor(n/3.)*5,0,["33758a","a54e36","8d9745"][n%3])
				building(x,z+19,61,24,10,"537183","DOCK     /     "+str(j+4))
			elif j==1:
				for s in [-1,1]:
					for t in [-1,1]:
						building(x+17*s,z+t*20,28,21,rng.randi_range(10,21),["865b42","55515e","ae9275","657982"][rng.randi()%4],["HARBOR HOTEL","LAUNDRETTE","DINER","CENTRAL BANK"][(s+1)+int((t+1)/2)])
				for n in 8:tree(x-30+n*8,z+33)
			else:
				building(x-13,z-17,37,25,12,"875e49","FOUNDRY")
				building(x+22,z+3,18,56,8,"527682")
				building(x-9,z+21,39,14,7,"666566","OFFSHORE")
				for k in 3:
					start(x-30+6*k,z-23)
					box(0,11,0,2.6,22,2.6,"795856")
					for n in 4:box(0,21-n*2,0,2.64,.8,2.64,TRIM)
					box(0,22.2,0,.45,.4,.45,RED,true)
					flush(160)
			for k in 7:prop(x-28+6*k,z-33,k)

var hifi:=RenderingServer.get_current_rendering_method()=="forward_plus"

func settings():
	street.set_shader_parameter("wet",1. if night else 0.)
	street.set_shader_parameter("hifi",1. if hifi else 0.)
	neon.emission_energy_multiplier=(3.4 if hifi else 2.1) if night else .2
	for i in trees.size(): trees[i].visible=quality or i%2==0
	for l in pool:l.visible=false
	if night: refresh_lights()
	else:street.set_shader_parameter("count",0)

var hidden_until={}
var tick=0
var signals=[]

func _process(_dt):
	var camera=get_viewport().get_camera_3d()
	if camera==null:return
	var o=camera.global_position
	var ray=-camera.global_basis.z
	if ray.y>=-.01:return
	focus=o+ray*(-o.y/ray.y)
	cutaway(o,focus)
	tick+=1
	if not night or tick%6!=1:return
	refresh_lights()

func cutaway(eye:Vector3,aim:Vector3):
	for b in blocks:
		# Protect the actor independently of the velocity-biased look-ahead.
		# Grow the release volume and hold briefly across small camera reversals.
		var bounds:AABB=b[1].grow(.72 if b[0].visible else 1.18)
		if bounds.intersects_segment(eye,traffic_center)!=null or bounds.intersects_segment(eye,aim)!=null:
			b[0].visible=false
			hidden_until[b[0]]=population.clock+.16
		elif not b[0].visible and (get_tree().paused or population.clock>=hidden_until.get(b[0],0.)):
			b[0].visible=true

func refresh_lights():
	lamps.sort_custom(func(a,b):return a[0].distance_squared_to(focus)<b[0].distance_squared_to(focus))
	var positions=PackedVector3Array()
	var colors=PackedVector3Array()
	positions.resize(6)
	colors.resize(6)
	var count=6 if quality else 4
	# Forward+ clusters lights cheaply: light every nearby lamp, mirror only the closest six in the shader.
	var lit=mini(pool.size() if quality else 10,lamps.size())
	var reach=62. if hifi else 34.
	for i in lit:
		var l=pool[i]
		var d=lamps[i][0].distance_to(focus)
		l.visible=d<reach
		l.position=lamps[i][0]+(Vector3(0,-.5,0) if hifi else Vector3.ZERO)
		l.light_color=lamps[i][1]
		l.light_energy=(5. if hifi else 3.6)*(1.-smoothstep(reach*.45,reach,d))
	for i in range(lit,pool.size()):pool[i].visible=false
	for i in count:
		var l=pool[i]
		positions[i]=l.position
		var tint=l.light_color.srgb_to_linear()
		colors[i]=Vector3(tint.r,tint.g,tint.b)*l.light_energy*.36
	street.set_shader_parameter("lights",positions)
	street.set_shader_parameter("tints",colors)
	street.set_shader_parameter("count",count)

func _ready():
	rng.seed=707
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.roughness=.54
	paint.metallic=.15
	neon.vertex_color_use_as_albedo=true
	neon.vertex_color_is_srgb=true
	neon.emission_enabled=true
	neon.emission=Color.WHITE
	neon.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
	roads()
	district()
	harbor()
	for x in [-135,-45,45,135]:
		for z in [-151,-61,29,119]:
			if z==29 and abs(x)==45:continue
			population.commuter(x,z,false)
			population.commuter(x,z,true)
			population.commuter(x,z,true)
	for i in 24 if hifi else 6:
		# Forward+: downward cones under the lamp head, so the fixture itself is not blown out.
		var l:Light3D=SpotLight3D.new() if hifi else OmniLight3D.new()
		l.physics_interpolation_mode=PHYSICS_INTERPOLATION_MODE_OFF
		if hifi:
			l.rotation.x=-PI*.5
			l.spot_range=16.
			l.spot_angle=64.
			l.spot_attenuation=.8
			l.light_specular=.12
		else:
			l.omni_range=15.
			l.omni_attenuation=1.3
		l.light_size=.4
		add_child(l)
		pool.append(l)
	settings()

func harbor():
	var mesh=MeshInstance3D.new()
	mesh.mesh=PlaneMesh.new()
	mesh.mesh.size=Vector2(1000,1000)
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("213e54")
	mat.roughness=.21
	mat.metallic=.6
	mesh.material_override=mat
	mesh.position=Vector3(0,-2,-16)
	add_child(mesh)
	for z in [-160,-65,30,125]:
		start(-192,z)
		for s in [-1,1]:
			box(0,7,s*8,2,14,2,"b6502b")
			box(0,1,s*8,3,2,3,IRON)
			solid(-192,7,z+s*8,3,14,3)
			box(0,13,s*8,2.3,.5,2.3,GOLD,true)
			box(0,21,s*4,.08,11,.08,IRON)
		box(0,14,0,2,2,18,"b6502b")
		box(-10,16,0,36,2,3,"c06639")
		box(0,21,0,2,10,2,"b6502b")
		box(0,26,0,.45,.45,.45,RED,true)
		box(4,17,0,5,4,5,IRON)
		box(4,18,0,5.1,1.3,5.1,"909fb5")
		for n in 14:
			box(-25+1.6*n,16,0,.09,2.1,3.21,IRON)
		for t in [-1,1]:
			box(-23,11,t*1.25,.085,9,.085,IRON)
			box(-23,6,t*1.25,4,.21,.21,GOLD)
		flush(120)
