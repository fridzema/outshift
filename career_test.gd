extends SceneTree
# Drive a career via the same button callbacks, steering and pedals as the HUD.
var g
func _initialize():call_deferred("run")

func press(prefix:String):
	for button in g.ui.panel.find_children("*","Button",true,false):
		if button.text.begins_with(prefix) and not button.disabled:
			button.pressed.emit()
			return
	assert(false,"Missing button "+prefix+" on "+g.ui.page)

func key(code):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	g._input(event)

func lap():
	var c=g.car()
	key(KEY_R)
	assert(g.life.gate==0)
	for i in 11500:
		await physics_frame
		if g.life.gate<0:break
		if i%10:continue
		var diff=g.goal()-g.flat()
		var local=c.basis.inverse()*Vector3(diff.x,0,diff.y)
		var angle=atan2(local.x,-local.z)
		var target=clampf((diff.length()-10)*.34+5.7,5.7,16.) if abs(angle)<.45 else 5.7
		var speed=c.linear_velocity.length()
		g.pad.stick.x=clampf(angle*1.6+c.angular_velocity.y*.23,-1,1)
		g.pad.holds.Gas=speed<target
		g.pad.holds.Rev=speed>target+1
	g.pad.release_touch()
	assert(g.life.gate==-1 and g.life.record(c.kind).size()==8)
	print("Harbor Run ",g.names[c.kind]," ",g.life.timer," s  balance ",g.state.cash)

func run():
	g=preload("main.tscn").instantiate()
	root.add_child(g)
	var cp=g.checkpoints
	cp.prefix="user://m3-%s-%s-"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.ui.menu("title")
	key(KEY_ESCAPE)
	assert(not cp.active and g.ui.page=="title")
	press("New career")
	assert(cp.active and g.state.mode=="career" and g.state.cash==180)
	assert(g.cars.filter(func(c):return c.visible).size()==1)
	assert(not g.Market.trade(g,1,true))
	for i in 55:await physics_frame
	key(KEY_E)
	assert(g.state.bag.has("Board"))
	key(KEY_G)
	press("Parts & craft")
	press("Make ECU")
	assert(g.state.bag.has("ECU"))
	press("Resume")
	key(KEY_G)
	press("Engine   ")
	assert(g.cars[0].mods[0]==1)
	press("Resume")
	key(KEY_E)
	assert(g.state.seat==0)
	await lap()
	assert(g.state.cash>=430 and g.state.xp.Driving>=100)
	key(KEY_T)
	for i in 16:await physics_frame
	key(KEY_G)
	press("Market")
	press("Buy   $270")
	assert(g.cars[1].visible and g.cars[1].condition[0]==0)
	assert(not g.Market.trade(g,1,true))
	press("Inspect")
	press("Factory long block")
	assert(g.cars[1].condition[0]==100 and g.state.cash>=15)
	press("Resume")
	key(KEY_E)
	assert(not g.car())
	# Fixture at the purchased vehicle door to avoid a dependence on free bay order.
	g.pilot.position=g.cars[1].position+Vector3.RIGHT*1.48
	g.pilot.position.y=.2
	key(KEY_E)
	assert(g.state.seat==1)
	await lap()
	key(KEY_T)
	for i in 12:await physics_frame
	key(KEY_G)
	press("Inspect & fit")
	press("Rally 6")
	assert(g.car().gearing==1.18)
	press("Service")
	press("Wash")
	assert(g.car().dirt==0.)
	var paid=g.state.cash
	var mileage=g.Fleet.record(g.state,1).km
	assert(mileage>143120.5)
	var path=cp.path
	g.leave_session()
	press("New career")
	assert(g.ui.page=="replace_career" and not cp.active)
	press("Back")
	press("Sandbox")
	assert(g.state.mode=="sandbox" and g.cars.size()==3 and cp.path!=path)
	g.leave_session()
	press("Continue   /   Career")
	assert(g.state.cash==paid and g.state.seat==1 and g.car().gearing==1.18)
	print("Odometer JSON round-trip delta km ",g.Fleet.record(g.state,1).km-mileage)
	assert(absf(g.Fleet.record(g.state,1).km-mileage)<1e-8 and g.state.xp.Driving>=200)
	assert(g.state.pace.size()==2 and g.cars[0].mods[0]==1)
	print("CAREER PASS   /   ",mileage," km   $",paid,"   writes ",cp.writes)
	quit()
