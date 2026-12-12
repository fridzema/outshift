extends AudioStreamPlayer
# Firing pulses per revolution, upper harmonic and exhaust level.
const VOICES=[Vector3(1.5,.32,.27),Vector3(2.,.52,.38),Vector3(3.,.21,.64)]
var phase=0.0
var buf=PackedVector2Array()
var chime_phase=0.
var hit=0.0
var tone=0.0
var step=0.0
var bass=0.0
func _ready():
	if DisplayServer.get_name()=="headless" or AudioServer.get_driver_name()=="Dummy":return
	stream=AudioStreamGenerator.new()
	stream.mix_rate=22050
	stream.buffer_length=.12
	play()
func mix(car,rain,walking,dt):
	if not playing:return
	update_traffic()
	step-=dt
	if walking and not get_tree().paused and step<=0:
		step=.32
		hit=.16
	var p=get_stream_playback()
	var n=p.get_frames_available()
	buf.resize(n)
	var voice:Vector3=VOICES[car.kind] if car else VOICES[0]
	var hz=car.rpm*voice.x/60. if car else 42.
	var load=absf(car.throttle) if car and not car.braking and car.shift<=0 else 0.
	var level=.055+.08*load if car else .014
	var upper=voice.y*(.65+.35*load)
	var road=0.
	if car:
		if car.condition[0]<=0.:level=0.
		road=minf(car.linear_velocity.length()/28.,1.)*(.018+.012*(car.loose[0]+car.loose[1]))
	if get_tree().paused:
		level=0.
		rain=false
		road=0.
	var skid=.085 if not get_tree().paused and car and car.slip>14 and car.linear_velocity.length()>5 else 0.
	for i in n:
		phase=fmod(phase+TAU*hz/22050.,TAU*2)
		var noise=randf_range(-1,1)
		bass=lerpf(bass,noise,.044)
		var v=level*(sin(phase)+sin(phase*2)*upper+sin(phase*.5)*voice.z)+noise*(.018*float(rain)+skid+road)+hit*(bass*2+noise*.27)+tone*sin(chime_phase)
		hit*=.998
		chime_phase=fmod(chime_phase+.24,TAU)
		tone*=.997
		buf[i]=Vector2(v,v)
	p.push_buffer(buf)

func shutdown():
	if not playing:return
	# Allow the mixer to release the generator before the scene tree exits.
	var pending=[weakref(get_stream_playback())]
	for source in emitters:
		if source.has_stream_playback():
			pending.append(weakref(source.get_stream_playback()))
		source.stop()
		source.stream=null
	stop()
	stream=null
	var deadline=Time.get_ticks_msec()+250
	while Time.get_ticks_msec()<deadline and pending.any(func(ref):return ref.get_ref()!=null):
		await get_tree().process_frame

func _exit_tree():
	stop()
	stream=null

# Short seamless mono clips shared by all positional emitters.
func motor_loop(hz):
	var wave=AudioStreamWAV.new()
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate=11025
	wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wave.loop_end=wave.mix_rate
	var pcm=PackedByteArray()
	pcm.resize(wave.loop_end*2)
	for i in wave.loop_end:
		var t=TAU*i/wave.mix_rate
		var cycle=t*hz+.14*sin(3.*t)
		var pulse=.44*sin(cycle)+.22*sin(2.*cycle)+.12*sin(5.*cycle)
		pcm.encode_s16(i*2,roundi(pulse*29000.))
	wave.data=pcm
	return wave

func emitter(parent,clip,volume,radius):
	var source=AudioStreamPlayer3D.new()
	source.stream=clip
	source.volume_db=volume
	source.unit_size=8.
	source.max_distance=radius
	source.panning_strength=1.6
	source.process_mode=PROCESS_MODE_PAUSABLE
	emitters.append(source)
	parent.add_child(source)
	return source

var passing=[]
var emitters=[]
func attach_district(district):
	if not playing:return
	var loop=motor_loop(68.)
	for n in district.traffic:
		if not n.walk:
			passing.append([n,emitter(n.body,loop,-17.,49.)])
	var machinery=emitter(district,motor_loop(47.),-15.,82.)
	machinery.position=Vector3(-175,4,-66)
	machinery.play()

func update_traffic():
	for pair in passing:
		var n=pair[0]
		var source=pair[1]
		if not n.body.visible:
			if source.playing:source.stop()
			continue
		if not source.playing:source.play()
		source.pitch_scale=.74+.069*n.v
