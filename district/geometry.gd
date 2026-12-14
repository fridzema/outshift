extends Node3D
# Shared architecture kit and static mesh batch builder.
var trees=[]
var lamps=[]
var blocks=[]
var neon=StandardMaterial3D.new()
var paint=StandardMaterial3D.new()
var rng=RandomNumberGenerator.new()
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
	if shop:
		# Continuous opening 5.3 metres wide through the middle roller shutter.
		solid(x,h*.5,z+d*.5-.16,w,h,.32)
		for s in [-1,1]:
			solid(x+s*(w*.5-.16),h*.5,z,.32,h,d)
			solid(x+s*7.325,h*.5,z-d*.5,9.35,h,.59)
	else:
		solid(x,h*.5,z,w,h,d)
	blocks.append([group,AABB(Vector3(x-w*.5,0,z-d*.5),Vector3(w,h+.7,d))])
	if shop:
		box(0,h*.5,d*.5-.16,w,h,.32,c)
		for s in [-1,1]:
			box(s*(w*.5-.16),h*.5,0,.32,h,d,c)
			box(s*7.325,h*.5,-d*.5,9.35,h,.45,c)
		box(0,h-.5*(h-3.85),-d*.5,5.4,h-3.85,.45,c)
	else:
		box(0,h*.5,0,w,h,d,c)
	box(0,h,0,w+.3,.23,d+.3,IRON)
	if not shop:box(0,1.1,0,w+.1,2.2,d+.1,"43535a")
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
			if not shop or side>0 or u!=0:box(u,h*.5,f,.18,h,.22,IRON)
			for row in range(5,int(h),3):
				box(u-1.42,row,f,2.48,1.6,.19,"162332")
				box(u-1.42,row,f+side*.11,2.14,1.35,.04,rng_pick(),rng.randf()<.28)
				box(u-1.42,row,f,.09,1.42,.32,IRON)
				box(u-1.42,row-.84,f,2.48,.13,.5,TRIM)
		if title!="":
			for j in [-1,0,1]:
				if shop and side<0 and j==0:continue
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
	# Lights live in world space; the post geometry stays local to the current block.
	lamps.append([(group.position if group else Vector3.ZERO)+Vector3(x,5,z),Color(c)])
	box(x,2.8,z,.14,5.6,.14,IRON)
	box(x,.49,z,.36,.98,.36,"697476")
	box(x,5.6,z,1.55,.18,.55,IRON)
	box(x,5.48,z,1.49,.12,.5,c,true)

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

var canopy:ArrayMesh

func tree(x,z):
	start(x,z)
	trees.append(group)
	var close=absf(x)<33. and absf(z+4.8)<.01
	if close:
		if not canopy:canopy=preload("res://district/canopy.gd").generate()
		var tree_mesh=MeshInstance3D.new()
		tree_mesh.mesh=canopy
		tree_mesh.rotation.y=x*1.516
		tree_mesh.scale=Vector3.ONE*(.93+.18*cos(x))
		tree_mesh.visibility_range_end=65
		group.add_child(tree_mesh)
		box(0,.083,0,1.72,.16,1.72,IRON)
		for s in [-1,1]:
			box(s*.81,.162,0,.114,.24,1.72,"98978b")
			box(0,.162,s*.81,1.72,.24,.114,"98978b")
		solid(x,.122,z,1.72,.244,1.72)
		solid(x,1.44,z,.32,2.88,.32)
	else:box(0,1.3,0,.28,2.6,.31,"564e44")
	# Consume the original draws for every tree to keep the district seed stable.
	for i in 22:
		var s=rng.randf_range(.66,1.6)
		var u=rng.randf_range(-1.25,1.25)
		var v=rng.randf_range(-1.25,1.25)
		var a=Basis(Vector3.UP,rng.randf()*6).rotated(Vector3.RIGHT,rng.randf())
		if close:continue
		batches[0].append([Transform3D(a.scaled_local(Vector3(s,s,s)),Vector3(u,4.7-abs(u)-abs(v),v)), Color(["455d48","556b41","788341","314b3d"][i%4])])
	flush(75)

# Ground and roof lettering is set above paint, below tyre contact shadows.
func stencil(text,x,y,z,tint,size,angle=0.):
	label(text,x,y,z,tint,size)
	var ink=group.get_child(-1)
	ink.rotation=Vector3(-PI*.5,angle,0.)
	ink.modulate=Color(tint)
	ink.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
