extends CharacterBody3D
var joints=[]
var phase=0.0
func piece(pos,size,color,parent=self):
	var m=MeshInstance3D.new()
	m.mesh=CapsuleMesh.new()
	m.mesh.radius=size.x
	m.mesh.height=size.y
	m.scale.z=size.z
	m.mesh.material=StandardMaterial3D.new()
	m.mesh.material.albedo_color=Color(color)
	parent.add_child(m)
	m.position=pos
	return m

func _ready():
	var collider=CollisionShape3D.new()
	collider.shape=CapsuleShape3D.new()
	collider.shape.radius=.29
	collider.shape.height=1.81
	add_child(collider)
	collider.position.y=.91
	floor_snap_length=.35
	piece(Vector3.UP*1.16,Vector3(.277,.81,.76),"cc5125")
	piece(Vector3.UP*1.61,Vector3(.16,.38,1),"ac7552")
	piece(Vector3.UP*1.74,Vector3(.176,.25,1),"152332")
	piece(Vector3(0,1.32,.16),Vector3(.19,.42,.55),"283949")
	for s in [-1,1]:
		for arm in [false,true]:
			var pivot=Node3D.new()
			add_child(pivot)
			joints.append(pivot)
			pivot.position=Vector3(s*(.29 if arm else .14),1.4 if arm else .86,0)
			piece(Vector3.DOWN*(.28 if arm else .37),Vector3(.091 if arm else .122,.65 if arm else .8,1),"be441d" if arm else "223040",pivot)
			piece(Vector3(0,-.606 if arm else -.75,-.065),Vector3(.098,.21,1 if arm else 1.65),"151923",pivot)

func walk(v,dt):
	velocity=velocity.move_toward(Vector3(v.x,velocity.y,v.z),dt*29)
	velocity.y-=dt*18
	move_and_slide()
	phase+=dt*v.length()*2.5
	if v.length()>.1:rotation.y=lerp_angle(rotation.y,atan2(-v.x,-v.z),minf(dt*14,1))
	for i in joints.size():
		joints[i].rotation.x=sin(phase)*minf(.86,v.length()*.18)*[1,-1,-1,1][i]
