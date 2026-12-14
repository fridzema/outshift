extends Node3D
## Renders the harbor room inside Greyhaven: the local mechanic walks the workshop floor and its position is
## sent to the room process; every other player is a mechanic with a name and showcase label. Nothing persists.
const ORIGIN=Vector3(0,0,4)
const BOUND=11.5
var room=preload("res://src/room.gd").new()
var game
var ghosts:={}
var labels:={}
var send_at:=0.

func start(g,url:String,ticket:String):
	game=g
	process_mode=Node.PROCESS_MODE_ALWAYS
	add_child(room)
	room.changed.connect(refresh)
	room.join(url,ticket)

func _process(dt):
	if not game or not room.me:return
	var p=game.pilot.position-ORIGIN
	var clamped=Vector3(clampf(p.x,-BOUND,BOUND),p.y,clampf(p.z,-BOUND,BOUND))
	if clamped!=p:game.pilot.position=ORIGIN+clamped
	send_at-=dt
	var mine=room.find(room.me)
	if send_at<=0. and mine and Vector2(mine.x-clamped.x,mine.z-clamped.z).length()>.05:
		send_at=.12
		room.move(snappedf(clamped.x,.01),snappedf(clamped.z,.01))
	for n in ghosts:
		var ghost=ghosts[n]
		var t=ghost.get_meta("target")
		var v=(t-ghost.position)/maxf(dt,.001)
		ghost.position=ghost.position.lerp(t,minf(1.,dt*10.))
		if v.length()>.2:ghost.rotation.y=lerp_angle(ghost.rotation.y,atan2(-v.x,-v.z),minf(dt*10,1))
		ghost.animate(dt,0.)

func refresh():
	var present:={}
	for p in room.players:
		if p.name==room.me:continue
		present[p.name]=true
		if not ghosts.has(p.name):
			var ghost=preload("res://pilot.gd").new()
			ghost.collision_layer=0
			ghost.collision_mask=0
			add_child(ghost)
			ghost.position=ORIGIN+Vector3(p.x,0.2,p.z)
			var label=Label3D.new()
			label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			label.position.y=2.25
			label.font_size=42
			label.outline_size=10
			ghost.add_child(label)
			ghosts[p.name]=ghost
			labels[p.name]=label
		ghosts[p.name].set_meta("target",ORIGIN+Vector3(p.x,0.2,p.z))
		var car=p.get("car")
		labels[p.name].text=p.name+("" if car==null else "\n%s  •  %d%%  •  %d km"%[str(car.model).capitalize(),car.hp,car.km])
	for n in ghosts.keys():
		if not present.has(n):
			ghosts[n].queue_free()
			ghosts.erase(n)
			labels.erase(n)
	for e in room.emotes:
		if ghosts.has(e.name):ghosts[e.name].gesture()
	room.emotes.clear()

func stop():
	room.leave()
	queue_free()
