extends RefCounted
var fingers={}
var stick=Vector2.ZERO
var origin=Vector2.ZERO
var owner=-1
var holds={}
const KEYS={"map":KEY_M,"use":KEY_E,"pack":KEY_I,"shop":KEY_G,"race":KEY_R,"pause":KEY_ESCAPE,"save":KEY_F5,"load":KEY_F9,"debug":KEY_F3,"tow":KEY_T}
const PAD={"map":JOY_BUTTON_DPAD_RIGHT,"use":JOY_BUTTON_A,"pack":JOY_BUTTON_Y,"shop":JOY_BUTTON_X,"race":JOY_BUTTON_DPAD_UP,"pause":JOY_BUTTON_START,"tow":JOY_BUTTON_BACK}
func event(e):
	if e is InputEventKey and e.pressed and not e.echo:return KEYS.find_key(e.keycode)
	if e is InputEventJoypadButton and e.pressed:return PAD.find_key(e.button_index)
	return null

func release_touch():
	holds.clear()
	fingers.clear()
	stick=Vector2.ZERO
	owner=-1

func joystick(e,zone,driving):
	if e is InputEventScreenTouch:
		if e.pressed and owner==-1 and zone.has_point(e.position):
			origin=e.position
			owner=e.index
			return true
		if not e.pressed and owner==e.index:
			owner=-1
			stick=Vector2.ZERO
			return true
	if e is InputEventScreenDrag and e.index==owner:
		var delta=e.position-origin
		if driving:delta.y=0.
		stick=(delta/75.).limit_length()
		return true
	return false

func axis(a):
	var n=Input.get_joy_axis(0,a)
	return n if abs(n)>.12 else 0.0
func down(k):return float(Input.is_key_pressed(k))
func motion(driving):
	var x=axis(JOY_AXIS_LEFT_X)+down(KEY_D)-down(KEY_A)+stick.x
	var gas=axis(JOY_AXIS_TRIGGER_RIGHT)-axis(JOY_AXIS_TRIGGER_LEFT)+int(holds.get("Gas",false))-int(holds.get("Rev",false))
	var y=down(KEY_S)-down(KEY_W)+( -gas if driving else axis(JOY_AXIS_LEFT_Y)+stick.y)
	return Vector2(clampf(x,-1,1),clampf(y,-1,1))
func brake():
	return Input.is_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0,JOY_BUTTON_B) or holds.get("Slide",false)
func sprint():
	return Input.is_key_pressed(KEY_SHIFT) or axis(JOY_AXIS_TRIGGER_RIGHT)>.2 or stick.length()>.95
