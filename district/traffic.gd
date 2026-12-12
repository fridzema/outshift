extends RefCounted

var world

func _init(district):
	world=district

func commuter(x,z,walking):
	world.start(0,0)
	var body=AnimatableBody3D.new()
	body.sync_to_physics=false
	# Pedestrians can block the walking controller but never act as concrete
	# bollards under a suspension ray. They yield at vehicle crossings.
	if walking:
		body.collision_layer=2
		body.collision_mask=0
	world.shape(body, Vector3(.46,1.66,.46) if walking else Vector3(1.82,1.42,4.22))
	if walking:
		var coat=["ce6539","6394aa","d0b272","954441"][world.rng.randi()%4]
		world.box(0,.27,0,.49,.59,.32,coat)
		world.box(0,.68,0,.33,.32,.32,"b58967")
		world.box(0,.83,.03,.35,.15,.35,world.IRON)
		for s in [-1,1]:
			world.box(s*.265,.21,.03,.12,.58,.15,coat)
			world.box(s*.13,-.39,s*.08,.17,.81,.19,world.IRON)
	else:
		var c=["e6cd94","40516a","81797c","b34034","dee2db"][world.rng.randi()%5]
		world.box(0,-.19,0,1.78,.57,4.18,c)
		world.box(0,-.01,-.03,1.81,.22,4,c)
		world.box(0,.31,.16,1.58,.46,2.52,"233745")
		world.box(0,.55,.18,1.51,.13,2.16,c)
		world.box(0,-.27,-2.1,.89,.26,.06,world.IRON)
		for s in [-1,1]:
			world.box(.62*s,-.14,-2.1,.44,.17,.08,"ffedc9",true)
			world.box(.62*s,-.14,2.1,.47,.16,.08,world.RED,true)
			world.box(.77*s,.34,.1,.1,.45,.12,world.IRON)
			for t in [-1,1]:
				world.box(.82*s,-.44,1.36*t,.3,.54,.59,"14181b")
				world.box(.825*s,-.44,1.36*t,.31,.31,.34,world.TRIM)
	world.flush(70)
	world.group.reparent(body,false)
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
	var dist=world.rng.randf()*path.get_baked_length()
	body.position=Vector3(x,0,z)+path.sample_baked(dist)
	world.add_child(body)
	var probe=RayCast3D.new()
	body.add_child(probe)
	probe.target_position=Vector3(0,0,-1.4 if walking else -7)
	traffic.append({avoid=Vector3.ZERO,body=body,path=path,walk=walking,origin=Vector3(x,0,z),dist=dist,probe=probe,v=0.,speed=world.rng.randf_range(1.1,1.8) if walking else world.rng.randf_range(6.5,10.)})

var traffic=[]
var phase=false
var active_npcs=0
var active_traffic=0
var clock=0.
func step(dt,traffic_center,traffic_velocity,quality):
	var signals=world.signals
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
