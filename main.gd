extends Node3D
const Fleet=preload("src/gameplay/fleet.gd")
const Market=preload("src/gameplay/market.gd")
const names=["Vela Compact","Kestrel R320","Atlas Utility"]
var quality_fps=60 if OS.has_feature("macos") else 30
var life=preload("career.gd").new()
const TireShop=preload("res://tire_shop.gd")
var network=preload("res://src/network.gd").new()
var checkpoints=preload("res://src/persistence/checkpoints.gd").new()
var state=life.data
var nav=preload("navigation.gd").new()
var pad=preload("controls.gd").new()
var ui=preload("cockpit.gd").new()
var audio=preload("sound.gd").new()
var pilot=preload("pilot.gd").new()
var cam=Camera3D.new()
var env=Environment.new()
var sun=DirectionalLight3D.new()
var rain=CPUParticles3D.new()
var cars=[]
var drops=[]
var world
var index=1
var yaw=-.43
var zoom=1.
var shake=0.
var debug=false
var notice=""
var expiry=0.
var ring=MeshInstance3D.new()
var capture=OS.get_cmdline_user_args().has("capture")
var frames=0
var closing=false

func _ready():
	process_mode=PROCESS_MODE_ALWAYS
	cam.physics_interpolation_mode=PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	cam.environment=env
	cam.fov=49
	cam.far=240
	add_child(sun)
	sun.rotation_degrees=Vector3(-46,-32,0)
	sun.shadow_enabled=true
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.fog_enabled=true
	env.glow_enabled=true
	env.glow_intensity=.65
	env.adjustment_enabled=true
	env.adjustment_contrast=1.09
	cinematic()
	rain.mesh=BoxMesh.new()
	rain.mesh.size=Vector3(.009,.34,.009)
	rain.mesh.material=StandardMaterial3D.new()
	rain.mesh.material.albedo_color=Color(.7,.85,1,.34)
	rain.mesh.material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents=Vector3(20,3,20)
	rain.direction=Vector3(.16,-1,0)
	rain.spread=3
	rain.initial_velocity_min=20
	rain.initial_velocity_max=24
	rain.cast_shadow=0
	rain.physics_interpolation_mode=PHYSICS_INTERPOLATION_MODE_OFF
	add_child(rain)
	ring.mesh=TorusMesh.new()
	ring.mesh.inner_radius=4.5
	ring.mesh.outer_radius=5.
	ring.mesh.material=glow(Color("54ffe3"))
	ring.physics_interpolation_mode=PHYSICS_INTERPOLATION_MODE_OFF
	add_child(ring)
	ring.visible=false
	world=load("res://world.gd").new()
	world.process_mode=PROCESS_MODE_PAUSABLE
	add_child(world)
	world.shattered.connect(salvage.bind(true),CONNECT_DEFERRED)
	pilot.process_mode=PROCESS_MODE_PAUSABLE
	pilot.position=Vector3(0,.2,4)
	pilot.collision_mask=3
	add_child(pilot)
	for k in 3:spawn_vehicle(k)
	add_child(audio)
	audio.attach_district(world)
	if audio.playing:get_tree().auto_accept_quit=false
	add_child(network)
	add_child(ui)
	checkpoints.enable(self)
	ui.init(self)
	if OS.has_feature("mobile"):state.touch=true
	defaults()
	restore()
	ui.menu("title")

func _notification(what):
	if not is_node_ready():return
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		ui.release_touch()
	if what==NOTIFICATION_APPLICATION_PAUSED:
		if network.practice:network.stop()
		checkpoints.suspend(self)
	elif what==NOTIFICATION_WM_CLOSE_REQUEST:
		if checkpoints.dirty:checkpoints.save(self)
		close_game()

func close_game():
	if closing:return
	closing=true
	await audio.shutdown()
	get_tree().quit()

func glow(col):
	var m=StandardMaterial3D.new()
	m.albedo_color=col
	m.emission_enabled=true
	m.emission=col
	m.emission_energy_multiplier=3
	return m

func spawn_vehicle(k:int):
	var c=load("res://car.gd").new()
	c.kind=Fleet.KINDS[k]
	c.set_meta("fleet_index",k)
	c.process_mode=PROCESS_MODE_PAUSABLE
	c.position=Vector3((k-1)*4,.85,0)
	add_child(c)
	cars.append(c)

func new_session(mode,confirmed=false):
	if checkpoints.exists(checkpoints.slot(mode)) and not confirmed:
		ui.menu("replace_"+mode)
		return
	checkpoints.select_mode(mode)
	reset_game(mode)
	checkpoints.save(self)

func load_session(mode,manual=false,legacy=""):
	var path=checkpoints.slot(mode,manual) if not legacy else legacy
	var loaded=preload("career.gd").new()
	if not path or not loaded.read_save(path) or loaded.data.mode!=mode:
		say("No valid "+mode+" save")
		ui.menu(ui.page)
		return
	life=loaded
	checkpoints.select_mode(mode)
	state=life.data
	checkpoints.settings(self,false)
	if OS.has_feature("mobile"):state.touch=true
	restore()
	ui.menu("")
	if manual or legacy:checkpoints.mark()
	say("Restored   /   "+mode.capitalize())

func leave_session():
	if checkpoints.dirty and not checkpoints.save(self):return
	checkpoints.active=false
	checkpoints.path=""
	notice=""
	ui.menu("title")

func tune_input(key):
	if key=="deadzone":
		pad.deadzone=.08 if pad.deadzone>.18 else pad.deadzone+.04
	else:
		pad.sensitivity=.7 if pad.sensitivity>1.25 else pad.sensitivity+.15
	checkpoints.settings(self,true)
	ui.menu(ui.page)

func inspect_owned(i):
	index=i
	ui.menu("build")

func trade_car(i,buy):
	var ok=Market.trade(self,i,buy)
	say(("Delivered to forecourt" if buy else "Sale completed") if ok else "Check cash, location and free parking")
	ui.menu("market")

func fit_part(key,sell=false):
	var c=selected()
	var ok=near_shop() and at_shop(c.position) and Fleet.transact(state,index,c,key,sell)
	if ok:checkpoints.save(self)
	say(("Sold spare" if sell else "Fitted   /   Previous unit stored") if ok else "Check cash or compatibility")
	ui.menu("build")

func at_shop(p):
	return Vector2(p.x,p.z).length()<14 or world.under_cover(p)

func garage_car():
	if car() and at_shop(car().position):return car()
	var best=null
	var distance=INF
	for c in cars:
		if not c.visible or not at_shop(c.position):continue
		var d=actor().position.distance_squared_to(c.position)
		if d<distance:
			distance=d
			best=c
	return best

func defaults():
	for k in 3:state.cars.append([[(k-1)*4,.85,0],0,[100.,100.,100.,100.,100.,100.],.22,[0,0,0,0,0,0,0,0]])
	state.drops=[["Board",[1,.45,4]],["Steel",[-7,.45,-8]],["Cloth",[10,.45,-6]],["Bearing",[-90,.45,-17]],["Rubber",[135,.45,29]]]

func vec(arr):return Vector3(arr[0],arr[1],arr[2])
func arr(p):return [p.x,p.y,p.z]
func car():return cars[int(state.seat)] if state.seat>=0 else null
func actor():return car() if car() else pilot
func flat():
	var p=actor().position
	return Vector2(p.x,p.z)
func navigate(key):
	if life.jobs.active or life.gate>=0:return
	nav.selected=key
	var arrived=nav.refresh(flat(),life.jobs,life.gate)
	ui.menu("")
	if arrived:say("Already at "+arrived)
	elif key:say("Route to "+nav.STOPS[key].client)
	else:say("Route cleared")

func goal():
	if life.jobs.active:return life.jobs.order().point
	if nav.selected and life.gate<0:return nav.STOPS[nav.selected].point
	return life.ROUTE[maxi(0,life.gate)]

func dispatch(id):
	checkpoints.mark()
	if not id:
		life.jobs.cancel()
		say("Delivery cancelled   /   Parts retained")
	elif not near_shop() or life.gate>=0:
		say("Finish the race and return to G")
	elif life.jobs.accept(id,state.bag):
		nav.clear()
		nav.refresh(flat(),life.jobs,life.gate)
		say("Stop at "+life.jobs.order().client+" for 1.5 seconds")
		ui.menu("")
		return
	else:say("Bring the part in your pack")
	ui.menu("deliveries")

func near_shop():return flat().length()<13 or world.under_cover(actor().position)
func selected():return cars[index]

func restore():
	nav.clear()
	state=life.data
	world.restore_crates(state.shattered)
	life.gate=-1
	life.chain=0
	while cars.size()<state.cars.size():spawn_vehicle(cars.size())
	while cars.size()>state.cars.size():
		var old=cars.pop_back()
		Market.set_active(old,false)
		old.queue_free()
	index=0 if state.mode=="career" else 1
	for k in cars.size():
		var c=cars[k]
		var rec=Fleet.record(state,k)
		Market.set_active(c,rec.status=="owned")
		Fleet.apply(rec,c)
		var v=state.cars[k]
		c.park(vec(v[0]),v[1])
		c.condition=v[2].duplicate()
		c.dirt=v[3]
		c.mods=v[4].duplicate()
		TireShop.apply(state,c)
		c.refresh()
	pilot.position=vec(state.pos)
	pilot.velocity=Vector3.ZERO
	pilot.reset_physics_interpolation()
	seat(int(state.seat))
	for b in drops:b.queue_free()
	drops.clear()
	for entry in state.drops:drop(entry[0],vec(entry[1]))
	settings()
	camera(1.,true)

func seat(k):
	life.jobs.dwell=0.
	state.seat=k
	for c in cars:c.occupied=(c==car())
	pilot.visible=k<0
	pilot.get_child(0).disabled=k>=0
	if k>=0:index=k

func save_game(path=life.PATH):
	if network.practice:return false
	state.pos=arr(pilot.position)
	state.cars.clear()
	for c in cars:state.cars.append([arr(c.position),c.rotation.y,c.condition,c.dirt,c.mods])
	state.drops.clear()
	for d in drops:state.drops.append([d.get_meta("key"),arr(d.position)])
	return life.write(path)

func reset_game(mode="sandbox"):
	var previous=state
	world.reset_props()
	life=preload("career.gd").new()
	state=life.data
	for key in ["touch","night","quality","assist"]:state[key]=previous[key]
	defaults()
	state.mode=mode
	state.fleet=Fleet.create(mode=="career")
	if mode=="career":
		state.cash=180
		state.cars.append(state.cars[1].duplicate(true))
		state.cars[0][0]=[0,.85,0]
		state.cars[1][2]=Fleet.HEALTH.duplicate()
		state.cars[1][3]=.94
		state.cars[3][4][5]=1
	restore()
	ui.menu("")
	say("Vela keys   /   Collect the Board, then race for $250" if mode=="career" else "Sandbox   /   All three cars unlocked")

# Forward+ (Metal/Vulkan) gets screen-space reflections on the wet streets, contact shadows, bounced light and
# volumetric rain haze. Compatibility keeps the original lighter path.
var hifi:=RenderingServer.get_current_rendering_method()=="forward_plus"
func cinematic():
	if not hifi:return
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=1.3
	env.tonemap_white=6.
	env.ssr_enabled=true
	env.ssr_max_steps=72
	env.ssr_fade_in=.12
	env.ssr_fade_out=2.2
	env.ssr_depth_tolerance=.35
	env.ssao_enabled=true
	env.ssao_radius=1.4
	env.ssao_intensity=2.2
	env.ssao_power=1.6
	env.ssil_enabled=true
	env.ssil_radius=4.
	env.ssil_intensity=.9
	env.glow_intensity=.55
	env.glow_bloom=0.
	for level in 7:env.set_glow_level(level,[0.,1.,.8,.4,.1,0.,0.][level])
	env.glow_hdr_threshold=1.6
	env.glow_hdr_scale=1.6
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_saturation=1.18
	env.adjustment_contrast=1.14
	# A dim night sky that only feeds reflections and ambient, so paint, glass and chrome have something to mirror.
	var sky_mat=ProceduralSkyMaterial.new()
	sky_mat.sky_top_color=Color("0b1424")
	sky_mat.sky_horizon_color=Color("3d5a80")
	sky_mat.ground_horizon_color=Color("2a3b52")
	sky_mat.ground_bottom_color=Color("0a0f18")
	sky_mat.sun_angle_max=1.
	env.sky=Sky.new()
	env.sky.sky_material=sky_mat
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	var vp=get_viewport()
	vp.msaa_3d=Viewport.MSAA_4X
	vp.screen_space_aa=Viewport.SCREEN_SPACE_AA_SMAA
	sun.shadow_blur=1.4
	sun.light_angular_distance=.6
	RenderingServer.directional_shadow_atlas_set_size(8192,true)

func settings():
	var night=state.night
	env.background_color=Color("213553" if night else "bed5de")
	env.fog_light_color=env.background_color
	env.fog_density=.009 if night else .002
	if hifi:
		env.volumetric_fog_enabled=false
		env.volumetric_fog_density=.0045 if night else .0012
		env.volumetric_fog_albedo=Color("8fb4e8") if night else Color("e8eef2")
		env.volumetric_fog_length=90.
		env.volumetric_fog_ambient_inject=0.
		env.volumetric_fog_anisotropy=.6
		env.fog_density=.005 if night else .001
		env.ambient_light_energy*=1.35
		var sky_mat=env.sky.sky_material
		sky_mat.sky_horizon_color=Color("3d5a80") if night else Color("a9c4dc")
		sky_mat.sky_top_color=Color("0b1424") if night else Color("5d86b8")
		sky_mat.ground_horizon_color=Color("2a3b52") if night else Color("8a9aa8")
		sun.light_energy*=1.5
	env.ambient_light_color=Color("91b9ed" if night else "c3daff")
	env.ambient_light_energy=.36 if night else .54
	sun.light_color=Color("94beff" if night else "ffe0aa")
	sun.light_energy=.24 if night else .83
	sun.directional_shadow_max_distance=72 if state.quality else 39
	rain.amount=1400 if state.quality else 520
	rain.emitting=night
	world.night=night
	world.quality=state.quality
	world.settings()
	for c in cars:
		c.assists=state.assist
		c.wet=night
	get_viewport().scaling_3d_scale=1. if state.quality else .75
	Engine.max_fps=quality_fps if state.quality else 60

func toggle(k):
	state[k]=!state[k]
	checkpoints.settings(self,true)
	settings()
	ui.menu(ui.page)

func drop(key,p):
	var b=RigidBody3D.new()
	b.process_mode=PROCESS_MODE_PAUSABLE
	b.set_meta("key",key)
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(.52,.3,.38)
	b.add_child(shape)
	var m=MeshInstance3D.new()
	m.mesh=BoxMesh.new()
	m.mesh.size=shape.shape.size
	m.mesh.material=glow(Color("dc901e"))
	b.add_child(m)
	var l=Label3D.new()
	l.text=key
	l.font_size=42
	l.pixel_size=.007
	l.billboard=1
	l.position.y=.62
	b.add_child(l)
	add_child(b)
	b.position=p
	b.reset_physics_interpolation()
	drops.append(b)

func say(msg):
	notice=msg
	expiry=3.
	audio.tone=.12

func item(k,op):
	var ok=false
	match op:
		"make":ok=life.craft(k)
		"drop":
			ok=life.change(k,-1)
			if ok:drop(k,actor().position+actor().basis.x*(1.9 if car() else .8)+Vector3.UP*.5)
		"Store","Take":ok=life.transfer(k,op=="Store")
		_:ok=life.trade(k,op=="Buy")
	if ok:checkpoints.mark()
	say(op+"  /  "+k if ok else "Check stock, space or cash")
	var offset=ui.panel.get_parent().scroll_vertical
	ui.menu("pack")
	ui.panel.get_parent().set_deferred("scroll_vertical",offset)

func fit_tires(key):
	var ok=near_shop() and selected().visible and at_shop(selected().position) and TireShop.swap(state,selected(),key)
	say("Tires installed   /   Previous set stored" if ok else "Check cash or location")
	if ok:checkpoints.save(self)
	ui.menu("tires")

func install(i):
	if not selected().visible or not at_shop(selected().position) or not near_shop():return
	if state.mode=="career" and selected().condition[0]<=0 and i in [8,10]:
		say("Seized engine   /   Fit a replacement first")
		ui.menu("build")
		return
	var done=life.service(selected(),i)
	say("Service complete" if done else "Check funds or condition")
	if done:
		Fleet.log_event(Fleet.record(state,index),"Service "+life.COMPONENTS[i-10] if i>=10 else ("Wash" if i==9 else ("Overhaul" if i==8 else life.PARTS[i])))
		checkpoints.save(self)
	if done and i==9:burst(selected().position+Vector3.UP*2,true)
	ui.menu("shop")
func cycle():
	for j in cars.size():
		index=(index+1)%cars.size()
		if selected().visible and at_shop(selected().position):break
	ui.menu("shop")

func closest(list,dist):
	var best=null
	for b in list:
		if not b.visible:continue
		var d=actor().position.distance_to(b.position)
		if d<dist:
			dist=d
			best=b
	return best

func salvage(id,p,broken=false):
	if network.practice:return
	checkpoints.mark()
	if broken:
		if world.crates.has(id):return # Restored before the deferred signal arrived.
		if not id in state.shattered:state.shattered.append(id)
	if id in state.opened:return
	state.opened.append(id)
	var k=["Steel","Rubber","Oil","Filter","Bearing","Bolt","Wire","Board"][id.hash()%8]
	drop(k,p+Vector3.UP*1.1)

func context():
	for key in world.INDOOR:
		if flat().distance_to(world.INDOOR[key])<2.:return key
	for key in world.STATIONS:
		if flat().distance_to(world.STATIONS[key])<2.:return key
	if closest(world.benches,1.9):return "Bench"
	for id in world.crates:
		var b=world.crates[id]
		if is_instance_valid(b) and not id in state.opened and b.position.distance_to(pilot.position)<2.2:return id
	return ""

func prompt():
	if network.practice:
		var desk={"Inventory":"Fleet and dismantling","Service":"Press and fabrication"}.get(context(),"") if network.room_view else ""
		return "E    "+desk if desk else "P / Use   Network     •     Practice only"
	if notice:return notice
	if car() and life.gate>=0:return "R  Cancel run     Space  Handbrake     T  Tow"
	if car() and life.jobs.active:return "M  Map     I  Delivery     Space  Handbrake"
	if car():return "E  Exit     M  Map     R  Race     "+("G  Workshop" if near_shop() else "T  Tow to G")
	var b=closest(drops,2.)
	if b:return "E   Collect "+b.get_meta("key")
	var use=context()
	if use in world.STATIONS or use in world.INDOOR:return "E    "+use+" station"
	if use=="Bench":return "E    Workbench & locker"
	if use:return "E    Search crate"
	var c=closest(cars,4.7)
	return ("E   Drive "+names[c.kind] if c else "I   Inventory")+("     G   Workshop" if near_shop() else "")

func interact():
	if car():
		var c=car()
		if c.linear_velocity.length()>2:return
		for s in [-1,1]:
			var p=c.position+c.basis.x*1.65*s
			p.y=.32
			var query=PhysicsShapeQueryParameters3D.new()
			query.shape=pilot.get_child(0).shape
			query.transform=Transform3D(Basis(),p+Vector3.UP*.91)
			if get_world_3d().direct_space_state.intersect_shape(query).is_empty():
				c.throttle=0.
				c.steer=0.
				c.handbrake=true
				pilot.position=p
				pilot.reset_physics_interpolation()
				life.gate=-1
				life.chain=0
				seat(-1)
				checkpoints.mark()
				return
		say("Doors blocked")
	else:
		var b=closest(drops,2.)
		if b:
			var key=b.get_meta("key")
			if life.change(key,1):
				checkpoints.mark()
				if pilot.has_method("gesture"):pilot.gesture()
				drops.erase(b)
				b.queue_free()
				say("+ "+key)
			else:say("Pack full")
			return
		var use=context()
		if use in ["Inventory","Parts"]:return action("pack")
		if use in world.INDOOR:
			var target=garage_car()
			if not target:
				say("Park a car at Motor Works")
				return
			index=cars.find(target)
			ui.menu({"Inspect":"build","Repair":"shop","Tires":"tires","Detail":"wash"}[use])
			return
		if use=="Service":return action("shop")
		if use=="Wash":
			var nearby=garage_car()
			if nearby:
				index=cars.find(nearby)
				ui.menu("wash")
			else:say("Park a car at Motor Works")
			return
		if use=="Bench":return action("pack")
		if use:
			salvage(use,world.crates[use].position)
			say("Salvaged parts   /   E to collect")
			return
		var c=closest(cars,4.7)
		if c:
			seat(cars.find(c))
			checkpoints.mark()
			say(names[c.kind] if state.touch else names[c.kind]+"   /   W accelerate    S brake    R race")

func free_bay(c):
	# Check the full parking space down to the tires, including loose parts.
	var query=PhysicsShapeQueryParameters3D.new()
	query.shape=BoxShape3D.new()
	query.shape.size=Vector3(c.spec.width+.5,2.2,c.spec.length+.5)
	query.exclude=[c.get_rid()]
	var space=get_world_3d().direct_space_state
	for z in [-6,0]:
		for i in 3:
			var x=((c.kind+i)%3-1)*4
			query.transform=Transform3D(Basis(),Vector3(x,1.15,z))
			if not space.intersect_shape(query,1).is_empty():continue
			return Vector3(x,c.spec.height,z)
	return null

func tow(c):
	var bay=free_bay(c)
	if bay!=null:
		c.park(bay,0.)
		checkpoints.mark()
		life.gate=-1
		life.chain=0
		shake=0.
		camera(1.,true)
		say("Back at Motor Works" if state.touch else "Back at Motor Works   /   G  Workshop")
		return
	say("Garage bays occupied   /   Try again later")

func action(id):
	if ui.page=="online":
		if id=="pause":network.leave()
		return
	if network.practice:
		# Harbor room stations open the matching Network panel; commands still go through network.command.
		var desk={"Inventory":"Fleet","Service":"Works"}.get(context(),"") if network.room_view else ""
		if id=="use" and desk:
			network.stop()
			network.switch(desk)
			return
		if id in ["phone","pause","use","pack","shop","map"]:network.stop()
		if id=="tow":car().park(Vector3(0,.8,0),0.)
		return
	if not checkpoints.active and checkpoints.prefix:
		if id=="pause":ui.menu("title")
		return
	if id=="phone" and ui.page in ["","phone"]:
		ui.menu("phone" if not ui.page else "")
		return
	if id=="map" and ui.page in ["","map"]:
		ui.menu("" if ui.page=="map" else "map")
		return
	if id=="pause":
		ui.menu("pause" if !ui.page else "")
		return
	match id:
		"save":
			if not checkpoints.active:return
			say("Saved" if save_game(checkpoints.slot(state.mode,true)) else "Write failed")
			ui.menu("")
		"load","resume_auto":
			if id=="load":
				if not checkpoints.exists(checkpoints.slot(state.mode,true)):
					say("No manual save")
					return
				return ui.menu("load_"+state.mode)
			var path=checkpoints.path
			if path and life.read_save(path):
				if OS.has_feature("mobile"):life.data.touch=true
				restore()
				ui.menu("")
				say("Restored")
			else:
				say("No valid save")
				ui.menu(ui.page)
		"debug":debug=!debug
	if ui.page:return
	match id:
		"use":interact()
		"shop":
			if near_shop() and (car().linear_velocity if car() else pilot.velocity).length()<2:
				var c=garage_car()
				if not c and state.mode=="career":return ui.menu("market")
				if c:
					index=cars.find(c)
					notice=""
					ui.menu("shop")
			else:say("Stop at G   /   Motor Works")
		"pack":ui.menu("pack")
		"race":
			if life.jobs.active:
				say("Finish delivery or cancel in Inventory")
				return
			if car():
				nav.clear()
				life.toggle_run()
				say("Harbor Run   /   Follow the green gates" if life.gate>=0 else "Harbor Run cancelled")
		"tow":
			if car():tow(car())
		"rotate":yaw+=PI/4
		"zoom":zoom=zoom+.25 if zoom<1.6 else .75

func _input(e):
	if not ui.hud:return
	var id=pad.event(e)
	if id:action(id)
	if ui.page:return
	if state.touch and ui.handle_touch(e):return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==4:zoom=maxf(.65,zoom-.1)
		if e.button_index==5:zoom=minf(2,zoom+.1)

func burst(p,wash):
	var fx=CPUParticles3D.new()
	fx.mesh=BoxMesh.new()
	fx.mesh.size=Vector3(.028,.12,.028)
	fx.mesh.material=glow(Color("73def5") if wash else Color("ff8c28"))
	fx.cast_shadow=0
	fx.amount=240 if wash else 38
	fx.lifetime=.85 if wash else .46
	fx.explosiveness=.2 if wash else .9
	fx.one_shot=true
	fx.direction=Vector3.DOWN if wash else Vector3.UP
	fx.spread=70
	fx.initial_velocity_min=2
	fx.initial_velocity_max=6
	fx.position=p
	add_child(fx)
	fx.finished.connect(fx.queue_free)

func _physics_process(dt):
	if get_tree().paused:return
	world.traffic_center=actor().position
	world.traffic_velocity=car().linear_velocity if car() else Vector3.ZERO
	var arrived=nav.refresh(flat(),life.jobs,life.gate)
	if arrived:say("Arrived at "+arrived)
	yaw+=dt*(pad.down(KEY_Q)-pad.down(KEY_F)-pad.axis(JOY_AXIS_RIGHT_X))*1.65
	zoom=clampf(zoom+dt*pad.axis(JOY_AXIS_RIGHT_Y),.65,2.)
	var c=car()
	var motion=pad.motion(c!=null)
	if c:
		var rec=Fleet.record(state,int(state.seat))
		var metres=c.linear_velocity.length()*dt
		rec.km+=metres*.001
		if metres>.002 or c.impact>0:checkpoints.mark()
		var hold=life.gate>=0 and life.timer<0
		c.throttle=0. if hold else -motion.y
		c.steer=motion.x
		c.handbrake=pad.brake() or hold
		if not network.practice:life.tick(dt,flat(),c.linear_velocity.length(),c.slip,c.impact)
		var receipt="" if network.practice else life.jobs.tick(dt,flat(),c.linear_velocity.length(),c.impact,life)
		if receipt:life.result=receipt
		if c.impact>3:
			burst(c.position-c.basis.z*1.9,false)
			audio.hit=.65
			shake=.22
			Input.start_joy_vibration(pad.controller,.35,.6,.18)
		c.impact=0.
		if life.result:
			checkpoints.save(self)
			say(life.result)
			life.result=""
		if c.position.y < -3:action("tow")
	else:
		var v=Vector3(motion.x,0,motion.y).limit_length().rotated(Vector3.UP,yaw)
		pilot.walk(v*(5.8+life.level("Fitness")*.25 if pad.sprint() else 3.),dt)
		if pilot.velocity.length()>.1:checkpoints.mark()
		life.data.xp.Fitness+=dt*pilot.velocity.length()*.15
		if pilot.position.y < -3:
			pilot.position=Vector3(0,1,5)
			pilot.reset_physics_interpolation()

var rig=preload("res://src/chase_camera.gd").new()

func camera(dt,snap=false):
	rig.update(self,dt,snap)

func inspect_car():
	rig.orbit=wrapf(rig.orbit+PI/2,-PI,PI)

func _process(dt):
	checkpoints.tick(self,dt)
	if state.night:rain.emitting=not world.under_cover(actor().position)
	camera(dt)
	if not ui.page:
		expiry-=dt
		if expiry<=0:notice=""
		ui.update()
	audio.mix(car(),state.night,!car() and pilot.velocity.length()>1,dt)
	if capture:
		frames+=1
		if frames in [12,26,40,56,70,84]:
			print("capture ",frames," fps ",Engine.get_frames_per_second()," draw ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," process ",Performance.get_monitor(Performance.TIME_PROCESS))
			get_viewport().get_texture().get_image().save_png("res://artifacts/%d.png"%frames)
			match frames:
				12:ui.menu("")
				26:
					interact()
					interact()
					action("shop")
				40:
					ui.menu("")
					action("race")
				56:
					life.gate=-1
					notice=""
					car().position=Vector3(135,.85,29)
					zoom=1.65
					state.touch=true
				70:
					state.touch=false
					state.night=false
					settings()
					car().position=Vector3(90,.85,-106)
				84:close_game()
