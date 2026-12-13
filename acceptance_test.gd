extends SceneTree

# Input-only approach to the garage, drift and crate. Save and load use a
# private file so the test cannot replace either of the player's save slots.
const GAME = preload("main.tscn")
const CRATE = "crate_9_2"
const SEARCHED = "crate_-9_2"
var game

func _initialize():
	call_deferred("run")

func tap(key):
	var event = InputEventKey.new()
	event.keycode = key
	event.pressed = true
	game._input(event)
	event.pressed = false
	game._input(event)

# Use the actual menu bindings so a missing or miswired action fails the test.
func choose(action: Callable):
	for button in game.ui.panel.find_children("*","Button",true,false):
		if button.disabled:continue
		for connection in button.pressed.get_connections():
			var callback = connection.callable
			if callback.get_object() != action.get_object():continue
			if callback.get_method() != action.get_method():continue
			if callback.get_bound_arguments() != action.get_bound_arguments():continue
			button.pressed.emit()
			return
	assert(false, "Missing menu action in %s: %s" % [game.ui.page,action])

func run():
	game = GAME.instantiate()
	root.add_child(game)
	choose(game.new_session.bind("sandbox"))
	var start = game.pilot.position
	game.pad.stick = Vector2(.6,0)
	for i in 35:await physics_frame
	game.pad.stick = Vector2.ZERO
	for i in 15:await physics_frame
	assert(game.pilot.position.x > start.x + .3 and game.state.xp.Fitness > 0)
	tap(KEY_E)
	assert(game.state.bag.get("Board") == 1)
	tap(KEY_E)
	assert(game.state.seat == 1)
	var coupe = game.car()
	var cash = game.state.cash
	var initial_dirt = coupe.dirt
	var peak = 0.
	# Launch north and initiate a right-hand slide in the first intersection.
	for i in 615:
		await physics_frame
		game.pad.holds.Gas = i > 60 and i < 370
		game.pad.stick.x = .75 if i > 265 and i < 365 else 0.
		game.pad.holds.Slide = i > 295 and i < 340
		peak = maxf(peak,game.life.chain)
	assert(peak >= 20 and game.life.chain == 0)
	assert(game.state.cash > cash and game.state.xp.Driving > 0)
	print("Drift %.1f points, earned $%d, %.1f Driving XP" % [peak,game.state.cash-cash,game.state.xp.Driving])

	# Accelerate back through the forecourt, steering toward the original crate.
	var target = game.world.crates[CRATE].position
	var count = game.drops.size()
	game.pad.holds.Gas = true
	for i in 500:
		await physics_frame
		if CRATE in game.state.opened:break
		var local = coupe.basis.inverse() * (target-coupe.position)
		game.pad.stick.x = clampf(atan2(local.x,-local.z)*1.6+coupe.angular_velocity.y*.23,-1,1)
	assert(CRATE in game.state.opened and game.drops.size() == count+1)
	var salvage = game.drops.back().get_meta("key")
	print("Crate struck at %.1f m/s, recovered %s" % [coupe.linear_velocity.length(),salvage])
	game.pad.stick = Vector2.ZERO
	game.pad.holds.clear()
	for i in 100:await physics_frame
	print("Body %.1f%%, dirt %.1f%%" % [coupe.condition[5],coupe.dirt*100])
	assert(coupe.condition[5] < 100 and coupe.dirt > initial_dirt)
	tap(KEY_T)
	for i in 40:await physics_frame
	tap(KEY_G)
	assert(game.ui.page == "shop" and game.selected() == coupe)
	choose(game.ui.menu.bind("pack"))
	choose(game.item.bind("ECU","make"))
	assert(game.state.bag.get("ECU") == 1 and not game.state.bag.has("Board"))
	assert(game.state.xp.Engineering > 0)
	choose(game.item.bind("Bolt","Store"))
	assert(game.state.locker.get("Bolt") == 1)
	choose(game.ui.menu.bind(""))
	tap(KEY_G)
	var earned_cash = game.state.cash
	choose(game.install.bind(0))
	assert(coupe.mods[0] == 1 and not game.state.bag.has("ECU"))
	assert(game.state.cash == earned_cash)
	choose(game.install.bind(8))
	assert(coupe.condition.min() == 100 and game.state.cash < earned_cash)
	choose(game.install.bind(9))
	assert(coupe.dirt == 0 and game.state.xp.Mechanics > 0)
	print("Crafted and installed ECU, repaired and washed, balance $",game.state.cash)

	# Searching a second crate empties it without destroying its body.
	game.salvage(SEARCHED,game.world.crates[SEARCHED].position)
	var prefix = "res://.godot/acceptance-%s-%s-" % [OS.get_process_id(),Time.get_ticks_usec()]
	var slot = prefix+"sandbox-auto.json"
	var saved = game.save_game(slot)
	assert(saved)
	var expected = game.state.duplicate(true)
	var parked = coupe.position
	game.queue_free()
	await process_frame
	await process_frame
	game = GAME.instantiate()
	root.add_child(game)
	assert(game.car() == null and game.cars[1].mods[0] == 0)
	game.checkpoints.prefix=prefix
	game.ui.menu("title")
	choose(game.load_session.bind("sandbox"))
	var loaded = game.checkpoints.active and game.ui.page==""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))
	assert(loaded)
	assert(game.state.cash == expected.cash and game.state.seat == 1)
	assert(game.car().position.is_equal_approx(parked))
	assert(game.car().mods[0] == 1 and game.car().condition.min() == 100 and game.car().dirt == 0)
	for container in ["locker","bag"]:
		assert(game.state[container].size() == expected[container].size())
		for key in expected[container]:
			assert(game.state[container].get(key) == expected[container][key])
	assert(CRATE in game.state.opened and game.drops[count].get_meta("key") == salvage)
	assert(not game.world.crates.has(CRATE))
	assert(SEARCHED in game.state.opened and game.world.crates.has(SEARCHED))
	assert(game.drops.size() == count+2)
	game.salvage(SEARCHED,game.world.crates[SEARCHED].position)
	assert(game.drops.size() == count+2)
	for skill in expected.xp:
		assert(is_equal_approx(game.state.xp[skill],expected.xp[skill]))
	assert(game.ui.page=="")
	game.pad.holds.Gas = true
	for i in 180:await physics_frame
	assert(game.car().linear_velocity.length() > 5)
	# Fracturing an already searched crate must not drop a second reward.
	game.world.fracture(game.car(),game.world.crates[SEARCHED])
	await process_frame
	await process_frame
	assert(SEARCHED in game.state.shattered and game.drops.size() == count+2)
	var invalid = expected.duplicate(true)
	invalid.shattered.append("crate_unknown")
	assert(not game.life.valid(invalid))
	# A version 1 file without destruction records retains every searched crate.
	var old_data = expected.duplicate(true)
	old_data.erase("shattered")
	var legacy = FileAccess.open(slot,FileAccess.WRITE)
	legacy.store_string(JSON.stringify(old_data))
	legacy.close()
	loaded = game.life.read_save(slot)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))
	assert(loaded)
	game.restore()
	assert(game.world.crates.has(CRATE) and game.state.shattered.is_empty())
	assert(CRATE in game.state.opened)
	game.life.data = expected
	game.restore()
	assert(not game.world.crates.has(CRATE))
	game.state.touch=true
	game.state.quality=false
	game.reset_game()
	assert(game.state.touch and not game.state.quality)
	await physics_frame
	assert(game.world.crates[CRATE].position.distance_to(target)<.1)
	assert(game.state.opened.is_empty() and game.state.shattered.is_empty())
	print("Crate reload, legacy save and new game passed")
	print("ACCEPTANCE PASS")
	quit()
