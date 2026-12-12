extends SceneTree

func _initialize():call_deferred("run")

func finger(g,index,pos,pressed):
	var e=InputEventScreenTouch.new()
	e.index=index
	e.position=pos
	e.pressed=pressed
	g._input(e)

func drag(g,index,pos):
	var e=InputEventScreenDrag.new()
	e.index=index
	e.position=pos
	g._input(e)

func run():
	var g=preload("main.tscn").instantiate()
	root.add_child(g)
	g.ui.menu("")
	g.state.touch=true
	g.ui.update()
	await process_frame
	var ui=g.ui
	ui.layout(Rect2(0,0,1280,720))
	finger(g,0,ui.radar.position,true)
	assert(ui.page=="map" and ui.chart.visible)
	finger(g,0,ui.radar.position,false)
	g.action("map")
	assert(ui.page=="" and not ui.chart.visible)
	var controller_map=InputEventJoypadButton.new()
	controller_map.button_index=JOY_BUTTON_DPAD_RIGHT
	controller_map.pressed=true
	g._input(controller_map)
	assert(ui.page=="map")
	g.action("pause")
	ui.menu("pause")
	g._input(controller_map)
	assert(ui.page=="pause")
	ui.menu("")
	var gas=ui.pedals.Gas
	assert(not gas.visible)
	finger(g,1,gas.get_global_rect().get_center(),true)
	assert(g.pad.motion(true)==Vector2.ZERO)
	finger(g,1,gas.get_global_rect().get_center(),false)
	g.seat(1)
	ui.update()
	assert(gas.visible and ui.radar.visible)
	var center=gas.get_global_rect().get_center()
	finger(g,0,Vector2(150,520),true)
	drag(g,0,Vector2(210,520))
	finger(g,1,center,true)
	assert(g.pad.motion(true).is_equal_approx(Vector2(.8,-1)))
	# A second left-side contact cannot take over steering.
	finger(g,2,Vector2(175,550),true)
	finger(g,2,Vector2(175,550),false)
	assert(g.pad.owner==0)
	# Releasing one of two fingers on the same pedal keeps it held.
	finger(g,2,center,true)
	finger(g,1,center,false)
	assert(g.pad.motion(true).y==-1)
	# Crossing the gap should coast, then engage the adjacent pedal.
	drag(g,2,center-Vector2(69,0))
	assert(g.pad.motion(true).y==0)
	drag(g,2,ui.pedals.Rev.get_global_rect().get_center())
	assert(g.pad.motion(true).y==1)
	drag(g,0,Vector2(210,675))
	assert(g.pad.motion(true).is_equal_approx(Vector2(.8,1)))
	finger(g,2,center,false)
	finger(g,0,Vector2(210,520),false)
	assert(g.pad.motion(true)==Vector2.ZERO)
	var race=ui.actions.race.get_global_rect().get_center()
	finger(g,0,race,true)
	finger(g,0,race,false)
	assert(g.life.gate==0)
	finger(g,1,center,true)
	ui.menu("pause")
	assert(g.pad.motion(true)==Vector2.ZERO)
	finger(g,0,Vector2(150,520),true)
	drag(g,0,Vector2(220,520))
	assert(g.pad.owner==-1)
	# Simulate inset phone and tablet viewports in logical canvas coordinates.
	for rect in [Rect2(85,10,1400,654),Rect2(0,20,1280,915)]:
		ui.layout(rect)
		assert(rect.encloses(ui.panel.get_parent().get_global_rect()))
		for b in ui.actions.values()+ui.pedals.values():
			assert(rect.encloses(b.get_global_rect()))
		assert(not ui.actions.use.get_global_rect().intersects(gas.get_global_rect()))
		assert(not ui.hint.get_global_rect().intersects(ui.pedals.Slide.get_global_rect()))
	ui.menu("")
	g.state.touch=false
	finger(g,0,Vector2(150,650),true)
	drag(g,0,Vector2(220,650))
	assert(g.pad.owner==-1)
	assert(g.pad.scaled(.1)==0 and g.pad.scaled(-.12)==0)
	assert(is_equal_approx(g.pad.scaled(-.56),-.5) and g.pad.scaled(1)==1)
	var motion=InputEventJoypadMotion.new()
	motion.device=3
	motion.axis_value=.8
	g.pad.event(motion)
	assert(g.pad.controller==3)
	print("MULTITOUCH PASS")
	quit()
