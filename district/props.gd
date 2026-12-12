extends RefCounted

var world

func _init(district):
	world=district

# Crates may disappear and are rebuilt from their stable map IDs.
# Other physical props retain their node identity for audio and interactions.
var crate_origins={}
var crates={}
var benches=[]
var origins={}

func reset():
	for body in origins:
		restore_body(body,origins[body])
	restore_crates([])

func restore_body(body,pose):
	body.transform=pose
	body.force_update_transform()
	body.linear_velocity=Vector3.ZERO
	body.angular_velocity=Vector3.ZERO
	body.sleeping=true
	body.reset_physics_interpolation()

func restore_crates(destroyed):
	# Only rebuild from known district positions, never from untrusted save data.
	for id in crate_origins.keys():
		var origin=crate_origins[id]
		if id in destroyed:
			if crates.has(id):
				crates[id].queue_free()
				crates.erase(id)
		elif not crates.has(id):
			spawn(origin.x,origin.z,2)
		else:
			var body=crates[id]
			restore_body(body,Transform3D(Basis(),origin))
	for piece in world.get_tree().get_nodes_in_group("crate_debris"):
		if piece.get_parent()==world:piece.queue_free()

func spawn(x,z,kind):
	world.start(x,z)
	var size=Vector3(.43,.69,.43)
	match kind:
		0: # cone
			world.box(0,-.3,0,.43,.09,.43,world.IRON)
			for j in 6:
				var s=.31-.04*j
				world.box(0,j*.1-.208,0,s,.1,s,"f55b1f" if j%2==0 else "f9eee2")
		1: # barrier
			size=Vector3(2,1,.48)
			world.box(0,.15,0,2,.43,.12,"c04c28")
			for i in 5:world.box(-.82+.4*i,.15,0,.17,.44,.14,world.TRIM)
			for i in [-1,1]:
				world.box(i*.82,0,0,.08,1,.12,world.IRON)
				world.box(i*.82,-.46,0,.31,.08,.48,world.IRON)
		2: # crate
			size=Vector3.ONE*1.16
			world.box(0,0,0,1.1,1.1,1.1,"955736")
			for s in [-1,1]:
				for i in [-1,1]:
					world.box(.5*i,0,s*.55,.11,1.1,.08,"cf9956")
					world.box(0,.5*i,s*.55,1.1,.11,.08,"cf9956")
					world.box(.5*i,.5*s,0,.15,.15,1.11,"cf9956")
		3: # bin
			size=Vector3(1.7,1.2,1.1)
			world.box(0,0,0,1.62,1,1,"247774")
			world.box(0,.5,0,1.7,.17,1.1,world.IRON)
			world.box(0,.15,0,.55,.31,1.03,world.GOLD)
		4: # roller cabinet
			size=Vector3(1.2,1,.66)
			world.box(0,0,0,1.17,.9,.63,"ae2f21")
			world.box(0,.44,0,1.2,.11,.66,world.IRON)
			for i in 5:world.box(0,.26-.14*i,0,1,.04,.65,world.TRIM)
		5: # pallet
			size=Vector3(1.2,.2,1)
			for i in 7:world.box(0,.063,.42-.14*i,1.2,.07,.11,"af8d62")
			for i in [-1,0,1]:world.box(i*.49,-.036,0,.1,.128,1,"7d593d")
		6: # sign
			size=Vector3(.65,2.4,.36)
			world.box(0,0,0,.07,2.4,.07,world.TRIM)
			world.box(0,.83,0,.65,.65,.1,world.RED)
			world.box(0,.83,0,.54,.11,.11,"ffffff")
		7: # freestanding yard fence
			size=Vector3(3.9,2.1,.42)
			for s in [-1,1]:
				world.box(1.9*s,0,0,.08,2.1,.08,world.IRON)
				world.box(0,.94*s,0,3.8,.08,.08,world.IRON)
				world.box(1.9*s,-1,0,.24,.1,.42,world.TRIM)
			for i in 18:world.box(i*.2-1.7,0,0,.025,1.9,.025,world.TRIM)
	world.flush(75)
	var body=RigidBody3D.new()
	world.shape(body,size)
	body.mass=[3,17,25,62,47,10,19,24][kind]
	body.position=Vector3(x,size.y*.5+.005,z)
	body.sleeping=true
	world.group.reparent(body,false)
	world.group.position=Vector3.ZERO
	world.add_child(body)
	body.set_meta("prop_kind",kind)
	if kind!=2: origins[body]=body.transform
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
		world.shattered.emit(id,body.position)
		body.queue_free()
		for i in 7:
			world.start(0,0)
			world.box(0,0,0,1,.11,.23,"aa774c")
			world.flush()
			var b=RigidBody3D.new()
			world.add_child(b)
			b.add_to_group("crate_debris")
			b.position=body.position+Vector3.UP*i*.15
			b.linear_velocity=other.linear_velocity*.5+Vector3(world.rng.randf_range(-3,3),3,world.rng.randf_range(-3,3))
			world.shape(b,Vector3(1,.11,.23))
			world.group.reparent(b,false)
			world.get_tree().create_timer(7).timeout.connect(b.queue_free)
