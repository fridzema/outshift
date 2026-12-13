extends CanvasLayer
const ICE=Color("69f6db")
const INK=Color("091522ee")
var game
var panel
var hud
var touch
var row
var stats
var hint
var dial
var info
var chart
var radar
var pin
var stick
var pedals={}
var actions={}
var safe=Rect2()
var stick_zone=Rect2()
var driving=false
var page=""
var first
var size
func tint(c):
	var box=StyleBoxFlat.new()
	box.bg_color=c
	box.set_corner_radius_all(4)
	box.content_margin_left=12
	box.content_margin_right=12
	return box

func label(parent,pos,sz,pt,col=Color.WHITE):
	var l=Label.new()
	parent.add_child(l)
	l.position=pos
	l.size=sz
	l.add_theme_font_size_override("font_size",pt)
	l.modulate=col
	l.add_theme_stylebox_override("normal",tint(INK))
	return l

func button(parent,title,fn,w=100):
	var b=Button.new()
	b.text=title
	b.custom_minimum_size=Vector2(w,49)
	b.add_theme_font_size_override("font_size",18)
	for k in ["normal","hover","pressed","focus"]:
		b.add_theme_stylebox_override(k,tint(Color("24445a") if k=="normal" else Color("147c77")))
	b.add_theme_color_override("font_disabled_color",Color("a0b6c4"))
	b.add_theme_stylebox_override("disabled",tint(Color("142635")))
	if fn:b.pressed.connect(fn)
	parent.add_child(b)
	return b

func init(g):
	game=g
	size=get_viewport().get_visible_rect().size
	hud=Control.new()
	add_child(hud)
	stats=label(hud,Vector2(45,28),Vector2(372,47),19,ICE)
	hint=label(hud,Vector2(size.x/2-265,size.y-84),Vector2(530,54),18)
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	dial=label(hud,Vector2(size.x-354,30),Vector2(300,85),21)
	dial.draw.connect(gauges)
	info=label(hud,Vector2(45,87),Vector2.ZERO,16)
	pin=label(hud,Vector2.ZERO,Vector2.ZERO,18,ICE)
	chart=preload("district_map.gd").new()
	chart.game=game
	add_child(chart)
	chart.hide()
	chart.resized.connect(chart.queue_redraw)
	radar=Control.new()
	hud.add_child(radar)
	radar.position=Vector2(141,size.y-132)
	radar.draw.connect(map)
	touch=Control.new()
	touch.visible=false
	hud.add_child(touch)
	stick=Control.new()
	touch.add_child(stick)
	stick.draw.connect(draw_stick)
	for id in ["pause","zoom","rotate","pack","race","tow","shop","use"]:
		actions[id]=touch_button(id.capitalize(),Vector2(122,70))
	actions.rotate.text="Orbit"
	actions.pack.text="Bag"
	for key in ["Slide","Rev","Gas"]:
		pedals[key]=touch_button({"Slide":"Handbrake","Rev":"Brake / R","Gas":"Gas"}[key],Vector2(128,112))
	pedals.Gas.add_theme_color_override("font_color",ICE)
	pedals.Rev.add_theme_color_override("font_color",Color("ffb498"))
	get_viewport().size_changed.connect(resize)
	get_window().focus_exited.connect(release_touch)
	resize()

func touch_button(title,dimensions):
	var b=button(touch,title,null,dimensions.x)
	b.size=dimensions
	# Gameplay handles individual contacts, avoiding duplicate emulated clicks.
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.toggle_mode=true
	b.add_theme_stylebox_override("normal",tint(Color("0b1c2ed9")))
	b.add_theme_stylebox_override("pressed",tint(Color("126a68ee")))
	return b

func resize():
	var viewport=get_viewport()
	var rect=viewport.get_visible_rect()
	size=rect.size
	if OS.has_feature("mobile"):
		var pixels=Rect2(DisplayServer.get_display_safe_area())
		var visible=rect.intersection(viewport.get_screen_transform().affine_inverse()*pixels)
		if visible.has_area():rect=visible
	layout(rect)

func layout(rect):
	release_touch()
	safe=rect
	stats.position=safe.position+Vector2(36,24)
	info.position=safe.position+Vector2(36,81)
	dial.position=Vector2(safe.end.x-336,safe.position.y+24)
	position_hint()
	stick_zone=Rect2(safe.position.x,safe.end.y-270,340,270)
	var right=safe.end.x-30
	var spacing=minf(80.,(safe.size.y-276.)/4.)
	var i=0
	for b in actions.values():
		b.position=Vector2(right-254+(i%2)*132,safe.end.y-160-(4-floori(i/2.))*spacing)
		i+=1
	i=0
	for b in pedals.values():
		b.position=Vector2(right-404+i*138,safe.end.y-144)
		i+=1
	if panel:place_menu(panel.get_parent())

func position_hint():
	var width=minf(530.,safe.size.x-780.) if game.state.touch else 530.
	hint.clip_text=true
	hint.size.x=width
	hint.position=Vector2(safe.get_center().x-width*.5-(55 if game.state.touch else 0),safe.end.y-81)

func place_menu(scroll):
	scroll.position=safe.position+Vector2(36,24)
	scroll.size=Vector2(minf(600 if page=="title" else 688,safe.size.x-72),safe.size.y-48)
	if page=="map":
		scroll.size.x=minf(safe.size.x*.4,450)
		chart.position=scroll.position+Vector2(scroll.size.x+10,0)
		chart.size=Vector2(safe.size.x-scroll.size.x-82,scroll.size.y)

func release_touch():
	game.pad.release_touch()
	for b in actions.values()+pedals.values():b.set_pressed_no_signal(false)

func draw_stick():
	var p=game.pad.origin if game.pad.owner>=0 else stick_zone.get_center()
	p=p.clamp(safe.position+Vector2(98,98),safe.end-Vector2(98,98))
	stick.draw_circle(p,80,INK)
	stick.draw_arc(p,80,0,TAU,48,ICE,2)
	stick.draw_circle(p+game.pad.stick*65,31,ICE)

func map():
	radar.draw_circle(Vector2.ZERO,94,INK)
	var angle=game.cam.rotation.y
	for road in game.nav.roads:
		radar.draw_line(road[0].rotated(angle)*.34,road[1].rotated(angle)*.34,Color.SLATE_GRAY,3)
	var a=game.life
	if a.gate>=0:
		var route=PackedVector2Array([game.flat().rotated(angle)*.34])
		for i in range(a.gate,a.ROUTE.size()):
			route.append(a.ROUTE[i].rotated(angle)*.34)
		radar.draw_polyline(route,Color("30cec6"),4,true)
		radar.draw_line(route[0],route[1],Color.WHITE,4,true)
		radar.draw_arc(route[1],6,0,TAU,24,ICE,2,true)
	if game.nav.route.size():
		var ink=Color.ORANGE if a.jobs.active else ICE
		var path=PackedVector2Array([game.flat().rotated(angle)*.34])
		for p in game.nav.route:path.append(p.rotated(angle)*.34)
		radar.draw_polyline(path,ink,3,true)
		radar.draw_arc(path[-1],6,0,TAU,24,ink,2,true)
	for p in [Vector2.ZERO,Vector2(135,29)]:
		radar.draw_circle(p.rotated(angle)*.34,4,Color.ORANGE)
	var pos=game.flat().rotated(angle)*.34
	if game.car():
		var forward=-game.car().global_basis.z
		var tip=Vector2(forward.x,forward.z).normalized().rotated(angle)
		var side=tip.orthogonal()*5
		radar.draw_colored_polygon(PackedVector2Array([pos+tip*9,pos-tip*6+side,pos-tip*3,pos-tip*6-side]),ICE)
	else:radar.draw_circle(pos,4,ICE)
	radar.draw_string(ThemeDB.fallback_font,Vector2(10,-1),"G",0,-1,12)
	radar.draw_string(ThemeDB.fallback_font,Vector2(135,29).rotated(angle)*.34+Vector2(5,0),"D",0,-1,12)

func gate_hint(a):
	if a.gate==a.ROUTE.size()-1:return "FINISH"
	var incoming=game.goal()-(game.flat() if a.gate==0 else a.ROUTE[a.gate-1])
	var outgoing=a.ROUTE[a.gate+1]-game.goal()
	var turn=incoming.angle_to(outgoing)
	if abs(turn)<PI/4:return "STRAIGHT"
	if abs(turn)>PI*.75:return "U-TURN"
	return "RIGHT" if turn>0 else "LEFT"

func update():
	if page:return
	var s=game.state
	var c=game.car()
	stats.text="OUTSHIFT    /    %s       $%05d"%[s.mode.to_upper(),s.cash]
	if game.network.practice:stats.text="PRACTICE    /    NO REWARDS"
	if game.checkpoints.failed:stats.text="AUTOSAVE FAILED   /   Check storage"
	if driving!=(c!=null):
		driving=c!=null
		if s.touch:release_touch()
	if touch.visible!=s.touch:position_hint()
	touch.visible=s.touch
	radar.position=Vector2(safe.position.x+135,safe.end.y-(345 if s.touch else 132))
	radar.scale=Vector2.ONE*(.83 if s.touch else 1.)
	hint.text=game.prompt()
	hint.visible=true
	if s.touch:
		stick.queue_redraw()
		for b in pedals.values():b.visible=driving
		actions.race.visible=driving and not game.life.jobs.active and not game.network.practice
		actions.race.text="Cancel" if game.life.gate>=0 else "Race"
		actions.tow.visible=driving
		actions.shop.visible=game.near_shop() and not game.network.practice
		actions.use.visible=not driving or c.linear_velocity.length()<=2.
		actions.use.text="Exit" if driving else "Use"
		if game.network.practice:
			actions.use.visible=true
			actions.use.text="Network"
		if game.notice:
			hint.text=game.notice
		elif driving:
			hint.visible=false
		else:
			hint.text=hint.text.get_slice("     G",0).trim_prefix("E").trim_prefix("I").strip_edges()
			if hint.text=="Inventory":hint.visible=false
	radar.queue_redraw()
	dial.visible=c!=null
	if c:
		dial.queue_redraw()
		dial.text="%03d km/h   %s   %d rpm\n%s    %d%%"%[c.linear_velocity.length()*3.6,"R" if c.gear<=0 else str(c.gear),c.rpm,game.names[c.kind],c.condition.min()]
	var a=game.life
	var lines=""
	if a.gate>=0:
		var clock="START IN %d"%ceili(-a.timer) if a.timer<0 else "%.2f s"%a.timer
		lines="HARBOR RUN    %d / %d     %s\n%s    %d m\n"%[a.gate+1,a.ROUTE.size(),clock,gate_hint(a),roundi(game.goal().distance_to(game.flat()))]
		lines+=a.split_text()+"\n"
	if a.jobs.active:
		var o=a.jobs.order()
		lines="DELIVER   %s   /   $%d%s\n%s\n"%[o.item,o.pay," + $30" if a.jobs.clean else "",a.jobs.status(s.bag,game.flat()) if c else "Enter a vehicle"]
	elif game.nav.current:
		lines="ROUTE   /   "+game.nav.STOPS[game.nav.current].client+"\n"
	if game.nav.route.size() and game.nav.remaining>5 and (not a.jobs.active or (c and s.bag.has(a.jobs.order().item))):
		if a.jobs.active:
			lines=lines.get_slice("\n",0)+"\n"+a.jobs.order().client+"    /    %d m left\n"%roundi(game.nav.remaining)
		if game.nav.route.size()>1 or not a.jobs.active:lines+=game.nav.cue(game.flat())+"\n"
	if a.chain>0:lines+="  DRIFT   %d pts   %d°  \n"%[a.chain,c.slip if c else 0]
	if game.debug:lines+="  %d fps   %.1f ms    %d draws    %d active bodies    %.0f MB    %d traffic  "%[Engine.get_frames_per_second(),Performance.get_monitor(Performance.TIME_PROCESS)*1000,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS),Performance.get_monitor(Performance.MEMORY_STATIC)/1e6,game.world.active_traffic+game.world.active_npcs]
	if game.debug and c:
		lines+="\n%.1f m/s²   yaw %+.1f°/s   steer %+.1f°   /   rpm %d   gear %d"%[c.acceleration.length(),rad_to_deg(c.angular_velocity.y),rad_to_deg(c.telemetry[0].steering),c.rpm,c.gear]
		for i in 4:
			var w=c.telemetry[i]
			lines+="\n%s %dmm  %dN  Fx/y %d/%d  %+.1f°  %+.2f  %drad/s  %d/%dNm"%[["FL","FR","RL","RR"][i],w.travel*1000,w.load_n,w.longitudinal_n,w.lateral_n,rad_to_deg(w.slip_angle),w.ratio,c.spin[i],w.torque,w.brake]
	info.text=lines.strip_edges()
	info.visible=lines!=""
	pin.visible=a.gate>=0 or (game.nav.route.size()>0 and game.nav.remaining>5)
	if pin.visible:
		var diff=(game.goal() if a.gate>=0 else game.nav.route[0])-game.flat()
		var bearing=diff.rotated(game.cam.rotation.y)
		pin.text=["→","↘","↓","↙","←","↖","↑","↗"][posmod(roundi(bearing.angle()/(PI*.25)),8)]
		pin.modulate=Color.ORANGE if a.jobs.active else ICE
		pin.position=size*.5+bearing.normalized()*210-pin.size*.5

func line():
	row=HBoxContainer.new()
	panel.add_child(row)
func choice(title,fn,w=110):
	var b=button(row,title,fn,w)
	if game.state.touch:b.custom_minimum_size.y=68
	if not first:first=b
	return b
func note(t,pt=17,col=Color("c6d9e2")):
	var l=label(panel,Vector2.ZERO,Vector2.ZERO,pt,col)
	l.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	l.text=t
	return l

func section(title):
	var l=note(title,14,ICE)
	l.custom_minimum_size.y=34
	l.vertical_alignment=VERTICAL_ALIGNMENT_BOTTOM

func title_screen(d):
	var brand=HBoxContainer.new()
	panel.add_child(brand)
	brand.add_theme_constant_override("separation",17)
	var icon=TextureRect.new()
	icon.texture=preload("res://outshift.svg")
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size=Vector2(76,76)
	brand.add_child(icon)
	var title=Label.new()
	var font=FontVariation.new()
	font.base_font=ThemeDB.fallback_font
	font.variation_embolden=.85
	font.variation_transform=Transform2D(Vector2.RIGHT,Vector2(-.18,1),Vector2.ZERO)
	font.spacing_glyph=4
	title.add_theme_font_override("font",font)
	title.add_theme_font_size_override("font_size",56)
	title.text="OUTSHIFT "
	brand.add_child(title)
	note("G R E Y H A V E N     /     D I S T R I C T   0 7",15,ICE)
	section("AUTOMOTIVE LIFE")
	line()
	choice("Online career     /     OUTSHIFT Network",menu.bind("online"),492)
	var cp=game.checkpoints
	for mode in ["career","sandbox"]:
		if cp.exists(cp.slot(mode)):
			line()
			choice("Continue   /   "+mode.capitalize(),game.load_session.bind(mode),344)
	line()
	var enter=choice("New career   →",game.new_session.bind("career"),197)
	enter.add_theme_stylebox_override("normal",tint(Color("147c77")))
	choice("Sandbox",game.new_session.bind("sandbox"),139)
	choice("Load game",menu.bind("slots"),150)
	if game.notice:note(game.notice,17,Color("f6bc75"))
	section("MOTOR WORKS")
	note("Start with a Vela. Earn $250 on Harbor Run and save for
a neglected Kestrel. Find it at G → Market.
Sandbox unlocks three cars in a separate save.")
	section("CONTROLS")
	var guide="Drag to steer. Hold Gas to drive and Brake to reverse.
Tap Use to interact and the minimap for directions." if d.touch else "WASD   Move or drive       E   Interact       G   Workshop
Space   Handbrake   R   Race     M   Map     P   Phone"
	note(guide)
	section("SESSION")
	var i=0
	for pair in [["night","Rain after dark","Clear daylight"],["quality","Quality   /   %d"%game.quality_fps,"Performance   /   60"],["assist","Assists on","Assists off"],["touch","Touch enabled","Touch disabled"]]:
		if pair[0]=="touch" and OS.has_feature("mobile"):continue
		if i%2==0:
			line()
			row.add_theme_constant_override("separation",8)
		choice(pair[1] if d[pair[0]] else pair[2],game.toggle.bind(pair[0]),260)
		i+=1
	if d.best:note("Harbor Run     /     Personal best    %.2f s"%d.best,16,ICE)

func slots_screen(id):
	var cp=game.checkpoints
	note("GREYHAVEN     /     SAVES",24,ICE)
	line()
	choice("Back",menu.bind("pause" if cp.active else "title"))
	if id=="slots":
		for mode in ["career","sandbox"]:
			for manual in [false,true]:
				var file=cp.slot(mode,manual)
				if cp.exists(file):
					line()
					choice(mode.capitalize()+("   /   Manual" if manual else "   /   Automatic"),menu.bind("load_"+mode) if manual else game.load_session.bind(mode),332)
		if cp.prefix=="user://outshift-":
			for file in ["user://greyhaven.json","user://greyhaven-auto.json"]:
				if cp.exists(file):
					line()
					choice("Legacy   /   "+file.get_file(),menu.bind("legacy_auto" if file.ends_with("-auto.json") else "legacy_manual"),410)
		note("Legacy slots open in Sandbox. Original files stay intact.\nFuture checkpoints use the selected mode’s automatic slot.")
	elif id.begins_with("legacy_"):
		section("LEGACY   /   SANDBOX")
		note("Continue in Sandbox? Further checkpoints replace its
autosave. The original slot stays intact.")
		line()
		var file="user://greyhaven-auto.json" if id=="legacy_auto" else "user://greyhaven.json"
		choice("Import into Sandbox",game.load_session.bind("sandbox",false,file),310)
	else:
		var mode=id.get_slice("_",1)
		var fresh=id.begins_with("replace")
		section(mode.to_upper())
		note("Replace the "+mode+" autosave?\nYour manual save and the other mode are kept." if fresh else "Load the manual save? Further progress will replace\nthe "+mode+" autosave.")
		line()
		choice("Confirm new "+mode if fresh else "Load manual save",game.new_session.bind(mode,true) if fresh else game.load_session.bind(mode,true),300)
	first.grab_focus.call_deferred()

func market_screen(d):
	choice("Garage",menu.bind("shop"),145).disabled=not game.garage_car()
	section("PORT EXCHANGE     /     LOCAL STOCK")
	note("Complete Harbor Run for $250 or take delivery jobs.\nBuy at Motor Works. Cars arrive in a free forecourt bay.")
	for i in game.cars.size():
		var rec=game.Fleet.record(d,i)
		var c=game.cars[i]
		var owned=rec.status=="owned"
		section(game.Fleet.LABELS[i]+"    /    "+game.Fleet.IDS[i]+"    •    "+rec.status.to_upper())
		if rec.status=="sold":continue
		note("%s   •   %s km\nEngine %d%%   Gearbox %d%%   Tires %d%%   Body %d%%"%[game.Fleet.SOURCES[i],int(rec.km),c.condition[0],c.condition[1],c.condition[3],c.condition[5]],17)
		if not i:continue
		if c.condition[0]<=0:note("Seized engine   /   Budget $145 for a replacement",17,Color("ffb473"))
		line()
		if owned:
			choice("Inspect",game.inspect_owned.bind(i),144).disabled=not game.at_shop(c.position) or not game.near_shop()
			choice("Sell   $%d"%game.Fleet.value(i,c),menu.bind("sell_"+str(i)),160).disabled=d.seat==i or not game.near_shop() or not game.at_shop(c.position)
		else:
			var price=game.Fleet.PRICES[i]
			choice("Buy   $%d"%price,game.trade_car.bind(i,true),194).disabled=not game.near_shop() or d.cash<price

func build_screen(d):
	var c=game.selected()
	var rec=game.Fleet.record(d,game.index)
	choice("Service",menu.bind("shop"),132)
	choice("Tires",menu.bind("tires"))
	choice("Orbit",game.inspect_car)
	section(game.Fleet.LABELS[game.index]+"    /    "+game.Fleet.IDS[game.index])
	note("%d km   •   Paid $%d   •   Est. value $%d"%[int(rec.km),rec.paid,game.Fleet.value(game.index,c)],17,ICE)
	if c.condition[0]<=0:note("ENGINE SEIZED    /    Replace the long block",18,Color("ffb473"))
	for slot in game.Fleet.SLOTS:
		var hp=c.condition[game.Fleet.SLOTS[slot]]
		var current=game.Fleet.PARTS[rec[slot]]
		section("%s    /    %s    •    %d%%"%[slot.to_upper(),current.label,hp])
		for key in game.Fleet.PARTS:
			var part=game.Fleet.PARTS[key]
			if part.slot!=slot or not game.Fleet.compatible(rec.model,key):continue
			var spare=rec.spares.has(key)
			var installed=rec[slot]==key
			if installed and hp>0:continue
			var title="Refit   %d%%"%rec.spares[key] if spare else "Buy   $%d"%part.price
			var base=c.spec.torque*(1.+c.mods[0]*.26) if slot=="engine" else c.spec.final_drive
			var comparison="%.0f → %.0f Nm" if slot=="engine" else "%.2f → %.2f final drive"
			note((comparison%[base*current.scale,base*part.scale])+"   /   "+part.note,16)
			line()
			choice(part.label+"   /   "+title,game.fit_part.bind(key),360).disabled=not spare and d.cash<part.price
			if spare:choice("Sell   $%d"%game.Fleet.offer(rec,key),game.fit_part.bind(key,true),148)
	section("SERVICE HISTORY")
	for i in range(rec.history.size()-1,-1,-1):note(rec.history[i],16,ICE)

func menu(id):
	if id=="" and not game.network.practice:
		if game.checkpoints.prefix and not game.checkpoints.active:return
		game.checkpoints.active=true
	page=id
	chart.visible=id=="map"
	game.get_tree().paused=id!=""
	hud.visible=!id
	release_touch()
	if panel:panel.get_parent().queue_free()
	panel=null
	first=null
	if !id:return
	var scroll=ScrollContainer.new()
	add_child(scroll)
	place_menu(scroll)
	scroll.follow_focus=true
	var backing=tint(Color("07141df4"))
	backing.content_margin_top=20
	backing.content_margin_bottom=16
	if id=="title":
		backing.content_margin_left=28
		backing.content_margin_right=20
		backing.border_width_top=3
		backing.border_color=ICE
	scroll.add_theme_stylebox_override("panel",backing)
	panel=VBoxContainer.new()
	scroll.add_child(panel)
	panel.add_theme_constant_override("separation",9)
	var d=game.state
	var a=game.life
	if id=="online":
		game.network.draw_phone(self)
		return
	if id=="title":
		title_screen(d)
		first.grab_focus.call_deferred()
		return
	if id=="slots" or id.begins_with("legacy_") or id.begins_with("replace_") or id.begins_with("load_"):
		slots_screen(id)
		return
	if id=="map":
		map_screen()
		return
	var heading={"phone":"PHONE","build":"INSPECTION","market":"MARKET","shop":"MOTOR WORKS","pack":"INVENTORY","pause":"PAUSED","reset":"NEW GAME"}
	note(heading.get(id,id.to_upper())+"    /    $%d"%d.cash,32,Color.WHITE)
	note("AUTOSAVE FAILED   /   Check storage" if game.checkpoints.failed else (game.notice.left(56) if game.notice else "GREYHAVEN     /     PORT  07"),16,ICE)
	line()
	choice("Resume",menu.bind(""),156)
	if id in ["pause","reset"]:
		if id=="pause":choice("Map",menu.bind("map"),82)
		choice("Load",game.action.bind("load"))
		if id=="pause":choice("Save",game.action.bind("save"))
		choice("Title",game.leave_session)
		line()
		choice("Phone",menu.bind("phone"),130)
		choice("Steering   %d%%"%(game.pad.sensitivity*100),game.tune_input.bind("sensitivity"),206)
		choice("Deadzone   %d%%"%roundi(game.pad.deadzone*100),game.tune_input.bind("deadzone"),190)
		var guide="Drag the left stick to move or steer. Push fully to sprint.\nUse collects parts and enters cars. Brake to stop or reverse.\nRace starts a run. Tap Tow to return to the garage." if d.touch else "WASD   Move / drive      Shift   Sprint      Space   Handbrake\nE   Collect / enter / exit      I   Pack      G   Workshop      T   Tow\nR   Harbor Run      Q / F   Orbit      Wheel   Zoom      Esc   Pause"
		note(guide+"\n\nCollect the board by the coupe. Build an ECU at the shop.\nDrive north to start a timed run or east to drift at D.\nReturn to G for parts and repairs.  Best   %.2f s"%d.best)
		for pair in [["night","Rain after dark","Clear daylight"],["quality","Quality   /   %d"%game.quality_fps,"Performance   /   60"],["assist","Assists on","Assists off"],["touch","Touch enabled","Touch disabled"]]:
			if pair[0]=="touch" and OS.has_feature("mobile"):continue
			line()
			choice(pair[1] if d[pair[0]] else pair[2],game.toggle.bind(pair[0]),260)
	elif id=="phone":preload("src/phone.gd").show(self,game)
	elif id=="build":build_screen(d)
	elif id=="market":market_screen(d)
	elif id.begins_with("sell_"):
		var i=int(id.get_slice("_",1))
		choice("Back",menu.bind("market"))
		section(game.Fleet.LABELS[i])
		note("Sell this vehicle including all its stored parts?
The sale is final.")
		line()
		choice("Sell for $%d"%game.Fleet.value(i,game.cars[i]),game.trade_car.bind(i,false),262)
	elif id=="deliveries":
		choice("Inventory",menu.bind("pack"),155)
		section("PORT DISPATCH    /    %d COMPLETED"%a.jobs.completed)
		note("Keep the part in your pack. Stop inside the amber ring for 1.5 s.\nAvoid heavy impacts for a $30 bonus. Each job earns 40 driving XP.")
		for key in a.jobs.ORDERS:
			var o=a.jobs.ORDERS[key]
			if a.jobs.active and a.jobs.active!=key:continue
			section("%s    /    %d m"%[o.client.to_upper(),game.nav.distance(game.flat(),game.nav.path(game.flat(),key))])
			line()
			var ready=d.bag.has(o.item)
			var title="Deliver "+o.item+"    $%d"%o.pay if ready else "Need "+o.item
			if a.jobs.active:
				choice("Cancel delivery",game.dispatch.bind(""),252)
			else:
				var take=choice(title,game.dispatch.bind(key),252)
				take.disabled=not ready or not game.near_shop() or a.gate>=0
			label(row,Vector2.ZERO,Vector2.ZERO,16).text="In pack   ×%d     /     Shop   $%d"%[d.bag.get(o.item,0),a.ITEMS[o.item][2]]
		if a.gate>=0:note("Finish or cancel Harbor Run first.")
		elif not game.near_shop():note("New orders available at Motor Works.")
	elif id in ["tires","wash"]:
		var c=game.selected()
		choice("Motor Works",menu.bind("shop"),162)
		choice("Orbit",game.inspect_car)
		section(game.names[c.kind].to_upper()+"     /     "+("TIRE RACK" if id=="tires" else "WASH BAY"))
		if id=="wash":
			note("Dirt   %d%%"%roundi(c.dirt*100))
			line()
			var price="Detail kit" if d.bag.has("Detail") else "$%d"%a.quote(c,9)
			choice("Clean   /   "+price,game.install.bind(9),255).disabled=c.dirt<=0
		else:
			var sets=game.TireShop.stock(d,c)
			for key in game.TireShop.TYPES:
				var tire=game.TireShop.TYPES[key]
				var fitted=sets.mounted==key
				var status="Buy   $%d"%tire.price
				if sets.rack.has(key):status="Refit   %d%%"%sets.rack[key]
				if fitted:status="Installed   %d%%"%c.condition[3]
				line()
				var fit=choice(tire.name+"     /     "+status,game.fit_tires.bind(key),360)
				fit.disabled=fitted or (not sets.rack.has(key) and tire.price>d.cash)
				note(tire.text,17,ICE)
	elif id=="shop":
		var c=game.selected()
		note("%s    /    %s    /    Dirt %d%%"%[game.names[c.kind],["FWD","RWD","AWD"][c.kind],c.dirt*100])
		choice("Parts & craft",menu.bind("pack"),182)
		choice("Next car",game.cycle,130)
		choice("Deliveries",menu.bind("deliveries"),135)
		line()
		choice("Inspect & fit",menu.bind("build"),163)
		choice("Tire rack",menu.bind("tires"),143)
		if d.mode=="career":choice("Market",menu.bind("market"),127)
		choice("Orbit",game.inspect_car)
		var pace=a.record(c.kind)
		if pace.size():note("HARBOR RUN     /     Car best    %.2f s     •     District best    %.2f s"%[pace[-1],d.best],16,ICE)
		section("SERVICE     /     CONDITION AND COST")
		line()
		for i in [8,9]:
			var service="Full repair" if i==8 else "Wash"
			var kit="Service" if i==8 else "Detail"
			var payment="Use "+kit+" kit" if d.bag.has(kit) else "$%d"%a.quote(c,i)
			var b=choice(service+"    /    "+payment,game.install.bind(i),305)
			b.disabled=c.condition.min()>=100 if i==8 else c.dirt<=0
		for i in a.COMPONENTS.size():
			if i%2==0:line()
			var price=a.quote(c,10+i)
			var title="%s  %d%%    %s"%[a.COMPONENTS[i],floori(c.condition[i]),"Repair  $%d"%price if price else "Ready"]
			var b=choice(title,game.install.bind(10+i),305)
			b.disabled=price==0
		section("PARTS     /     CURRENT → NEXT")
		for i in a.PARTS.size():
			if i%2==0:line()
			if i==1:
				choice("Tires   /   "+game.TireShop.TYPES[c.compound].name,menu.bind("tires"),305)
				continue
			var cost="ECU" if i==0 and not c.mods[0] and d.bag.has("ECU") else "$%d"%a.quote(c,i)
			var b=choice("%s   %s   %s"%[a.PARTS[i],a.preview(c,i),cost],game.install.bind(i),305)
			b.add_theme_font_size_override("font_size",16)
	else:
		choice("Deliveries",menu.bind("deliveries"),170)
		choice("Phone",menu.bind("phone"),125)
		if d.mode=="career":choice("Market",menu.bind("market"),134)
		note("Pack %.1f kg   /   %d kg     •     Locker access at G"%[a.weight(),24+a.level("Fitness")*2])
		for k in d.xp:note("%s    LV %d    /    %d XP"%[k,a.level(k),d.xp[k]])
		if game.near_shop():
			for key in a.RECIPES:
				line()
				choice("Make "+key,game.item.bind(key,"make"),160)
				label(row,Vector2.ZERO,Vector2.ZERO,15).text=" + ".join(a.RECIPES[key])
		for key in a.ITEMS:
			if not game.near_shop() and not d.bag.has(key):continue
			line()
			label(row,Vector2.ZERO,Vector2(153,0),16).text="%s ×%d"%[key,d.bag.get(key,0)]
			choice("Drop",game.item.bind(key,"drop"),74)
			if game.near_shop():
				for op in ["Buy","Sell","Store","Take"]:
					var title=op
					if op=="Buy":title+=" $%d"%a.ITEMS[key][2]
					if op=="Sell":title+=" $%d"%a.Stock.resale(key)
					if op=="Take":title+=" %d"%d.locker.get(key,0)
					choice(title,game.item.bind(key,op),90)
	first.grab_focus.call_deferred()

func map_screen():
	var nav=game.nav
	var a=game.life
	var locked=a.gate>=0 or a.jobs.active!=""
	var selected=a.jobs.active if a.jobs.active else nav.selected
	note("DISTRICT MAP",32,Color.WHITE)
	section("HARBOR RUN" if a.gate>=0 else ("DELIVERY IN PROGRESS" if locked else "CHOOSE A DESTINATION"))
	line()
	choice("Resume",menu.bind(""),156)
	if selected and not locked:choice("Clear route",game.navigate.bind(""),172)
	var n=0
	for key in nav.STOPS:
		n+=1
		line()
		var stop=nav.STOPS[key]
		var distance=nav.distance(game.flat(),nav.path(game.flat(),key))
		var b=choice("%02d    %-20s   %d m"%[n,stop.client,roundi(distance)],game.navigate.bind(key),365)
		b.disabled=locked
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		if key==selected:b.add_theme_color_override("font_disabled_color",Color.ORANGE)
		if key==selected:b.add_theme_stylebox_override("normal",tint(Color("147c77")))
		if not locked:
			b.mouse_entered.connect(chart.show_route.bind(key))
			b.focus_entered.connect(chart.show_route.bind(key))
	chart.show_route(selected)
	first.grab_focus.call_deferred()

func gauges():
	var c=game.car()
	if !c:return
	var ratio=clampf(c.rpm/7100.,0.,1.)
	for i in 30:
		var color=Color("314353")
		if i<ratio*30:color=ICE if i<25 else Color.CORAL
		dial.draw_rect(Rect2(15+i*9,77,7,5),color)

func handle_touch(event):
	var pad=game.pad
	var index=-2
	var release=false
	var canceled=false
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		if pad.joystick(event,stick_zone,driving):return true
		index=event.index
		if event is InputEventScreenTouch:
			release=not event.pressed
			canceled=event.canceled
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.device!=InputEvent.DEVICE_ID_EMULATION:
		release=not event.pressed
	elif not (event is InputEventMouseMotion and pad.fingers.has(index)):
		return false
	var tracked=pad.fingers.has(index)
	var old=pad.fingers.get(index,"")
	pad.fingers.erase(index)
	if old:
		var held=old in pad.fingers.values()
		if pedals.has(old):
			pad.holds[old]=held
			pedals[old].set_pressed_no_signal(held)
		else:
			var b=actions[old]
			var inside=b.visible and b.get_global_rect().has_point(event.position)
			b.set_pressed_no_signal(held or (inside and not release))
			if not release:pad.fingers[index]=old
			elif inside and not canceled:game.action(old)
			return true
	if release:return tracked
	if not tracked:
		if event is InputEventScreenDrag:return false
		for id in actions:
			var b=actions[id]
			if b.visible and b.get_global_rect().has_point(event.position):
				pad.fingers[index]=id
				b.set_pressed_no_signal(true)
				return true
	for key in pedals:
		if pedals[key].visible and pedals[key].get_global_rect().has_point(event.position):
			pad.holds[key]=true
			pad.fingers[index]=key
			pedals[key].set_pressed_no_signal(true)
			return true
	# Retain a coasting finger across gaps between pedals.
	if not tracked and (event.position-radar.position).length()<=94.*radar.scale.x:
		game.action("map")
		return true
	if tracked:pad.fingers[index]=""
	return tracked
