extends SceneTree
# Visual probe: captures fixed views and samples frame intervals. LOOK_DIR receives PNGs; LOOK_TAG names them.
func _initialize():call_deferred("run")
func shot(name):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("LOOK_DIR").path_join(OS.get_environment("LOOK_TAG")+"-"+name+".png"))
func run():
	var g=preload("main.tscn").instantiate()
	root.add_child(g)
	g.checkpoints.prefix="user://look-%s-"%OS.get_process_id()
	g.new_session("sandbox",true)
	g.ui.menu("")
	for i in 90:await process_frame
	await shot("yard")
	g.seat(0)
	g.camera(1.,true)
	for i in 30:await physics_frame
	g.pad.holds.Gas=true
	var t=PackedFloat64Array()
	var last=Time.get_ticks_usec()
	for i in 600:
		await process_frame
		var now=Time.get_ticks_usec()
		t.append((now-last)/1000.)
		last=now
		if i==240:await shot("drive")
	g.pad.holds.Gas=false
	t.sort()
	var sum=0.
	for x in t:sum+=x
	print("LOOK ",RenderingServer.get_video_adapter_name()," ",RenderingServer.get_current_rendering_method()," fps %.1f p95 %.2f ms p99 %.2f max %.2f"%[1000.*t.size()/sum,t[int(t.size()*.95)],t[int(t.size()*.99)],t[-1]])
	quit()
