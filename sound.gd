extends AudioStreamPlayer
var phase=0.0
var hit=0.0
var tone=0.0
var step=0.0
var bass=0.0
func _ready():
	if DisplayServer.get_name()=="headless" or "Dummy" in OS.get_cmdline_args():return
	stream=AudioStreamGenerator.new()
	stream.mix_rate=22050
	stream.buffer_length=.12
	play()
func mix(car,rain,walking,dt):
	if not playing:return
	step-=dt
	if walking and step<=0:
		step=.32
		hit=.16
	var p=get_stream_playback()
	var n=p.get_frames_available()
	var buf=PackedVector2Array()
	buf.resize(n)
	var hz=car.rpm/30 if car else 42.
	var level=.055+.08*abs(car.throttle) if car else .014
	var skid=.085 if car and car.slip>14 and car.linear_velocity.length()>5 else 0.
	for i in n:
		phase=fmod(phase+TAU*hz/22050.,TAU*2)
		var noise=randf_range(-1,1)
		bass=lerpf(bass,noise,.044)
		var v=level*(sin(phase)+sin(phase*2)*.38+sin(phase*.5)*.4)+noise*(.018*float(rain)+skid)+hit*(bass*2+noise*.27)+tone*sin(i*.24)
		hit*=.998
		tone*=.997
		buf[i]=Vector2(v,v)
	p.push_buffer(buf)

func _exit_tree():
	stop()
	stream=null
