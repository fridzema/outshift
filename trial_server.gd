extends SceneTree
# Authoritative time-trial experiment. This process owns the car simulation, checkpoint order and completion.
# The client may only send sequenced control samples (one per 100 Hz tick). No rewards are granted anywhere.
var tcp=TCPServer.new()
var peer:WebSocketPeer
var g
var c
var queue:={}
var next_seq:=0
var last:=[0.,false,false]
var started:=false
var late:=0
var applied:=0
var rejects:=0
var physics_ms:=PackedFloat64Array()
var route:=[]
var visited:=0
var last_gate:=0

func _initialize():call_deferred("run")

func send(m:Dictionary):
	if peer and peer.get_ready_state()==WebSocketPeer.STATE_OPEN:peer.send_text(JSON.stringify(m))

func run():
	var port=int(OS.get_environment("TRIAL_PORT")) if OS.has_environment("TRIAL_PORT") else 4180
	if tcp.listen(port,"127.0.0.1")!=OK:
		printerr("TRIAL SERVER cannot listen")
		quit(1)
		return
	print("TRIAL SERVER ready ",port)
	while not tcp.is_connection_available():await process_frame
	peer=WebSocketPeer.new()
	peer.accept_stream(tcp.take_connection())
	g=preload("main.tscn").instantiate()
	root.add_child(g)
	g.ui.menu("")
	physics_frame.connect(tick)
	var deadline=Time.get_ticks_msec()+240000
	while Time.get_ticks_msec()<deadline:
		peer.poll()
		if peer.get_ready_state()==WebSocketPeer.STATE_CLOSED:break
		while peer.get_available_packet_count():receive(peer.get_packet().get_string_from_utf8())
		await process_frame
	physics_ms.sort()
	var n=physics_ms.size()
	if n:print("TRIAL SERVER physics callbacks %d applied %d stalled %d rejects %d physics p50 %.3f ms p99 %.3f ms max %.3f ms"%[n,applied,late,rejects,physics_ms[n/2],physics_ms[int(n*.99)],physics_ms[n-1]])
	quit()

func receive(text:String):
	var m=JSON.parse_string(text)
	if not m is Dictionary:return reject("bad message")
	match m.get("t"):
		"ping":send({"t":"pong","id":m.get("id")})
		"start":
			if started:return reject("already started")
			# Same entry as the client: walk to the starter car, sit, start Harbor Run.
			for i in 50:await physics_frame
			g.interact()
			g.interact()
			c=g.car()
			var key=InputEventKey.new()
			key.keycode=KEY_R
			key.pressed=true
			g._input(key)
			started=g.life.gate==0
			route=g.life.ROUTE
			paused=true
			send({"t":"go","seq":0,"gate":g.life.gate})
		"in":
			# Inputs must be contiguous, bounded and not too far ahead of the simulation.
			var from=int(m.get("from",-1))
			var samples=m.get("in",[])
			if not started or from!=next_seq+queue.size() or not samples is Array or samples.size()>20:return reject("sequence")
			if from+samples.size()>applied+300:return reject("ahead")
			for s in samples:
				if not s is Array or s.size()!=3 or absf(float(s[0]))>1. or not s[1] is bool or not s[2] is bool:return reject("sample")
			for i in samples.size():queue[from+i]=samples[i]
			paused=false
		"finish":reject("completion is decided by the server")
		_:reject("unknown")

func reject(why):
	rejects+=1
	send({"t":"reject","reason":why})

func tick():
	if not started or not c:return
	# Never simulate a tick without its input: stall the gameplay tree until the sample arrives.
	var seq=applied
	if not queue.has(seq):
		late+=1
		paused=true
		return
	last=queue[seq]
	queue.erase(seq)
	next_seq=seq+1
	g.pad.stick.x=float(last[0])
	g.pad.holds.Gas=last[1]
	g.pad.holds.Rev=last[2]
	applied+=1
	var gate=g.life.gate
	if gate!=last_gate:
		if gate==last_gate+1 or gate==-1:visited+=1
		last_gate=gate
	physics_ms.append(1000.*Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
	if applied%10==0 or gate==-1:
		var p=c.global_position
		var q=c.global_transform.basis.get_rotation_quaternion()
		var lv=c.linear_velocity
		var av=c.angular_velocity
		send({"t":"snap","seq":applied,"p":[p.x,p.y,p.z],"q":[q.x,q.y,q.z,q.w],"lv":[lv.x,lv.y,lv.z],"av":[av.x,av.y,av.z],"gate":gate,"timer":g.life.timer})
	if gate==-1:
		started=false
		send({"t":"result","verified":visited==route.size(),"time":g.life.timer,"ticks":applied,"late":late,"gates":visited,"route":route.size()})
