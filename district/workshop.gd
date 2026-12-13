extends RefCounted

# Full-scale industrial fitout, separate from the cutaway roof. Keep the centre
# clear through the shutter and past the lift so even Atlas can drive straight in.
const STATIONS={
	"Inspect":Vector2(2.65,16), "Parts":Vector2(-7.6,22.7),
	"Tires":Vector2(-8.4,14), "Repair":Vector2(0,23.1), "Detail":Vector2(8.5,17)
}
const OXIDE="a03925"
const CORAL="f27838"
const WHITE="e6e2d2"
const MID="445865"
const DARK="182733"
const BLACK="0d141a"
const COOL="69e4e6"
const WARM="ffb870"

var w
var rounds=[]
var reels=[]
var drums=[]

func _init(world):
	w=world

func build():
	w.start(0,0)
	# Two-tone enamel blockwork survives cutaway at skirting height.
	for s in [-1,1]:
		w.box(11.82*s,.49,18,.3,.98,18,MID)
		w.box(11.82*s,1.01,18,.33,.06,18,CORAL)
		w.box(7.325*s,.49,9,9.35,.98,.44,MID)
		w.box(7.325*s,1.01,9,9.35,.06,.48,CORAL)
		for i in 5:
			var z=10+i*3.93
			w.box(11.63*s,.72,z,.19,1.44,.2,DARK)
			w.box(11.61*s,1.45,z,.24,.048,.3,WHITE,true)
	w.box(0,1.54,26.8,23.5,3.08,.32,"53646a")
	w.box(0,.58,26.6,23.5,1.16,.11,MID)
	w.box(0,1.18,26.6,23.5,.1,.13,CORAL)
	for i in 34:
		var x=(i-16.5)*.665
		w.box(x,2.54,26.6,.6,.81,.11,DARK)
		w.box(x,2.54,26.53,.55,.72,.036,"577e8b",i%7==3)
		w.box(x,2.63,26.49,.55,.035,.04,MID)
	w.box(0,3.09,26.77,24,.12,.58,DARK)
	# Fluorescent rails and fabricated truss retain a strong outline with the roof off.
	for j in 17:
		var x=(j-8)*1.354
		w.box(x,3.49,26.77,1.24,.058,.14,MID)
		for s in [-1,1]:
			var r=Basis(Vector3.BACK,s*.47).scaled_local(Vector3(.73,.056,.113))
			w.batches[0].append([Transform3D(r,Vector3(x-s*.32,3.292,26.72)),Color(MID)])
		if j%4==0:w.box(x,3.051,26.46,1.26,.058,.09,WHITE,true)
	inspection()
	stores()
	service()
	wash()
	fluid_room()
	for id in STATIONS:
		var p:Vector2=STATIONS[id]
		var color=WARM if p.x<0 else COOL
		w.stencil(id.to_upper(),p.x,.035,p.y,color,.0052,PI)
		for s in [-1,1]:
			w.box(p.x+s*.99,.019,p.y,.044,.016,.59,color)
			w.box(p.x+s*.89,.019,p.y+.29,.24,.017,.041,color)
	for i in 4:
		var p=Vector3([-6.8,0.,6.8,0.][i],4.,[18.,15.,18.,23.][i])
		w.lamps.append([p,Color(["ffca8e","aeeaff","94d7ff","ffe1b9"][i])])
	w.flush(49)
	# Tire and hose geometry is shared across all shelves.
	var mesh=TorusMesh.new()
	mesh.rings=18
	mesh.ring_segments=8
	mesh.outer_radius=.343
	mesh.inner_radius=.198
	batch(mesh,rounds)
	mesh=TorusMesh.new()
	mesh.rings=26
	mesh.ring_segments=6
	mesh.outer_radius=.42
	mesh.inner_radius=.387
	batch(mesh,reels)
	var cylinder=CylinderMesh.new()
	cylinder.radial_segments=18
	cylinder.rings=1
	cylinder.top_radius=.32
	cylinder.bottom_radius=.32
	cylinder.height=1.
	batch(cylinder,drums)

func batch(mesh,transforms):
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.mesh=mesh
	m.use_colors=true
	m.instance_count=transforms.size()
	for i in transforms.size():
		m.set_instance_transform(i,transforms[i][0])
		m.set_instance_color(i,Color(transforms[i][1]))
	var instance=MultiMeshInstance3D.new()
	instance.multimesh=m
	instance.material_override=w.paint
	instance.visibility_range_end=38
	w.group.add_child(instance)

func inspection():
	for s in [-1,1]:
		# Flush steel channels on a floor-level hydraulic inspection stand.
		var x=s*.86
		w.box(x,.021,16,.68,.028,5.64,DARK)
		w.box(x,.044,16,.56,.021,5.48,MID)
		for i in 22:w.box(x,.057,13.4+i*.247,.52,.008,.036,DARK)
		for end in [-1,1]:
			w.box(x,.05,16+end*2.91,.68,.025,.17,CORAL)
			w.box(x,.057,16+end*2.76,.65,.03,.041,WHITE)
		w.box(s*.34,.021,16,.065,.022,4.52,COOL,true)
		w.box(s*1.43,.017,16,.04,.019,6.45,CORAL)
		# Low bollards at opposite corners leave doors and foot access clear.
		x=s*1.84
		var z=16.-s*2.49
		w.solid(x,.71,z,.47,1.42,.45)
		w.box(x,.09,z,.51,.18,.51,DARK)
		w.box(x,.84,z,.36,1.5,.38,OXIDE)
		w.box(x,1.58,z,.42,.12,.42,CORAL)
		w.box(x,1.72,z,.36,.15,.36,COOL,true)
		w.box(x-s*.171,.91,z,.045,1.26,.25,BLACK)
		for k in 8:w.box(x,.28+k*.16,z-.194,.21,.03,.03,WHITE)
	# Diagnostic cart with a layered scope readout.
	w.solid(3.43,.71,17.4,1.1,1.42,.68)
	w.box(3.43,.64,17.4,1.04,1.08,.67,OXIDE)
	for i in 4:w.box(3.43,.38+i*.21,17.046,.92,.035,.063,WHITE)
	w.box(3.43,1.22,17.4,1.17,.094,.72,BLACK)
	w.box(3.43,1.56,17.62,.92,.61,.09,DARK)
	w.box(3.43,1.56,17.555,.83,.52,.046,"163b48")
	for i in 16:w.box(3.07+.047*i,1.56+.117*sin(i*1.1),17.523,.031,.083,.016,COOL,true)
	w.box(3.43,1.29,17.23,.67,.031,.21,MID)

func stores():
	# Racked take-offs mounted upright. Four tyres per divider.
	w.solid(-10.74,1.05,14,1.39,2.1,5.2)
	for j in 3:
		var y=.14+j*.81
		for s in [-1,1]:
			w.box(-10.74+s*.36,y,14,.11,.11,5.18,CORAL)
			for k in 3:w.box(-10.74+s*.37,1.02,14+2.53*(k-1),.072,2.04,.089,MID)
		if j==2:continue
		for i in 16:
			var origin=Vector3(-10.74,y+.38,11.73+i*.305)
			rounds.append([Transform3D(Basis(Vector3.RIGHT,PI*.5).scaled_local(Vector3(1.,1.62,1.)),origin),BLACK if i%2 else "1a2127"])
			if i%4==0:w.box(-10.39,y+.36,origin.z,.036,.14,.12,WHITE)
	for j in 5:
		rounds.append([Transform3D(Basis.IDENTITY.scaled_local(Vector3(1.,1.5,1.)),Vector3(-10.31,.11+j*.214,17.49)),BLACK])
	w.solid(-10.31,.55,17.49,.69,1.1,.69)
	# Numbered storage wall and rolling tool lockers.
	w.solid(-7.67,1.1,25.24,6.67,2.2,1.13)
	for col in 6:
		var x=-10.43+col*1.09
		w.box(x,1.1,25.24,1.075,2.2,1.12,DARK)
		for row in 4:
			var y=.32+row*.52
			w.box(x,y,24.67,1.,.46,.13,["985432",MID,"7c8f95"][ (row+col)%3 ])
			w.box(x,y+.096,24.59,.43,.037,.035,BLACK)
			w.box(x+.33,y-.085,24.59,.17,.061,.03,WHITE)
		w.box(x,2.23,25.24,1.085,.06,1.12,WARM,true)
	w.label("M W     /     STORES",-7.68,2.6,24.52,WHITE,.0052,PI)

func service():
	w.solid(0,1.,25.31,6.4,2.,1.45)
	w.box(0,1.03,25.31,6.4,.15,1.45,"bc8752")
	w.box(0,1.55,25.99,6.4,1.26,.14,DARK)
	w.box(0,2.23,25.81,6.51,.1,.64,BLACK)
	w.box(0,2.161,25.64,6.26,.05,.22,"ffca8e",true)
	for s in [-1,1]:
		w.box(s*2,.52,25.3,1.93,.89,1.25,OXIDE)
		for j in 5:w.box(s*2,.18+.162*j,24.65,1.81,.036,.07,"b6c4ca")
		for i in 12:
			var x=s*(.88+i*.176)
			w.box(x,1.71-i*.013,25.89,.058,.24+i*.034,.065,WHITE)
			w.box(x,1.82,25.89,.095,.15,.084,CORAL)
		for j in 3:w.box(s*.45,1.18+j*.117,25.29,.62,.074,.37,MID)
	w.label("GREYHAVEN      •      07",0,2.67,25.75,WARM,.006,PI)

func wash():
	# Porcelain tiles and a grated drain that falls towards the channel.
	for s in [-1,1]:
		w.box(7.+s*2.15,.017,17,.072,.022,10.96,COOL)
		w.box(7.,.017,17+s*5.48,4.37,.021,.071,COOL)
	w.box(7,.021,12.41,4.03,.024,.44,BLACK)
	for i in 39:w.box(5.08+i*.1,.041,12.41,.039,.028,.41,MID)
	w.solid(10.95,1.,17,1.39,2.,5.87)
	w.box(11.15,1.08,17,1.06,2.16,5.86,"274e62")
	for i in 3:
		var z=15.23+i*1.78
		w.box(10.58,1.9,z,.23,.06,1.55,COOL,true)
		for j in 4:
			reels.append([Transform3D(Basis(Vector3.BACK,PI*.5),Vector3(10.55-j*.047,1.13,z)),BLACK])
		w.box(10.43,1.14,z,.27,.12,.12,CORAL)
		w.box(10.37,.97,z+.53,.071,1.31,.07,WHITE)
		w.box(10.37,.77,z+.53,.08,.42,.084,CORAL)

func fluid_room():
	# Closed-loop reclaim skid at the wash drain, across from the dry stores.
	w.solid(7.84,.77,25.,6.15,1.54,2.1)
	w.box(7.84,.114,25.,6.14,.229,2.1,DARK)
	for i in 12:
		w.box(5.1+i*.5,.249,24.05,.26,.045,.36,CORAL,false,-.52)
	for i in 4:
		var x=8.14+i*.685
		for j in 2:
			var z=24.58+j*.76
			var barrel=Basis.IDENTITY
			drums.append([Transform3D(barrel,Vector3(x,.75,z)),OXIDE if j==0 else MID])
			for h in [.29,.55,.95,1.23]:
				drums.append([Transform3D(barrel.scaled_local(Vector3(1.035,.035,1.035)),Vector3(x,h,z)),DARK])
			drums.append([Transform3D(barrel.scaled_local(Vector3(.86,.06,.86)),Vector3(x,1.26,z)),MID])
			drums.append([Transform3D(barrel.scaled_local(Vector3(.18,.06,.18)),Vector3(x+.15,1.317,z)),WHITE])
			w.box(x,.748,z-.312,.19,.211,.041,WHITE)
	for i in 3:
		var x=5.28+.86*i
		drums.append([Transform3D(Basis.IDENTITY.scaled_local(Vector3(1.26,1.63,1.26)),Vector3(x,1.09,25.19)),"416d78"])
		for y in [.34,.75,1.57,1.84]:
			drums.append([Transform3D(Basis.IDENTITY.scaled_local(Vector3(1.32,.081,1.32)),Vector3(x,y,25.19)),DARK])
		w.box(x,1.17,24.805,.092,.68,.069,COOL,true)
		w.box(x,2.17,25.19,.132,.54,.132,CORAL)
		reels.append([Transform3D(Basis(Vector3.RIGHT,PI*.5).scaled_local(Vector3(.39,.75,.39)),Vector3(x,2.094,25.01)),OXIDE])
		w.box(x,2.096,25.01,.31,.033,.044,CORAL)
	w.box(7.82,2.48,25.19,5.69,.122,.114,"b4c3b9")
	w.box(10.61,1.87,25.19,.132,1.27,.113,"b4c3b9")
	w.box(8.81,1.921,25.14,2.14,.82,.16,DARK)
	w.label("WATER    /    03",8.81,1.921,25.04,COOL,.0034,PI)
	w.box(8.8,1.55,25.02,2.11,.05,.052,COOL,true)
