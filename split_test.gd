extends SceneTree

const SLOT="user://split-test.json"

func _initialize():call_deferred("run")

func lap(a,step):
	a.toggle_run()
	a.tick(3.,Vector2(100,20),0.,0.,0.)
	for pos in a.ROUTE:
		a.tick(step,pos,10.,0.,0.)
	assert(a.gate<0)

func run():
	var g=preload("main.tscn").instantiate()
	root.add_child(g)
	g.ui.menu("")
	g.seat(1)
	var a=g.life
	lap(a,8.)
	assert(a.data.best==64. and a.record(1)[-1]==64.)
	a.toggle_run()
	assert(a.split_text().contains("64.00"))
	a.tick(10.,a.ROUTE[0],10.,0.,0.)
	assert(a.split_text().contains("-1.00"))
	a.tick(10.,a.ROUTE[1],10.,0.,0.)
	assert(a.split_text().contains("+1.00"))
	a.toggle_run()
	assert(a.record(1)[1]==16. and a.splits.is_empty())
	lap(a,9.)
	assert(a.record(1)[-1]==64. and a.result.contains("+8.00"))
	lap(a,7.)
	assert(a.record(1)[-1]==56. and a.result.contains("CAR BEST"))
	g.seat(0)
	assert(a.record(0).is_empty())
	lap(a,10.)
	assert(a.record(0)[-1]==80. and a.data.best==56.)
	assert(g.save_game(SLOT))
	a.data.pace.clear()
	assert(a.read_save(SLOT))
	assert(a.record(1)[-1]==56. and a.record(0)[-1]==80.)
	var malformed=a.data.duplicate(true)
	malformed.pace.vela[2]=0
	assert(not a.valid(malformed))
	var old=a.data.duplicate(true)
	old.erase("pace")
	var f=FileAccess.open(SLOT,FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	assert(a.read_save(SLOT) and a.data.best==56. and a.data.pace.is_empty())
	print("SPLITS PASS")
	g.close_game()
