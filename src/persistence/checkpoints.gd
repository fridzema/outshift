extends RefCounted

const SLOT="user://greyhaven-auto.json"
var path=""
var active=false

func enable(game):
	# A scripted SceneTree (tests and captures) must opt in with a test slot.
	if not game.get_tree().get_script() and not game.capture and DisplayServer.get_name()!="headless":
		path=SLOT

func available():
	return path!="" and (FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak"))

func save(game):
	if not active or not path:return
	if not game.save_game(path):game.say("Autosave failed   /   Check free space")

func suspend(game):
	if not active:return
	game.ui.release_touch()
	if not game.ui.page:game.ui.menu("pause")
	save(game)
