extends SceneTree
const Roadside=preload("src/gameplay/roadside.gd")

func _initialize():call_deferred("run")

func press(prefix):
	for b in g.ui.panel.find_children("*","Button",true,false):
		if b.text.begins_with(prefix) and not b.disabled:
			b.pressed.emit()
			return
	assert(false,"Missing action "+prefix)

var g
func run():
	g=preload("main.tscn").instantiate()
	root.add_child(g)
	g.checkpoints.prefix="user://roadside-%s-%s-"%[OS.get_process_id(),Time.get_ticks_usec()]
	g.new_session("career")
	for i in 55:await physics_frame
	var c=g.cars[0]
	c.park(Vector3(90,.7,-106),0.)
	c.condition[0]=0.
	c.condition[1]=0.
	g.state.cash=0
	var key=InputEventKey.new()
	key.keycode=KEY_P
	key.pressed=true
	g._input(key)
	assert(g.ui.page=="phone")
	assert(not Roadside.eligible(g,1))
	press("Tow to Motor Works")
	assert(g.at_shop(c.position) and c.condition[0]==0.)
	press("Emergency restart")
	assert(c.condition[0]==12. and c.condition[1]==12. and g.state.cash==0)
	assert(g.state.xp.Mechanics==0 and g.Fleet.record(g.state,0).spares.is_empty())
	var writes=g.checkpoints.writes
	Roadside.guarantee(g)
	assert(g.checkpoints.writes==writes)
	g.load_session("career")
	assert(c.condition[0]==12. and g.at_shop(c.position))
	g.seat(0)
	assert(not Roadside.eligible(g,0))
	g.pad.holds.Gas=true
	for i in 135:await physics_frame
	assert(c.linear_velocity.length()>1.)
	g.action("pause")
	press("Phone")
	press("Map")
	assert(g.ui.page=="map")
	print("ROADSIDE PASS | phone, recall, emergency restart, checkpoint and drive")
	quit()
