extends RefCounted

# No file is writable until a slot is chosen. Scripted trees use injected paths.
var prefix=""
var path=""
var active=false
var dirty=false
var delay=0.
var age=0.
var writes=0
var failed=false

func enable(game):
	if not game.get_tree().get_script() and not game.capture and DisplayServer.get_name()!="headless":
		prefix="user://outshift-"
		settings(game,false)

func slot(mode:String,manual=false):
	if not prefix:return ""
	return prefix+mode+("-manual" if manual else "-auto")+".json"

func select_mode(mode):
	path=slot(mode)
	active=true
	dirty=false
	failed=false
	delay=0.
	age=0.

func exists(file):
	return file!="" and (FileAccess.file_exists(file) or FileAccess.file_exists(file+".bak"))

func available():
	return exists(path)

func mark():
	if not active or not path:return
	dirty=true
	if not failed:delay=1.5

func tick(game,dt):
	if not active or not path:return
	age+=dt
	delay-=dt
	if dirty and (delay<=0. or age>=20.):save(game)

func save(game):
	if not active or not path:return true
	age=0.
	if not game.save_game(path):
		failed=true
		dirty=true
		delay=10.
		game.say("Autosave failed   /   Check free space or save version")
		return false
	writes+=1
	dirty=false
	failed=false
	return true

func suspend(game):
	game.ui.release_touch()
	if not active:return
	if not game.ui.page:game.ui.menu("pause")
	if dirty:save(game)

func settings(game,write):
	if not prefix:return
	var file=prefix+"settings.cfg"
	var cfg=ConfigFile.new()
	if not write and cfg.load(file)!=OK:return
	for key in ["quality","touch","night","assist"]:
		if write:cfg.set_value("video",key,game.state[key])
		else:
			var v=cfg.get_value("video",key,game.state[key])
			if v is bool:game.state[key]=v
	for key in ["deadzone","sensitivity"]:
		if write:cfg.set_value("input",key,game.pad.get(key))
		else:
			var n=cfg.get_value("input",key,game.pad.get(key))
			if n is float and is_finite(n):game.pad.set(key,clampf(n,.05,.35) if key=="deadzone" else clampf(n,.5,1.5))
	if write:
		if cfg.save(file+".new")!=OK or DirAccess.rename_absolute(file+".new",file)!=OK:game.say("Could not save settings")
