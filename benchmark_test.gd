extends SceneTree
var g
var out
var last=0
var ms=[]
var draws=0
var peak=0
var physics=0.
var start=0

func _initialize():call_deferred("run")

func sample():
	var now=Time.get_ticks_usec()
	if last:ms.append((now-last)*.001)
	last=now
	draws+=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	peak=maxf(peak,Performance.get_monitor(Performance.MEMORY_STATIC))
	physics+=Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.

func snap(id):
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	assert(image.save_png(out+"/"+id+".png")==OK)
	print(id," speed ",g.actor().linear_velocity.length() if g.car() else 0," slip ",g.car().slip if g.car() else 0," npcs ",g.world.active_npcs+g.world.active_traffic," bodies ",Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))

func run():
	out="res://artifacts/"+OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	g=preload("main.tscn").instantiate()
	root.add_child(g)
	g.ui.menu("")
	for i in 6:await process_frame
	print(RenderingServer.get_video_adapter_name()," ",RenderingServer.get_current_rendering_method()," ",root.size," quality ",g.state.quality)
	process_frame.connect(sample)
	await snap("works")
	g.interact()
	g.interact()
	var c=g.car()
	g.action("shop")
	g.camera(1.,true)
	for i in 3:await process_frame
	await snap("garage")
	g.ui.menu("")
	g.ui.hud.hide()
	g.cam.set_process(false)
	await process_frame
	g.cam.position=Vector3(3.1,2.1,-4.8)
	g.cam.look_at(Vector3(0,.78,0))
	await snap("coupe")
	g.ui.hud.show()
	g.notice=""
	c.park(Vector3(0,.62,-16),0.)
	g.zoom=1.5
	for night in [false,true]:
		g.state.night=night
		g.settings()
		g.camera(1.,true)
		for i in 4:await process_frame
		await snap("rain" if night else "day")
	g.state.touch=true
	for i in 2:await process_frame
	await snap("touch")
	g.state.touch=false
	c.park(Vector3(128,.7,57),0.)
	g.zoom=.94
	g.camera(1.,true)
	for i in 8:await physics_frame
	for i in 410:
		await physics_frame
		g.pad.holds.Gas=i<310
		g.pad.stick.x=.75 if i>205 and i<305 else 0.
		g.pad.holds.Slide=i>235 and i<280
		if i==180:snap("driving")
		if i==340:snap("drift")
	for i in int(OS.get_environment("EXTRA_FRAMES")):await process_frame
	process_frame.disconnect(sample)
	var n=ms.size()
	var total=ms.reduce(func(a,b):return a+b)
	ms.sort()
	print("n %d seconds %.2f fps %.2f p50 %.1f p95 %.1f p99 %.1f max %.1f over33 %d mean_draw %.1f physics_monitor_ms %.3f static_MB %.1f"%[n,total*.001,n*1000./total,ms[n/2],ms[int(n*.95)],ms[int(n*.99)],ms[-1],ms.filter(func(v):return v>33.33).size(),draws/(n+1),physics/(n+1),peak/1e6])
	g.close_game()
