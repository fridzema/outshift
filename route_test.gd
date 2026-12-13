extends SceneTree
# Automated driver. Only touches input signals after entering the coupe.
func _initialize():
	call_deferred("run")
func run():
	var g=preload("main.tscn").instantiate()
	root.add_child(g)
	g.ui.menu("")
	for i in 50:await physics_frame
	g.interact()
	g.interact()
	var cash=g.state.cash
	var xp=g.state.xp.Driving
	var button=InputEventKey.new()
	button.keycode=KEY_R
	button.pressed=true
	g._input(button)
	assert(g.life.gate==0)
	g._input(button)
	assert(g.life.gate==-1 and g.state.cash==cash and g.state.best==0 and g.state.xp.Driving==xp)
	g._input(button)
	assert(g.life.gate==0)
	var visited=0
	var c=g.car()
	var gate=-1
	if DisplayServer.get_name()!="headless":process_frame.connect(sample_frame)
	for i in 13000:
		await physics_frame
		if i%10:continue
		if gate!=g.life.gate:
			gate=g.life.gate
			print("gate ",gate," t ",snapped(g.life.timer,.1)," pos ",g.flat()," health ",c.condition.min())
			if gate==-1:
				var times=g.life.record(c.kind)
				if visited!=g.life.ROUTE.size() or times.size()!=visited or times[-1]!=g.life.timer or g.state.best!=g.life.timer or g.state.best<=0 or g.state.cash!=cash+250 or g.state.xp.Driving!=xp+100:
					printerr("FAIL incomplete run or missing settlement ",visited," ",times)
					quit(1)
					return
				if intervals.size():report_frames()
				print("RACE PASS ",g.state.cash)
				g.close_game()
				return
			assert(gate==visited)
			visited+=1
		var diff=g.goal()-g.flat()
		var local=c.basis.inverse()*Vector3(diff.x,0,diff.y)
		var angle=atan2(local.x,-local.z)
		var target=clampf((diff.length()-10)*.34+5.7,5.7,16.) if abs(angle)<.45 else 5.7
		var speed=c.linear_velocity.length()
		g.pad.stick.x=clampf(angle*1.6+c.angular_velocity.y*.23,-1,1)
		g.pad.holds.Gas=speed<target
		g.pad.holds.Rev=speed>target+1
		if i%1000==0:print("  ",g.flat()," heading ",c.rotation.y," speed ",speed)
	print("TIMEOUT")
	quit(1)

# Wall-clock render intervals, independent of the fixed simulation timer.
var last_frame=0
var draws=0.
var physics_ms=0.
var memory=0.
var intervals=PackedFloat64Array()
func sample_frame():
	draws+=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	physics_ms+=1000.*Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	memory=maxf(memory,Performance.get_monitor(Performance.MEMORY_STATIC))
	var now=Time.get_ticks_usec()
	if last_frame:intervals.append((now-last_frame)/1000.)
	last_frame=now

func report_frames():
	var total=0.
	var slow=0
	for ms in intervals:
		total+=ms
		if ms>33.33:slow+=1
	intervals.sort()
	var n=intervals.size()
	print(RenderingServer.get_video_adapter_name()," / ",RenderingServer.get_current_rendering_method())
	print("seconds %.2f median %.2f ms mean draws %.1f physics monitor %.3f ms static %.1f MB"%[total*.001,intervals[n/2],draws/(n+1),physics_ms/(n+1),memory/1e6])
	print("%d frames, %.2f fps, p95 %.2f ms, p99 %.2f ms, max %.2f ms, %d over 33.33 ms"%[
		n,1000.*n/total,intervals[int(n*.95)],intervals[int(n*.99)],intervals[n-1],slow])
