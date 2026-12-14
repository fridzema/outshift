extends SceneTree
# Native time-trial client: predicts locally with the same autopilot as route_test, sends each tick's controls,
# reconciles to authoritative snapshots, and tries a forged completion that must be refused.
var peer=WebSocketPeer.new()
var g
var c
var seq:=0
var running:=false
var batch:=[]
var predicted:={}
var errors:=PackedFloat64Array()
var corrections:=0
var rtts:=PackedFloat64Array()
var pings:={}
var rejected:=[]
var result:={}

func _initialize():call_deferred("run")

func send(m):peer.send_text(JSON.stringify(m))

func run():
	g=preload("main.tscn").instantiate()
	root.add_child(g)
	g.ui.menu("")
	peer.connect_to_url(OS.get_environment("TRIAL_URL") if OS.has_environment("TRIAL_URL") else "ws://127.0.0.1:4180")
	while peer.get_ready_state()==WebSocketPeer.STATE_CONNECTING:
		peer.poll()
		await process_frame
	if peer.get_ready_state()!=WebSocketPeer.STATE_OPEN:return fail("no connection")
	for i in 50:await physics_frame
	g.interact()
	g.interact()
	c=g.car()
	# Forged completion and an out-of-order batch before the run.
	send({"t":"finish","time":1.0})
	send({"t":"start"})
	physics_frame.connect(tick)
	var ping_at=0
	var deadline=Time.get_ticks_msec()+200000
	while not result and Time.get_ticks_msec()<deadline:
		peer.poll()
		if peer.get_ready_state()!=WebSocketPeer.STATE_OPEN:return fail("closed")
		while peer.get_available_packet_count():receive(JSON.parse_string(peer.get_packet().get_string_from_utf8()))
		if Time.get_ticks_msec()>ping_at:
			ping_at=Time.get_ticks_msec()+500
			var id=str(Time.get_ticks_usec())
			pings[id]=Time.get_ticks_usec()
			send({"t":"ping","id":id})
		await process_frame
	if not result:return fail("no result")
	report()

func receive(m):
	if not m is Dictionary:return
	match m.t:
		"go":
			var key=InputEventKey.new()
			key.keycode=KEY_R
			key.pressed=true
			g._input(key)
			running=true
			send({"t":"in","from":999999,"in":[[0.,true,false]]})
		"pong":if pings.has(m.id):rtts.append((Time.get_ticks_usec()-pings[m.id])/1000.)
		"reject":rejected.append(m.reason)
		"result":result=m
		"snap":reconcile(m)

func reconcile(m):
	var s=int(m.seq)
	if not predicted.has(s):return
	var server=Vector3(m.p[0],m.p[1],m.p[2])
	var err=server.distance_to(predicted[s])
	errors.append(err)
	for k in predicted.keys():
		if k<=s:predicted.erase(k)
	# Snap to authority when prediction drifts; later inputs continue from the corrected state.
	if err>.35:
		corrections+=1
		var t=Transform3D(Basis(Quaternion(m.q[0],m.q[1],m.q[2],m.q[3])),server)
		PhysicsServer3D.body_set_state(c.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM,t)
		c.linear_velocity=Vector3(m.lv[0],m.lv[1],m.lv[2])
		c.angular_velocity=Vector3(m.av[0],m.av[1],m.av[2])

func tick():
	if not running or result:return
	var diff=g.goal()-g.flat()
	var local=c.basis.inverse()*Vector3(diff.x,0,diff.y)
	var angle=atan2(local.x,-local.z)
	var target=clampf((diff.length()-10)*.34+5.7,5.7,16.) if abs(angle)<.45 else 5.7
	var speed=c.linear_velocity.length()
	var sample=[snappedf(clampf(angle*1.6+c.angular_velocity.y*.23,-1,1),.001),speed<target,speed>target+1]
	g.pad.stick.x=sample[0]
	g.pad.holds.Gas=sample[1]
	g.pad.holds.Rev=sample[2]
	batch.append(sample)
	seq+=1
	predicted[seq]=c.global_position
	if batch.size()>=5:
		send({"t":"in","from":seq-batch.size(),"in":batch})
		batch=[]
	if g.life.gate==-1:g.life.gate=-2 # local finish is only a prediction; keep sending until the server decides

func fail(why):
	printerr("TRIAL FAIL ",why," rejected ",rejected)
	quit(1)

func report():
	errors.sort()
	rtts.sort()
	var n=errors.size()
	var r=rtts.size()
	print("TRIAL RESULT verified=",result.verified," time %.2f s ticks %d late %d gates %d/%d"%[result.time,result.ticks,result.late,result.gates,result.route])
	print("TRIAL PREDICTION snaps %d error p50 %.3f m p95 %.3f m max %.3f m corrections %d"%[n,errors[n/2],errors[int(n*.95)],errors[n-1],corrections])
	print("TRIAL RTT samples %d p50 %.2f ms p95 %.2f ms max %.2f ms"%[r,rtts[r/2],rtts[int(r*.95)],rtts[r-1]])
	print("TRIAL REJECTED ",rejected)
	var ok=result.verified and "completion is decided by the server" in rejected and "sequence" in rejected
	print("TRIAL PASS" if ok else "TRIAL FAIL")
	quit(0 if ok else 1)
