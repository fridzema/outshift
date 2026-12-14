extends SceneTree

# One native room participant. Run two processes with ROOM_ROLE=a and ROOM_ROLE=b against the same room.
func _initialize():call_deferred("run")

func post(route:String,body:Dictionary,token:="")->Dictionary:
	var http=HTTPRequest.new()
	root.add_child(http)
	var headers=PackedStringArray(["Content-Type: application/json","X-Outshift: 1"])
	if token:headers.append("Authorization: Bearer "+token)
	http.request(OS.get_environment("NETWORK_URL")+"/api/v1/"+route,headers,HTTPClient.METHOD_POST,JSON.stringify(body))
	var r=await http.request_completed
	http.queue_free()
	var data=JSON.parse_string(r[3].get_string_from_utf8())
	return data if r[1]==200 and data is Dictionary else {}

func fail(why):
	printerr("ROOM FAIL ",OS.get_environment("ROOM_ROLE")," ",why)
	quit(1)

func wait_for(room,cond:Callable,seconds:=10.)->bool:
	var end=Time.get_ticks_msec()+seconds*1000
	while Time.get_ticks_msec()<end:
		if cond.call():return true
		await process_frame
	return false

func run():
	var role=OS.get_environment("ROOM_ROLE")
	var me=OS.get_environment("ROOM_NAME")
	var other=OS.get_environment("ROOM_OTHER")
	var login=await post("login",{"name":me,"password":OS.get_environment("ROOM_PASSWORD"),"native":true})
	if not login:return fail("login")
	var car=""
	for a in login.assets:
		if a.kind=="vehicle":car=a.id
	var ticket=await post("ticket",{"room":"harbor","vehicle":car} if role=="a" else {"room":"harbor"},login.token)
	if not ticket:return fail("ticket")
	var room=preload("res://src/room.gd").new()
	root.add_child(room)
	room.join(OS.get_environment("ROOM_URL"),ticket.ticket)
	if not await wait_for(room,func():return room.find(other)!=null,20.):return fail("never saw "+other)
	var target=1.0 if role=="a" else -1.0
	for i in 10:
		room.move(target*0.1*(i+1),0.)
		await create_timer(0.12).timeout
	if not await wait_for(room,func():var p=room.find(other);return p!=null and absf(absf(p.x)-1.0)<0.01):return fail("no motion from "+other+" last "+str(room.find(other)))
	if role=="a":
		var mine=room.find(me)
		if mine.car==null or mine.car.id!=car or mine.car.parts.size()!=3:return fail("showcase")
		room.emote("wave")
	else:
		var shown=room.find(other).car
		if shown==null or shown.model!="vela" or shown.parts.size()!=3:return fail("inspect showcase")
		if not await wait_for(room,func():return room.emotes.any(func(e):return e.name==other)):return fail("emote")
	# A replayed ticket is refused.
	var replay=preload("res://src/room.gd").new()
	root.add_child(replay)
	replay.join(OS.get_environment("ROOM_URL"),ticket.ticket)
	if not await wait_for(replay,func():return replay.closed_reason!=""):return fail("replay admitted")
	print("ROOM NATIVE PASS ",role," saw ",other," move to ",room.find(other).x," replay: ",replay.closed_reason)
	await create_timer(1.5).timeout
	room.leave()
	await create_timer(0.3).timeout
	quit()
