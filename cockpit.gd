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
var radar
var pin
var stick
var pedals={}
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
	b.pressed.connect(fn)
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
	radar=Control.new()
	hud.add_child(radar)
	radar.position=Vector2(141,size.y-132)
	radar.draw.connect(map)
	touch=Control.new()
	hud.add_child(touch)
	stick=Control.new()
	touch.add_child(stick)
	stick.draw.connect(draw_stick)
	for i in 7:
		var id=["use","shop","pack","race","pause","zoom","rotate"][i]
		var b=button(touch,["Use","Shop","Bag","Run","Ⅱ","+","↻"][i],game.action.bind(id),81)
		b.position=Vector2(size.x-138,125+56*i)
		b.focus_mode=Control.FOCUS_NONE
	for i in 3:
		var key=["Slide","Rev","Gas"][i]
		var b=button(touch,key,func():pass,96)
		b.size.y=94
		pedals[key]=b
		b.position=Vector2(size.x-350+i*104,size.y-197)
		b.button_down.connect(func():game.pad.holds[key]=true)
		b.button_up.connect(func():game.pad.holds[key]=false)
		b.focus_mode=Control.FOCUS_NONE

func draw_stick():
	var p=game.pad.origin if game.pad.owner>=0 else Vector2(157,size.y-142)
	stick.draw_circle(p,80,INK)
	stick.draw_arc(p,80,0,TAU,48,ICE,2)
	stick.draw_circle(p+game.pad.stick*65,31,ICE)

func map():
	radar.draw_circle(Vector2.ZERO,94,INK)
	var angle=game.yaw
	for x in [-180,-90,0,90,180]:
		radar.draw_line(Vector2(x,-196).rotated(angle)*.34,Vector2(x,164).rotated(angle)*.34,Color.SLATE_GRAY,3)
	for z in [-196,-106,-16,74,164]:
		radar.draw_line(Vector2(-180,z).rotated(angle)*.34,Vector2(180,z).rotated(angle)*.34,Color.SLATE_GRAY,3)
	for p in [Vector2.ZERO,Vector2(135,29),game.goal(),game.flat()]:
		radar.draw_circle(p.rotated(angle)*.34,4,ICE if p==game.flat() else Color.ORANGE)
	radar.draw_string(ThemeDB.fallback_font,Vector2(10,-1),"G",0,-1,12)
	radar.draw_string(ThemeDB.fallback_font,Vector2(135,29).rotated(angle)*.34+Vector2(5,0),"D",0,-1,12)

func update():
	if page:return
	var s=game.state
	var c=game.car()
	stats.text="OUTSHIFT    /    GREYHAVEN       $%05d"%s.cash
	hint.text=game.prompt()
	touch.visible=s.touch
	radar.visible=!s.touch
	stick.queue_redraw()
	radar.queue_redraw()
	dial.visible=c!=null
	if c:
		dial.queue_redraw()
		dial.text="%03d km/h   %s   %d rpm\n%s    %d%%"%[c.linear_velocity.length()*3.6,"R" if c.gear<=0 else str(c.gear),c.rpm,game.names[c.kind],c.condition.min()]
	var a=game.life
	var lines=""
	if a.gate>=0:lines="  HARBOR RUN    %d / 8     %.2f s  \n"%[a.gate+1,a.timer]
	if a.chain>0:lines+="  DRIFT   %d pts   %d°  \n"%[a.chain,c.slip if c else 0]
	if game.debug:lines+="  %d fps   %.1f ms    %d draws    %d active bodies    %.0f MB    %d traffic  "%[Engine.get_frames_per_second(),Performance.get_monitor(Performance.TIME_PROCESS)*1000,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS),Performance.get_monitor(Performance.MEMORY_STATIC)/1e6,game.world.active_traffic+game.world.active_npcs]
	info.text=lines.strip_edges()
	info.visible=lines!=""
	pin.visible=a.gate>=0
	if pin.visible:
		var diff=game.goal()-game.flat()
		pin.position=size*.5+diff.rotated(game.yaw).normalized()*210
		pin.text="◆ %dm"%diff.length()

func line():
	row=HBoxContainer.new()
	panel.add_child(row)
func choice(title,fn,w=110):
	var b=button(row,title,fn,w)
	if not first:first=b
	return b
func note(t,pt=17):
	label(panel,Vector2.ZERO,Vector2.ZERO,pt,ICE).text=t
func menu(id):
	page=id
	game.get_tree().paused=id!=""
	hud.visible=!id
	game.pad.holds.clear()
	game.pad.fingers.clear()
	game.pad.stick=Vector2.ZERO
	game.pad.owner=-1
	if panel:panel.get_parent().queue_free()
	panel=null
	first=null
	if !id:return
	var scroll=ScrollContainer.new()
	add_child(scroll)
	scroll.position=Vector2(45,30)
	scroll.size=Vector2(688,size.y-60)
	scroll.add_theme_stylebox_override("panel",tint(Color("091522fa")))
	panel=VBoxContainer.new()
	scroll.add_child(panel)
	panel.add_theme_constant_override("separation",9)
	var d=game.state
	var a=game.life
	note("O U T S H I F T" if id=="title" else id.to_upper()+"    /    $%d"%d.cash,42)
	note("G R E Y H A V E N    •    PORT  07     /     "+game.notice.left(33))
	line()
	choice("Enter district" if id=="title" else "Resume",menu.bind(""),156)
	if id in ["title","pause","reset"]:
		choice("Load",game.action.bind("load"))
		if id=="pause":choice("Save",game.action.bind("save"))
		choice("Confirm reset" if id=="reset" else "New game",game.reset_game if id=="reset" else menu.bind("reset"))
		note("WASD   Move / drive      Shift   Sprint      Space   Handbrake\nE   Collect / enter / exit      I   Pack      G   Workshop      T   Tow\nR   Harbor Run      Q / F   Orbit      Wheel   Zoom      Esc   Pause\n\nCollect the board by the coupe. Build an ECU at the shop.\nDrive north to start a timed run or east to drift at D.\nReturn to G for parts and repairs.  Best   %.2f s"%d.best)
		for pair in [["night","Rain after dark","Clear daylight"],["quality","Quality   /   30","Performance   /   60"],["assist","Assists on","Assists off"],["touch","Touch enabled","Touch disabled"]]:
			line()
			choice(pair[1] if d[pair[0]] else pair[2],game.toggle.bind(pair[0]),260)
	elif id=="shop":
		var c=game.selected()
		note("%s    /    %s    /    Dirt %d%%"%[game.names[c.kind],["FWD","RWD","AWD"][c.kind],c.dirt*100])
		choice("Parts & craft",menu.bind("pack"),182)
		choice("Next vehicle",game.cycle,165)
		note("Motor %d   Gearbox %d   Springs %d   Tires %d   Brakes %d   Body %d"%c.condition)
		for i in 10:
			if i%2==0:line()
			var item=["Engine","Tires","Suspension","Brakes","LSD","Paint","Rims","Ride height","Full repair","Wash"][i]
			var to=["+26%","+16%","+32%","+28%","Lock","Alt","Gold","−55mm","",""][i]
			if i<8 and c.mods[i]:to="Stock"
			choice("%s  →  %s   $%d"%[item,to,a.quote(c,i)],game.install.bind(i),305)
	else:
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
					if op=="Take":title+=" %d"%d.locker.get(key,0)
					choice(title,game.item.bind(key,op),90)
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
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):return false
	var pad=game.pad
	var old=pad.fingers.get(event.index,"")
	if old:
		pad.holds[old]=false
		pad.fingers.erase(event.index)
	if event is InputEventScreenTouch and not event.pressed:return old!=""
	for key in pedals:
		if pedals[key].get_global_rect().has_point(event.position):
			pad.holds[key]=true
			pad.fingers[event.index]=key
			return true
	return false
