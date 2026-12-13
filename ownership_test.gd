extends SceneTree
func _initialize():call_deferred("run")

func run():
	var g=preload("main.tscn").instantiate()
	root.add_child(g)
	var cp=g.checkpoints
	var F=g.Fleet
	cp.prefix="user://ownership-%s-%s-"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.new_session("career")
	for i in 45:await physics_frame
	var file=cp.path
	var old=cp.writes
	g.ui.menu("pack")
	g.item("Steel","Buy")
	g.item("Steel","Store")
	g.item("Wire","Buy")
	assert(cp.dirty and cp.writes==old)
	cp.tick(g,1.)
	assert(cp.writes==old)
	cp.tick(g,.6)
	assert(cp.writes==old+1)
	g.item("Wire","Sell")
	g.pad.holds.Gas=true
	g.pad.stick.x=1.
	g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert(cp.writes==old+2 and g.pad.holds.is_empty() and g.pad.stick==Vector2.ZERO)
	var before=g.state.cash
	g.load_session("career")
	assert(g.state.cash==before and g.state.locker.Steel==1)
	assert(not F.transact(g.state,0,g.cars[0],"rs",false))
	assert(not g.Market.trade(g,0,false))
	assert(not g.Market.trade(g,3,true) and g.state.cash==before)
	# Finance simultaneous ownership without duplicating long driving scenarios.
	g.state.cash=2600
	g.ui.menu("market")
	assert(g.Market.trade(g,1,true) and g.Market.trade(g,3,true))
	var a=g.cars[1]
	var b=g.cars[3]
	assert(a.kind==b.kind and a.condition[0]==0 and b.condition[0]==100)
	assert(not F.transact(g.state,1,b,"close6",false))
	assert(F.transact(g.state,1,a,"factory",false))
	assert(F.transact(g.state,1,a,"close6",false))
	assert(not F.transact(g.state,1,a,"close6",false))
	a.condition[1]=56.
	assert(F.transact(g.state,1,a,"tour6",false))
	assert(F.transact(g.state,3,b,"rs",false))
	assert(g.TireShop.swap(g.state,b,"slide"))
	assert(g.TireShop.swap(g.state,a,"sport"))
	assert(cp.save(g))
	var expected=g.state.cash
	for i in 3:
		g.load_session("career")
		assert(g.state.cash==expected and a.compound=="sport" and b.compound=="slide")
		assert(b.engine_gain==1.22 and a.engine_gain==1. and b.gearing==1. and a.gearing==.88)
	assert(F.transact(g.state,1,a,"close6",false))
	assert(a.condition[1]==56. and g.state.cash==expected)
	assert(F.transact(g.state,1,a,"tour6",true))
	assert(not F.transact(g.state,1,a,"tour6",true))
	var bad=g.state.duplicate(true)
	var rec=F.record(bad,1)
	rec.tags.close6=rec.tags.factory
	assert(not g.life.valid(bad))
	bad=g.state.duplicate(true)
	F.record(bad,0).spares.factory=100
	assert(not g.life.valid(bad))
	assert(g.Market.trade(g,1,false))
	assert(not g.Market.trade(g,1,false) and not g.Market.trade(g,1,true))
	assert(not a.visible and b.visible)
	var cash=g.state.cash
	var staging=FileAccess.open(file+".new",FileAccess.WRITE)
	staging.store_string("{")
	staging.close()
	g.load_session("career")
	assert(g.state.cash==cash and not a.visible)
	g.toggle("quality")
	var profile=g.state.quality
	g.state.quality=not profile
	cp.settings(g,false)
	assert(g.state.quality==profile)
	g.leave_session()
	var snapshot=FileAccess.get_file_as_string(file)
	g.new_session("career")
	g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert(not cp.active and FileAccess.get_file_as_string(file)==snapshot)
	g.new_session("sandbox")
	assert(cp.path!=file and FileAccess.get_file_as_string(file)==snapshot)
	print("OWNERSHIP PASS | two Kestrels, rack transfer, sale, interrupted write, debounce and lifecycle")
	quit()
