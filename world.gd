extends Node3D
# Greyhaven | metres, north -Z. Batch static details by footprint.
signal shattered(id,location)
var crates={}
var benches=[]
var night=true
var quality=true
var rng=RandomNumberGenerator.new()
var paint=StandardMaterial3D.new()
var neon=StandardMaterial3D.new()
var street=ShaderMaterial.new()
var blocks=[]
var lamps=[]
var pool=[]
var traffic=[]
var trees=[]
var chunks={}
var group:Node3D
var batches=[[],[]]
const IRON="273541"
const TRIM="97afb6"
const GOLD="f2ac42"
const CYAN="40ede4"
const RED="ff5438"

func start(x,z):
	group=Node3D.new()
	add_child(group)
	group.position=Vector3(x,0,z)
	batches=[[],[]]

func box(x,y,z,w,h,d,c,lit=false,a=0.0):
	batches[int(lit)].append([Transform3D(Basis(Vector3.UP,a).scaled_local(Vector3(w,h,d)),Vector3(x,y,z)),Color(c)])

func flush(limit=105):
	for i in 2:
		var b=batches[i]
		if b.is_empty(): continue
		var m=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.use_colors=true
		m.mesh=BoxMesh.new()
		m.instance_count=b.size()
		for j in b.size():
			m.set_instance_transform(j,b[j][0])
			m.set_instance_color(j,b[j][1])
		var batch=MultiMeshInstance3D.new()
		batch.multimesh=m
		batch.material_override=neon if i else paint
		batch.visibility_range_end=limit
		if i: batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(batch)

func shape(body,size):
	var s=CollisionShape3D.new()
	s.shape=BoxShape3D.new()
	s.shape.size=size
	body.add_child(s)

func solid(x,y,z,w,h,d):
	var body=StaticBody3D.new()
	add_child(body)
	body.position=Vector3(x,y,z)
	shape(body,Vector3(w,h,d))
	return body

func label(t,x,y,z,c,size=0.012,angle=0.0):
	var l=Label3D.new()
	group.add_child(l)
	l.text=t
	l.font_size=82
	l.outline_size=0
	l.pixel_size=size
	l.modulate=Color(c)*1.8
	l.modulate.a=1
	l.rotation.y=angle
	l.position=Vector3(x,y,z)
	l.visibility_range_end=65

func building(x,z,w,d,h,c,title="",shop=false):
	start(x,z)
	solid(x,h*.5,z,w,h,d)
	blocks.append([group,AABB(Vector3(x-w*.5,0,z-d*.5),Vector3(w,h+.7,d))])
	box(0,h*.5,0,w,h,d,c)
	box(0,h,0,w+.3,.23,d+.3,IRON)
	box(0,1.1,0,w+.1,2.2,d+.1,"43535a")
	for side in [-1,1]:
		var f=side*d*.5
		box(0,h+.25,f,w,.4,.19,TRIM)
		box(w*.5*side,h+.25,0,.2,.4,d,TRIM)
		box(w*.5*side,2.4,0,.15,.25,d,"ae613e")
		for n in range(1,int(d/3)):
			box(w*.5*side,h*.5,n*3-d*.5,.23,h,.19,IRON)
			box(w*.5*side,h-2,n*3-d*.5-1.42,.12,1.2,2.42,rng_pick())
		for n in range(1,int(w/3)):
			var u=n*3-w*.5
			box(u,h*.5,f,.18,h,.22,IRON)
			for row in range(5,int(h),3):
				box(u-1.42,row,f,2.48,1.6,.19,"162332")
				box(u-1.42,row,f+side*.11,2.14,1.35,.04,rng_pick(),rng.randf()<.28)
				box(u-1.42,row,f,.09,1.42,.32,IRON)
				box(u-1.42,row-.84,f,2.48,.13,.5,TRIM)
		if title!="":
			for j in [-1,0,1]:
				var u=j*6
				box(u,1.9,f,5.6,3.8,.34,IRON)
				box(u,1.85,f,5.1,3.65,.4,"426375" if shop else "667882")
				for n in 12:
					box(u,.3*n+.18,f,5.1,.035,.43,IRON)
				box(u,2.4,f,4.7,.53,.45,"80bac6",true)
				for k in [-1,0,1]:box(u+k*1.25,2.4,f,.08,.56,.47,IRON)
			box(0,4.9,f,19.4,1.96,.6,"132431")
			label(title,0,4.9,f+side*.33,CYAN if shop else GOLD,.017,PI if side<0 else 0)
			box(0,3.95,f,19,.1,1.1,CYAN if shop else GOLD,true)
	# Rooftop air handling, cable ducts and skylights
	for i in 4:
		var u=rng.randf_range(-w*.35,w*.35)
		var v=rng.randf_range(-d*.33,d*.33)
		box(u,h+.6,v,2,1,2,"76848a")
		box(u,h+1.12,v,1.75,.05,1.75,IRON)
		for j in 9: box(u,h+1.17,v-.78+j*.19,1.6,.04,.05,TRIM)
		box(u*.5,h+.2,v,abs(u)+.1,.21,.31,TRIM)
	box(0,h+.2,0,.3,.2,d,TRIM)
	flush()

func rng_pick():
	return ["416276","23354a","d0925c","99bbc1","304455"][rng.randi()%5]

func lamp(x,z,c):
	lamps.append([Vector3(x,5,z),Color(c)])
	box(x,2.8,z,.14,5.6,.14,IRON)
	box(x,.49,z,.36,.98,.36,"697476")
	box(x,5.6,z,1.55,.18,.55,IRON)
	box(x,5.48,z,1.49,.12,.5,c,true)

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

func container(x,z,y,c):
	start(x,z)
	solid(x,y+1.35,z,11.8,2.7,2.5)
	box(0,y+1.35,0,11.8,2.7,2.5,c)
	for side in [-1,1]:
		for i in 37:
			box(i*.31-5.6,y+1.35,side*1.25,.12,2.5,.1,c)
		for j in [-1,1]:
			box(side*5.9,y+1.35,j*.65,.12,2.55,.055,TRIM)
			box(side*5.9,y+1.35,j*1.2,.18,2.7,.15,IRON)
		box(0,y+1.35,side*1.33,4,.91,.08,IRON)
		label("NORTH   /   LINE",0,y+1.35,side*1.39,"f1efdf",.005,PI if side<0 else 0)
	flush(85)

func tree(x,z):
	start(x,z)
	trees.append(group)
	box(0,1.3,0,.28,2.6,.31,"564e44")
	for i in 22:
		var s=rng.randf_range(.66,1.6)
		var u=rng.randf_range(-1.25,1.25)
		var v=rng.randf_range(-1.25,1.25)
		var a=Basis(Vector3.UP,rng.randf()*6).rotated(Vector3.RIGHT,rng.randf())
		batches[0].append([Transform3D(a.scaled_local(Vector3(s,s,s)),Vector3(u,4.7-abs(u)-abs(v),v)), Color(["455d48","556b41","788341","314b3d"][i%4])])
	flush(75)

func forecourt():
	building(0,18,24,18,6.8,"455762","O U T S H I F T     /     0 7",true)
	start(0,0)
	# Work bays
	for side in [-1,1]:
		lamp(side*8,6,CYAN)
		lamp(side*8,-5,GOLD)
		for i in range(-5,7):
			box(side*6,.024,i,.22,.025,.62,GOLD)
		box(side*2,.021,.5,.12,.02,8,TRIM)
		box(side*4,.021,4.5,4,.02,.12,TRIM)
		box(side*7,.02,0,.55,.026,8,IRON)
		for i in 38:
			box(side*7,.037,i*.21-3.9,.51,.03,.044,TRIM)
		for i in 12:
			box(side*(8.5+i*.62),.015,3.8,.29,.02,2.2,GOLD,false,.5)
		for i in 4:
			box(side*(9+i*3),.015,-2,.12,.02,6,TRIM)
		# Neon canopy
		box(side*9.5,2.2,8.5,.37,4.4,.4,IRON)
		box(side*9.5,2.2,8.26,.15,4.4,.06,CYAN,true)
		box(side*9.5,3.6,6.1,.19,.16,5.1,IRON)
		box(side*9.5,3.46,6.1,.1,.11,5,CYAN,true)
	# Painted industrial bay codes
	for k in 3:
		label("0"+str(k+1),k*4-4,.05,3.58,"d6b17c",.009)
		group.get_child(-1).rotation.x=-PI*.5
	label("GREYHAVEN      //      MOTOR WORKS",0,.055,-5.24,"efb462",.008)
	group.get_child(-1).rotation.x=-PI*.5
	flush()
	for s in [-1,1]:
		for i in 4: tree(s*(12+6*i),-4.8)
		for i in 4: prop(s*(7.4+i*.86),-3.2,0)
		prop(s*9,2,2)
		prop(s*11,2,3)
		prop(s*9,4,4)
		container(s*24,7,0,"c4472e")
		container(s*24,10,0,"147981")
	building(-25,25,17,18,12,"875d50","IRONWORKS")
	building(27,24,15,19,9,"457379")
	building(0,51,60,19,8,"67504a","GREYHAVEN   /   FREIGHT")

# Ground and roof lettering is set above paint, below tyre contact shadows.
func stencil(text,x,y,z,tint,size,angle=0.):
	label(text,x,y,z,tint,size)
	var ink=group.get_child(-1)
	ink.rotation=Vector3(-PI*.5,angle,0.)
	ink.modulate=Color(tint)
	ink.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func petrol():
	building(45,-85,29,14,6,"406471","GREYHAVEN   FUEL")
	# The canopy cuts away without hiding the islands or their collision bodies.
	start(45,-53)
	box(0,5,0,26,.76,13,"243645")
	box(0,5.21,0,26.2,.25,13.2,RED,true)
	box(0,4.7,0,26.2,.07,13.2,"fff2da",true)
	for side in [-1,1]:
		box(0,5.04,side*6.62,14,1.08,.14,"1a2734")
		label("G R E Y H A V E N    F U E L",0,5.04,6.71*side,"fff4e1",.009,PI if side<0 else 0)
		for j in 3:
			box(side*(8.4+j*.48),5.44,0,.25,.06,12.6,[GOLD,RED,"bd3922"][j],false,-.16)
		# Louvered heat exchangers and cap rails
		box(side*11.4,5.65,0,2.1,.54,6.3,"62767b")
		box(side*11.4,5.94,0,1.91,.05,6.01,IRON)
		for j in 19:box(side*11.4,6,-2.79+.31*j,1.85,.06,.085,TRIM)
		box(0,5.46,side*6.35,26,.17,.18,TRIM)
		for x in [-9,0,9]:
			box(x,4.6,side*3,2,.15,1,"fceede",true)
			lamps.append([Vector3(45+x,4,-53+side*3),Color("ffe7c0")])
	# Twin amber and vermilion chevrons, repeated on the forecourt.
	for side in [-1,1]:
		box(0,5.43,side*3.4,12,.06,.08,"9eabaa")
		for j in 2:
			box(-.68+j*1.72,5.46,side*1.11,1.08,.08,2.78,RED if j else GOLD,false,side*.56)
	stencil("GREYHAVEN",0,5.54,4.62,"ffeed0",.018)
	flush()
	blocks.append([group,AABB(Vector3(32,4,-60),Vector3(26,2,14))])

	start(45,-53)
	for x in [-9,0,9]:
		box(x,2.45,0,.6,4.9,.6,IRON)
		solid(45+x,2.4,-53,1.5,4.8,5.2)
		box(x,.16,0,1.5,.32,5.2,TRIM)
		box(x,.18,0,1.52,.12,5.22,GOLD)
		for side in [-1,1]:
			box(x,1,side*1.5,1.1,1.8,.85,RED)
			box(x,1.35,side*1.5,1.13,.53,.88,IRON)
			box(x,1.46,side*1.5,.7,.25,.91,CYAN,true)
			box(x,1.93,side*1.5,1.2,.14,.95,"f4e3bf")
			box(x,2.71,side*.32,.36,2.16,.055,"ffbc69",true)
			for k in [-1,1]:
				box(x+.58*k,1.13,side*1.5,.07,1.27,.14,IRON)
				box(x+.62*k,.89,side*1.5,.07,.45,.17,GOLD)
				box(x+.52*k,.67,side*2.35,.13,.93,.13,GOLD)
				box(x+.52*k,1,side*2.35,.14,.1,.14,IRON)
		for k in 6:
			box(x,.012,-3.3-.56*k,1.84,.014,.19,GOLD,false,-.32)
	for side in [-1,1]:
		for i in 4:
			box(side*(4.5+9*i),.014,-16,.11,.015,8,"dbd8cb")
		box(side*4.5,.013,0,.13,.015,15.2,"d6d5bd")
	flush(75)
	fuel_apron()

func fuel_apron():
	start(45,-42)
	# Paint stays outside the delivery ring, apart from the stop box corners.
	for side in [-1,1]:
		for k in [-1,1]:
			box(side*1.93,.014,k*2.77,.81,.018,.12,"faf4dd")
			box(side*2.28,.014,k*2.36,.12,.018,.84,"faf4dd")
		box(side*5.96,.014,.34,.14,.016,8.8,GOLD)
		box(side*6.98,.014,.34,.14,.016,8.8,GOLD)
		for i in 10:
			box(side*6.48,.014,-3.58+i*.87,1.16,.016,.22,GOLD,false,-side*.54)
		for i in 2:
			box(.83*side,.014,9.52+i*1.92,2.18,.016,.75,RED if i else GOLD,false,-side*.57)
		for i in 5:
			box(side*4.86,.014,5.9+i*1.87,.17,.012,1.03,"ecdbc0")
			box(side*8.15,.016,5.92+i*1.61,.12,.016,1.07,"fff2b0",true)
	# Slim monolith on the forecourt margin. All entrance lanes remain open.
	var x=10.4
	var z=9.7
	box(x,.29,z,3.54,.56,1.22,IRON)
	box(x,2.83,z,2.92,5.28,.59,"162739")
	box(x,4.86,z,3.03,1.26,.62,"ae331f")
	box(x,5.55,z,3.06,.1,.63,GOLD,true)
	for side in [-1,1]:
		box(x+side*1.51,2.88,z,.09,5.24,.64,RED,true)
		box(x,3.83,z+side*.31,2.5,.06,.04,TRIM)
		for j in 3:
			box(x,1.23+.82*j,z+side*.31,2.49,.045,.04,"6a8087")
	label("GH   /   24",x,4.89,z+.34,"fff2e1",.006)
	label("95    1.89
98    2.09
D      1.79",x,2.56,z+.34,"ffab48",.0054)
	lamps.append([Vector3(45+x,3.4,-42+z),Color("ff732a")])
	stencil("G R E Y H A V E N    F U E L",0,.039,6.82,"ffe5ad",.009)
	flush(78)

const VIOLET="9554ea"
const ACID="d4f853"
const CHALK="d3dbd3"

func drift_pad():
	start(135,29)
	for r in [10,23,29]:
		for i in 84:
			var a=TAU*i/84
			# Break the circles at the west gate to leave a clear receiving lane.
			if r>10 and sin(a)<0 and abs(r*cos(a))<6.:continue
			box(r*sin(a),.018,r*cos(a),r*.078,.02,.18,ACID if r==23 else TRIM,false,a)
			if r==29 and i%7<3:
				box((r+.61)*sin(a),.018,(r+.61)*cos(a),r*.074,.02,.69,VIOLET,false,a)
	for i in 14:
		var a=TAU*i/14
		box(5*sin(a),.018,5*cos(a),1,.02,3,TRIM,false,a)
	stencil("D C",0,.04,0,ACID,.024)
	for s in [-1,1]:
		for t in [-1,1]:
			lamp(29*s,29*t,VIOLET if t<0 else "ff8054")
			for i in 9:
				box((10+3*i)*s,.42,33*t,2.99,.84,.6,VIOLET if i%2 else TRIM)
			solid(135+22*s,.42,29+33*t,27,.84,.6)
	flush()
	for i in 12:
		var a=TAU*i/12
		prop(135+15*sin(a),29+15*cos(a),0)
	for i in [-1,1]:container(135+i*18,-6,0,"514294")
	drift_entry()
	drift_tower()

func drift_entry():
	start(113,29)
	# Checker strip, painted pit box and slanted crew emblem.
	for j in 3:
		for i in 14:
			box(-10+j*.53,.015,(i-6.5)*.53,.52,.014,.52,CHALK if (i+j)%2 else IRON)
	for side in [-1,1]:
		box(-6,.015,side*5.42,14,.014,.19,ACID)
		box(-6,.015,side*5.83,14,.014,.39,VIOLET)
		for k in [-1,1]:
			box(k*2.82,.015,side*1.58,.12,.014,.71,CHALK)
			box(k*2.34,.015,side*1.89,1,.014,.12,CHALK)
		for j in 2:
			box(-6.3-j*1.16,.015,side*.65,.39,.014,1.6,ACID,false,-side*.55)
		# Lightweight floodlight trusses outside the 12 m approach.
		var z=7.1*side
		box(-11,.18,z,1.35,.36,1.35,IRON)
		for offset in [-1,1]:
			box(-11+offset*.32,2.26,z,.11,4.42,.16,TRIM)
		for k in 7:
			box(-11,.64+k*.52,z,.74,.08,.23,IRON)
		box(-11,4.64,z,1.79,1.02,.52,IRON)
		for i in 3:
			for j in 2:
				box(-11+(i-1)*.52,4.44+j*.41,z,.43,.33,.55,"d7b4ff",true)
		box(-11,2.32,z,.55,3.2,.32,VIOLET,true)
		lamps.append([Vector3(102,4.44,29+z),Color("b78bff")])
		for i in 4:
			box(-8.2+i*2.3,.018,z,1.58,.021,.12,VIOLET,true)
	for i in 3:
		box(-4.88+i*.64,.014,-7.95,.49,.016,1.94,VIOLET if i==0 else ACID,false,.37)
	stencil("D R I F T   C R E W",1.14,.039,-7.95,"e0ebc8",.013)
	stencil("P I T    /    0 1",-5.1,.039,8,"e0ebc8",.008)
	flush(80)

func drift_tower():
	# Container-top timing booth, supported entirely by the existing container.
	start(117,-6)
	box(0,2.85,0,11.8,.3,2.52,IRON)
	box(0,4.17,0,10.43,2.43,2.23,"273542")
	box(0,4.38,0,10.63,1.24,2.32,"426075")
	for i in 7:
		box(-5.1+i*1.7,4.4,0,.12,1.24,2.38,IRON)
	box(0,5.45,0,11.28,.29,2.48,VIOLET,true)
	box(0,5.73,0,11.33,.16,2.54,IRON)
	box(0,3.17,0,10.44,.09,2.25,ACID,true)
	box(0,1.62,1.44,10.98,1.73,.11,IRON)
	label("D R I F T   C R E W    /    0 1",0,1.64,1.51,ACID,.009)
	for side in [-1,1]:
		box(side*4.63,5.91,0,.13,4.28,.14,TRIM)
		box(side*4.63,8.1,0,.18,.21,.18,RED,true)
		box(side*4.63,6.62,0,1.24,1.21,.86,IRON)
		for i in 3:
			box(side*4.63,6.23+i*.4,0,1,.27,.87,"e1cbff",true)
		lamps.append([Vector3(117+side*4.63,6.43,-4),Color("d8b8ff")])
	flush(95)
	blocks.append([group,AABB(Vector3(111,2.7,-7.3),Vector3(12,5.4,2.6))])

var crate_origins={}

func restore_crates(destroyed):
	# Only rebuild from known district positions, never from untrusted save data.
	for id in crate_origins.keys():
		var origin=crate_origins[id]
		if id in destroyed:
			if crates.has(id):
				crates[id].queue_free()
				crates.erase(id)
		elif not crates.has(id):
			prop(origin.x,origin.z,2)
		else:
			var body=crates[id]
			body.transform=Transform3D(Basis(),origin)
			body.linear_velocity=Vector3.ZERO
			body.angular_velocity=Vector3.ZERO
			body.sleeping=true
			body.reset_physics_interpolation()
	for piece in get_tree().get_nodes_in_group("crate_debris"):
		if piece.get_parent()==self:piece.queue_free()

func prop(x,z,kind):
	start(x,z)
	var size=Vector3(.43,.69,.43)
	match kind:
		0: # cone
			box(0,-.3,0,.43,.09,.43,IRON)
			for j in 6:
				var s=.31-.04*j
				box(0,j*.1-.208,0,s,.1,s,"f55b1f" if j%2==0 else "f9eee2")
		1: # barrier
			size=Vector3(2,1,.48)
			box(0,.15,0,2,.43,.12,"c04c28")
			for i in 5:box(-.82+.4*i,.15,0,.17,.44,.14,TRIM)
			for i in [-1,1]:
				box(i*.82,0,0,.08,1,.12,IRON)
				box(i*.82,-.46,0,.31,.08,.48,IRON)
		2: # crate
			size=Vector3.ONE*1.16
			box(0,0,0,1.1,1.1,1.1,"955736")
			for s in [-1,1]:
				for i in [-1,1]:
					box(.5*i,0,s*.55,.11,1.1,.08,"cf9956")
					box(0,.5*i,s*.55,1.1,.11,.08,"cf9956")
					box(.5*i,.5*s,0,.15,.15,1.11,"cf9956")
		3: # bin
			size=Vector3(1.7,1.2,1.1)
			box(0,0,0,1.62,1,1,"247774")
			box(0,.5,0,1.7,.17,1.1,IRON)
			box(0,.15,0,.55,.31,1.03,GOLD)
		4: # roller cabinet
			size=Vector3(1.2,1,.66)
			box(0,0,0,1.17,.9,.63,"ae2f21")
			box(0,.44,0,1.2,.11,.66,IRON)
			for i in 5:box(0,.26-.14*i,0,1,.04,.65,TRIM)
		5: # pallet
			size=Vector3(1.2,.2,1)
			for i in 7:box(0,.063,.42-.14*i,1.2,.07,.11,"af8d62")
			for i in [-1,0,1]:box(i*.49,-.036,0,.1,.128,1,"7d593d")
		6: # sign
			size=Vector3(.65,2.4,.36)
			box(0,0,0,.07,2.4,.07,TRIM)
			box(0,.83,0,.65,.65,.1,RED)
			box(0,.83,0,.54,.11,.11,"ffffff")
		7: # freestanding yard fence
			size=Vector3(3.9,2.1,.42)
			for s in [-1,1]:
				box(1.9*s,0,0,.08,2.1,.08,IRON)
				box(0,.94*s,0,3.8,.08,.08,IRON)
				box(1.9*s,-1,0,.24,.1,.42,TRIM)
			for i in 18:box(i*.2-1.7,0,0,.025,1.9,.025,TRIM)
	flush(75)
	var body=RigidBody3D.new()
	add_child(body)
	body.mass=[3,17,25,62,47,10,19,24][kind]
	body.position=Vector3(x,size.y*.5+.005,z)
	body.sleeping=true
	shape(body,size)
	group.reparent(body,false)
	group.position=Vector3.ZERO
	if kind==4:benches.append(body)
	if kind==2:
		var id="crate_%d_%d"%[x,z]
		crate_origins[id]=body.position
		crates[id]=body
		body.set_meta("stock",id)
		body.contact_monitor=true
		body.max_contacts_reported=3
		body.body_entered.connect(fracture.bind(body))

func fracture(other,body):
	if other is RigidBody3D and other.linear_velocity.length()>5 and not body.is_queued_for_deletion():
		var id=body.get_meta("stock")
		crates.erase(id)
		shattered.emit(id,body.position)
		body.queue_free()
		for i in 7:
			start(0,0)
			box(0,0,0,1,.11,.23,"aa774c")
			flush()
			var b=RigidBody3D.new()
			add_child(b)
			b.add_to_group("crate_debris")
			b.position=body.position+Vector3.UP*i*.15
			b.linear_velocity=other.linear_velocity*.5+Vector3(rng.randf_range(-3,3),3,rng.randf_range(-3,3))
			shape(b,Vector3(1,.11,.23))
			group.reparent(b,false)
			get_tree().create_timer(7).timeout.connect(b.queue_free)

func salvage_yard():
	building(-55,-86,42,14,8,"865342","TIDE   /   SALVAGE")
	for i in 7:prop(-70+4*i,-27,7)
	for i in 6:
		for j in 3:
			prop(-69+i*6,-50-j*4,[2,3,5][j])
		container(-72+19*(i%3),-33-4*floor(i/3.),0,"a65935")
	# Leave the lanes between the gate, crate rows and salvage office clear.
	for i in 4:
		wreck_stack(-17,-52-i*3.3,1+i%3,i)
	wreck_stack(-64,-60,2,2)
	wreck_stack(-56,-60,3,1)
	start(-45,-61)
	lamp(-30,-14,GOLD)
	lamp(3,-14,GOLD)
	lamp(-12,14,GOLD)
	lamp(28,14,GOLD)
	for i in 6:
		for side in [-1,1]:
			box(-24+i*6+side*2,.03,6,.12,.02,12,"bb9452")
			box(-24+i*6+side*1.6,.03,12,.9,.02,.1,"bb9452")
	flush()
	# The gantry spans the entry. Only its legs obstruct vehicles.
	start(-26,-32)
	for side in [-1,1]:
		var x=side*5.8
		solid(-26+x,2.7,-32,.96,5.4,1.8)
		box(x,.38,0,.96,.76,1.8,IRON)
		box(x,3,0,.64,5.35,.72,"a84c2b")
		box(x,3,0,.19,5.35,.8,"522f23")
		for i in 5:box(x,.2+i*.33,0,1,.14,1.85 if i<2 else .81,GOLD)
		box(x,5.9,0,.21,.24,.21,RED,true)
		box(0,5.7,side*.54,13.2,.11,.08,GOLD,true)
		label("TIDE    /    SALVAGE",0,5.04,side*.55,GOLD,.015,PI if side<0 else 0)
	box(0,5,0,13,1.43,1,IRON)
	box(0,4.27,0,12,.08,.54,"ffe493",true)
	lamps.append([Vector3(-26,4.1,-32),Color("ffb259")])
	flush()
	blocks.append([group,AABB(Vector3(-32.5,4.22,-32.6),Vector3(13,1.7,1.2))])

func wreck_stack(x,z,count,variant):
	start(x,z)
	var rust=["a54a28","3a675f","baa15f","5c342e"]
	for level in count:
		var y=.42+level*1.14
		var c=rust[(variant+level)%4]
		var offset=.22 if level%2 else -.22
		box(offset,y,0,4.64,.72,1.84,c)
		box(offset,y+.06,0,4.71,.15,1.88,"503b31")
		box(offset+.22,y+.45,0,2.42,.43,1.68,"1f2c32")
		box(offset+.22,y+.71,0,2.36,.1,1.68,c)
		box(offset-1.68,y+.36,0,1.2,.05,1.48,IRON)
		for s in [-1,1]:
			box(offset-1.7,y+.45,s*.49,.3,.16,.31,"4a4646")
			for a in [-1,1]:
				box(offset+.22+a*1.07,y+.52,s*.81,.18,.39,.09,c)
				box(offset+a*1.5,y-.1,s*.92,.66,.47,.12,"242125")
				box(offset+a*1.5,y-.1,s*.99,.28,.26,.05,"826653")
			box(offset+.3,y+.55,s*.84,.12,.3,.08,c)
	flush(70)
	var h=count*1.14
	solid(x,h*.5,z,4.95,h,2)
	blocks.append([group,AABB(Vector3(x-2.5,0,z-1),Vector3(5,h,2))])

func district():
	forecourt()
	drift_pad()
	petrol()
	salvage_yard()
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

func commuter(x,z,walking):
	start(0,0)
	var body=AnimatableBody3D.new()
	body.sync_to_physics=false
	# Pedestrians can block the walking controller but never act as concrete
	# bollards under a suspension ray. They yield at vehicle crossings.
	if walking:
		body.collision_layer=2
		body.collision_mask=0
	shape(body, Vector3(.46,1.66,.46) if walking else Vector3(1.82,1.42,4.22))
	if walking:
		var coat=["ce6539","6394aa","d0b272","954441"][rng.randi()%4]
		box(0,.27,0,.49,.59,.32,coat)
		box(0,.68,0,.33,.32,.32,"b58967")
		box(0,.83,.03,.35,.15,.35,IRON)
		for s in [-1,1]:
			box(s*.265,.21,.03,.12,.58,.15,coat)
			box(s*.13,-.39,s*.08,.17,.81,.19,IRON)
	else:
		var c=["e6cd94","40516a","81797c","b34034","dee2db"][rng.randi()%5]
		box(0,-.19,0,1.78,.57,4.18,c)
		box(0,-.01,-.03,1.81,.22,4,c)
		box(0,.31,.16,1.58,.46,2.52,"233745")
		box(0,.55,.18,1.51,.13,2.16,c)
		box(0,-.27,-2.1,.89,.26,.06,IRON)
		for s in [-1,1]:
			box(.62*s,-.14,-2.1,.44,.17,.08,"ffedc9",true)
			box(.62*s,-.14,2.1,.47,.16,.08,RED,true)
			box(.77*s,.34,.1,.1,.45,.12,IRON)
			for t in [-1,1]:
				box(.82*s,-.44,1.36*t,.3,.54,.59,"14181b")
				box(.825*s,-.44,1.36*t,.31,.31,.34,TRIM)
	flush(70)
	group.reparent(body,false)
	var path=Curve3D.new()
	var r=36.8 if walking else 42.
	var y=.84 if walking else .71
	for k in 5:
		var a=(k%4)*PI/2
		var m=Vector3(-r,y,-r).rotated(Vector3.UP,-a)
		var prev=Vector3(0,0,1).rotated(Vector3.UP,-a)
		var next=Vector3(1,0,0).rotated(Vector3.UP,-a)
		if k>0: path.add_point(m+prev*6,Vector3.ZERO,-prev*3.4)
		if k<4:path.add_point(m+next*6,-next*3.4)
	var dist=rng.randf()*path.get_baked_length()
	body.position=Vector3(x,0,z)+path.sample_baked(dist)
	add_child(body)
	var probe=RayCast3D.new()
	body.add_child(probe)
	probe.target_position=Vector3(0,0,-1.4 if walking else -7)
	traffic.append({avoid=Vector3.ZERO,body=body,path=path,walk=walking,origin=Vector3(x,0,z),dist=dist,probe=probe,v=0.,speed=rng.randf_range(1.1,1.8) if walking else rng.randf_range(6.5,10.)})

var traffic_velocity=Vector3.ZERO
var traffic_center=Vector3.ZERO
var focus=Vector3.ZERO
var active_npcs=0
var active_traffic=0
var clock=0.
func _physics_process(dt):
	clock+=dt
	var new_phase=fmod(clock,14.)>7.
	if phase!=new_phase:
		phase=new_phase
		for i in signals.size():signals[i].visible=(i%2==int(phase))
	active_npcs=0
	active_traffic=0
	for n in traffic:
		var body=n.body
		var active=body.position.distance_squared_to(traffic_center)<(4225 if quality else 2025)
		if active!=body.visible:
			body.visible=active
			body.collision_layer=(2 if n.walk else 1) if active else 0
			n.probe.enabled=active
		if not active:
			# Keep distant agents dormant until the player approaches their block
			if n.origin.distance_squared_to(traffic_center)>14400:continue
		elif n.walk:
			active_npcs+=1
		else:
			active_traffic+=1
		var stop=active and n.probe.is_colliding()
		var p=body.position-n.origin
		if not n.walk and active:
			var vertical=abs(body.basis.z.z)>.94
			var approach=p.dot(-body.basis.z)
			if approach>29 and approach<32 and (fmod(clock,14.)>7)==vertical:
				stop=true
		n.v=move_toward(n.v,0. if stop else n.speed,dt*(13 if stop else 3))
		n.dist=fmod(n.dist+dt*n.v,n.path.get_baked_length())
		var pos=n.origin+n.path.sample_baked(n.dist)
		if active:
			var ahead=n.origin+n.path.sample_baked(fmod(n.dist+1.,n.path.get_baked_length()))
			if n.walk:
				var avoid=Vector3.ZERO
				var velocity=Vector3(traffic_velocity.x,0,traffic_velocity.z)
				if velocity.length_squared()>4.:
					var from_car=pos-traffic_center
					from_car.y=0
					var t=clampf(from_car.dot(velocity)/velocity.length_squared(),0.,1.4)
					var separation=from_car-velocity*t
					if separation.length_squared()<9.:
						var side=velocity.normalized().cross(Vector3.UP)
						var direction=1. if separation.dot(side)>=0 else -1.
						avoid=side*direction*(3.-absf(separation.dot(side)))
				n.avoid=n.avoid.move_toward(avoid,dt*(4. if avoid!=Vector3.ZERO else 1.5))
				pos+=n.avoid
				ahead+=n.avoid
			body.look_at_from_position(pos,ahead)
			if n.walk: body.get_child(1).rotation.z=.055*sin(n.dist*5)
		else:body.position=pos

func settings():
	street.set_shader_parameter("wet",1. if night else 0.)
	neon.emission_energy_multiplier=2.1 if night else .2
	for i in trees.size(): trees[i].visible=quality or i%2==0
	for l in pool:l.visible=false
	if night: refresh_lights()
	else:street.set_shader_parameter("count",0)

var hidden_until={}
var tick=0
var signals=[]
var phase=false
func _process(_dt):
	var camera=get_viewport().get_camera_3d()
	if camera==null:return
	var o=camera.global_position
	var ray=-camera.global_basis.z
	if ray.y>=-.01:return
	focus=o+ray*(-o.y/ray.y)
	for b in blocks:
		# Protect the actor independently of the velocity-biased look-ahead.
		# Grow the release volume and hold briefly across small camera reversals.
		var bounds:AABB=b[1].grow(.72 if b[0].visible else 1.18)
		if bounds.intersects_segment(o,traffic_center)!=null or bounds.intersects_segment(o,focus)!=null:
			b[0].visible=false
			hidden_until[b[0]]=clock+.16
		elif not b[0].visible and clock>=hidden_until.get(b[0],0.):
			b[0].visible=true
	tick+=1
	if not night or tick%6!=1:return
	refresh_lights()

func refresh_lights():
	lamps.sort_custom(func(a,b):return a[0].distance_squared_to(focus)<b[0].distance_squared_to(focus))
	var positions=PackedVector3Array()
	var colors=PackedVector3Array()
	positions.resize(6)
	colors.resize(6)
	var count=6 if quality else 4
	for i in count:
		var l=pool[i]
		var d=lamps[i][0].distance_to(focus)
		l.visible=d<34.
		l.position=lamps[i][0]
		l.light_color=lamps[i][1]
		l.light_energy=3.6*(1.-smoothstep(15.,34.,d))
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
			commuter(x,z,false)
			commuter(x,z,true)
			commuter(x,z,true)
	for i in 6:
		var l=OmniLight3D.new()
		l.physics_interpolation_mode=PHYSICS_INTERPOLATION_MODE_OFF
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
