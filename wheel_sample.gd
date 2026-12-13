extends RefCounted
var mu:float
var travel:float
var load_n:float
var longitudinal_n:float
var lateral_n:float
var slip_angle:float
var ratio:float
var steering:float
var center_y:float
var torque:float
var brake:float

func reset():
	mu=0.
	travel=0.
	load_n=0.
	longitudinal_n=0.
	lateral_n=0.
	slip_angle=0.
	ratio=0.
	torque=0.
	brake=0.
