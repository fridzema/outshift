extends Node

# Auth and authoritative snapshots never enter local saves. One request in flight.
var endpoint="http://127.0.0.1:4177"
var token=""
var snapshot:Dictionary={}
var pending:Dictionary={}
var route_sent=""
var busy=false
var practice=false
var message=""
var selected=""
var signature=""
var refresh_at=0
var tab="Fleet"
var room_url="ws://127.0.0.1:4178/room"
var room_view=null
var http=HTTPRequest.new()

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	http.timeout=8.
	http.max_redirects=0
	http.body_size_limit=4194304
	add_child(http)
	http.request_completed.connect(receive)

func _process(_dt):
	if practice and not busy and Time.get_ticks_msec()>=refresh_at:request("state")

func redraw():
	if not practice:get_parent().ui.menu("online")

func leave():
	if busy:http.cancel_request()
	busy=false
	if token:request("logout",{})
	token=""
	snapshot={}
	pending={}
	message=""
	get_parent().ui.menu("title")

func login(url,user,passphrase):
	if busy:return
	url=url.strip_edges().trim_suffix("/")
	if url!="http://127.0.0.1:4177" and not url.begins_with("https://"):
		message="Use HTTPS or the default local development server."
		redraw()
		return
	endpoint=url
	request("login",{"name":user,"password":passphrase,"native":true})

func request(route:String,body=null):
	if busy:return
	var headers=PackedStringArray(["X-Window: 1","Content-Type: application/json","X-Outshift: 1"])
	if token:headers.append("Authorization: Bearer "+token)
	if practice and route=="state":
		if not selected:return
		route+="?vehicle="+selected
	route_sent=route
	var err=http.request(endpoint+"/api/v1/"+route,headers,HTTPClient.METHOD_GET if body==null else HTTPClient.METHOD_POST,"" if body==null else JSON.stringify(body))
	busy=err==OK
	message="Connecting…" if busy else "Cannot connect. Check the server address."
	if not busy and practice:stop()
	else:redraw()

func receive(result,status,_headers,bytes):
	busy=false
	if get_parent().ui.page!="online" and not practice:return
	var decoder=JSON.new()
	var data=decoder.data if decoder.parse(bytes.get_string_from_utf8())==OK else null
	if status==401:
		token=""
		snapshot={}
		pending={}
	if result!=HTTPRequest.RESULT_SUCCESS or not data is Dictionary:
		message="Connection lost. Retry sends the same action safely."
	elif status!=200 and status!=201:
		message=str(data.get("error","Request failed")).left(65)
		if route_sent=="action" and status in [400,409,429]:clear_purchase()
	elif route_sent.begins_with("state?more=") and data.get("more") in ["assets","listings"]:
		var kind=data.more
		if data.id!=snapshot.id or data.revision!=snapshot.revision or snapshot.next.get(kind)!=data.after:
			message="Garage changed. Refresh to continue."
		else:
			snapshot[kind].append_array(data[kind])
			snapshot.next[kind]=data.next.get(kind)
			message=""
		redraw()
		return
	elif practice and route_sent.begins_with("state?vehicle=") and data.get("vehicle")==selected and data.get("assets") is Array:
		var old=snapshot.assets
		snapshot.assets=data.assets
		var same=signature==fingerprint(selected)
		snapshot.assets=old.filter(func(a):return a.id!=selected and a.vehicle!=selected)+data.assets
		refresh_at=Time.get_ticks_msec()+20000
		message=""
		if not same:
			message="Ownership or setup changed. Refresh your fleet."
			stop()
		return
	elif route_sent=="ticket" and data.get("ticket") is String:
		open_room(data.ticket)
		return
	elif route_sent.begins_with("receipt?") and pending and data.get("key")==pending.key:
		if data.get("status")=="committed":
			clear_purchase()
			request("state")
			return
		message="No receipt yet. Retry uses the same action ID."
	elif data.get("version")==1 and data.has_all(["id","name","balance","assets","listings","notifications","xp","materials","ledger"]) and data.get("token",token):
		token=data.get("token",token)
		data.erase("token")
		snapshot=data
		message=""
		if route_sent=="action":clear_purchase()
		if route_sent=="login":recover_purchase()
		if pending:
			request("receipt?key="+pending.key)
			return
		refresh_at=Time.get_ticks_msec()+20000
		if practice and signature!=fingerprint(selected):
			message="Ownership or setup changed. Choose a new drive."
			stop()
			return
		redraw()
		return
	else:message="Unsupported response. Check Network v1."
	if practice:stop()
	else:redraw()

# Every online command is durable. Only the operation and its ids or amounts cross a restart, never credentials.
# The record is account-scoped and written atomically before sending; retries reuse the exact body and key.
const OPS={"buy":["listing"],"buyResource":["model"],"fabricate":["model"],"dismantle":["asset"],"manufacture":[],"collect":["job"],"remove":["asset"],"supply":["model"]}

func command_path()->String:
	return "user://network-cmd-"+(endpoint+"/"+snapshot.id).sha256_text()+".json"

func clear_purchase():
	if pending:DirAccess.remove_absolute(ProjectSettings.globalize_path(command_path()))
	pending={}

func valid_uuid(value:String)->bool:
	var parts=value.split("-")
	if parts.size()!=5:return false
	for i in 5:
		if parts[i].length()!=[8,4,4,4,12][i] or not parts[i].is_valid_hex_number():return false
	return true

func valid_command(body)->bool:
	if not body is Dictionary or not OPS.has(body.get("op")) or not valid_uuid(str(body.get("key",""))):return false
	var allowed=OPS[body.op]+["op","key"]
	for k in body:
		if not k in allowed or not body[k] is String or str(body[k]).length()>40:return false
	return body.size()==allowed.size()

func recover_purchase():
	var path=command_path()
	# Mission V clients stored an unresolved purchase as "key listing"; convert it without losing it.
	var legacy="user://network-buy-"+(endpoint+"/"+snapshot.id).sha256_text()+".txt"
	if not FileAccess.file_exists(path) and FileAccess.file_exists(legacy):
		var ids=FileAccess.get_file_as_string(legacy).split(" ")
		if ids.size()==2 and valid_uuid(ids[0]) and valid_uuid(ids[1]):
			var f=FileAccess.open(path,FileAccess.WRITE)
			if f:
				f.store_string(JSON.stringify({"op":"buy","key":ids[0],"listing":ids[1]}))
				f.close()
				DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy))
	if not FileAccess.file_exists(path):return
	var body=JSON.parse_string(FileAccess.get_file_as_string(path))
	if valid_command(body):pending=body
	else:message="Damaged action record. Check your ledger."

func command(body:Dictionary):
	if busy or pending:return
	var h=Crypto.new().generate_random_bytes(16).hex_encode()
	body.key="%s-%s-4%s-a%s-%s"%[h.left(8),h.substr(8,4),h.substr(13,3),h.substr(17,3),h.right(12)]
	if not valid_command(body):
		message="Unsupported action."
		redraw()
		return
	var text=JSON.stringify(body)
	var path=command_path()
	var file=FileAccess.open(path+".new",FileAccess.WRITE)
	if file:
		file.store_string(text)
		file.flush()
		file.close()
	if not file or FileAccess.get_file_as_string(path+".new")!=text or DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".new"),ProjectSettings.globalize_path(path))!=OK:
		message="Could not record action. Nothing was sent."
		redraw()
		return
	pending=body
	request("action",pending)

func purchase(listing):
	command({"op":"buy","listing":listing})

func fingerprint(id):
	var parts=[]
	var found=false
	for a in snapshot.assets:
		if a.id==id and a.kind=="vehicle" and not a.listed:found=true
		if a.id==id or a.vehicle==id:parts.append(JSON.stringify(a))
	parts.sort()
	return str(parts) if found else ""

func inspect_model(model):
	var g=get_parent()
	var k=g.Fleet.MODELS.find(model)
	if k>=0 and k<g.cars.size() and g.cars[k].visible:g.index=k

func drive(id):
	if busy or practice or pending:return
	signature=fingerprint(id)
	if not signature:return
	selected=id
	var g=get_parent()
	if g.checkpoints.active:return
	var vehicle=snapshot.assets.filter(func(a):return a.id==id)[0]
	var k=g.Fleet.MODELS.find(vehicle.model)
	if k<0:return
	practice=true
	g.reset_game()
	g.state.mode="practice"
	g.seat(k)
	var c=g.car()
	for other in g.cars:
		if other!=c:g.Market.set_active(other,false)
	c.park(Vector3(0,.8,0),0.)
	c.condition.fill(float(vehicle.hp))
	c.condition[0]=0.
	c.condition[1]=0.
	c.condition[3]=0.
	for a in snapshot.assets:
		if a.vehicle!=id:continue
		if a.model in g.TireShop.TYPES:
			c.compound=a.model
			c.condition[3]=a.hp
		elif a.model in g.Fleet.PARTS:
			var part=g.Fleet.PARTS[a.model]
			if part.slot=="engine":c.engine_gain=part.scale
			else:c.gearing=part.scale
			c.condition[g.Fleet.SLOTS[part.slot]]=a.hp
	c.refresh()
	g.camera(1.,true)
	g.say("Practice   /   No rewards or wear saved")
	request("state")

# Harbor room: the API issues a single-use ticket, then the room process owns presence. Local only, nothing saves.
func enter_room(showcase:=""):
	if busy or practice or pending or not token:return
	var body={"room":"harbor"}
	if showcase:body.vehicle=showcase
	request("ticket",body)

func open_room(ticket:String):
	var g=get_parent()
	practice=true
	selected=""
	g.reset_game()
	g.state.mode="practice"
	g.seat(-1)
	g.pilot.position=Vector3(0,.2,4)
	g.pilot.reset_physics_interpolation()
	room_view=preload("res://src/room_view.gd").new()
	g.add_child(room_view)
	room_view.start(g,room_url,ticket)
	g.camera(1.,true)
	g.say("Harbor room   /   Presence only, nothing is saved")

func stop():
	if room_view:
		room_view.stop()
		room_view=null
	get_parent().reset_game()
	practice=false
	redraw()
	if not busy and token and not message:request("state")

func switch(section):
	tab=section
	redraw()

func field(ui,hint,value="",secret=false):
	var input=LineEdit.new()
	input.custom_minimum_size=Vector2(490,54)
	input.placeholder_text=hint
	input.secret=secret
	input.text=value
	ui.panel.add_child(input)
	return input

func draw_phone(ui):
	ui.section("OUTSHIFT    /    NETWORK      +      GREYHAVEN")
	if message:ui.note(message,17,Color("f6bc75"))
	if not busy and not token:
		ui.note("Sign in with your OUTSHIFT Network account.",22)
		var user=field(ui,"Driver name")
		var secret=field(ui,"Password","",true)
		var url=field(ui,"Server",endpoint)
		ui.line()
		ui.choice("Connect",func():login(url.text,user.text,secret.text),260)
		ui.choice("Back",leave)
		user.grab_focus.call_deferred()
		return
	ui.line()
	ui.choice("Disconnect" if token else "Back",leave,150)
	if busy:return
	if pending:
		ui.choice("Retry "+str(pending.op),request.bind("action",pending),205)
	ui.choice("Refresh",request.bind("state"))
	ui.note("%s     /     $%.2f     •     %d XP"%[snapshot.name,snapshot.balance/100.,snapshot.xp],26,ui.ICE)
	ui.line()
	for key in ["Fleet","Market","Works","Wallet","Inbox"]:ui.choice(key,switch.bind(key),101)
	ui.section(tab.to_upper())
	var kind="assets" if tab=="Fleet" else "listings"
	var cursor=snapshot.get("next",{}).get(kind)
	if cursor and tab in ["Fleet","Market"] and not pending:
		ui.line()
		ui.choice("Load more",request.bind("state?more="+kind+"&after="+cursor),200)
	match tab:
		"Fleet":
			ui.note("Practice only   /   No online rewards, wear or local saves.")
			if not pending:
				ui.line()
				ui.choice("Harbor room   →",enter_room.bind(""),200)
			for a in snapshot.assets:
				if a.kind!="vehicle":continue
				ui.note("%s   •   %s   /   %d km   /   %d%%"%[a.model.capitalize(),a.id.left(8),a.km,a.hp],20)
				var parts=[]
				for part in snapshot.assets:
					if part.vehicle==a.id:parts.append(part.model)
				ui.note("    +    ".join(parts))
				if parts.size()<3:ui.note("Incomplete build • fit missing parts in Network",16,Color("f6bc75"))
				if a.listed:ui.note("Reserved for sale")
				elif not pending and parts.size()==3:
					ui.line()
					ui.choice("Drive practice   →",drive.bind(a.id),240)
					ui.choice("Preview model",inspect_model.bind(a.model),180)
					ui.choice("Show in Harbor room",enter_room.bind(a.id),230)
			ui.section("STORAGE    /    %d ALLOY"%snapshot.materials)
			for a in snapshot.assets:
				if a.kind=="component" and not a.vehicle:
					ui.note("%s   •   %d%%"%[a.model,a.hp])
					if not a.listed and not pending:
						ui.line()
						ui.choice("Dismantle",command.bind({"op":"dismantle","asset":a.id}),150)
		"Market":
			if not snapshot.listings:ui.note("No offers. Refresh for new listings.")
			for offer in snapshot.listings:
				ui.note("%s    /    %s    •    %d%%"%[offer.model,offer.seller,offer.get("hp",100) if offer.kind!="material" else 100])
				if offer.seller!=snapshot.name and not pending:
					ui.line()
					ui.choice("Buy   /   $%.2f"%(offer.price/100.),purchase.bind(offer.id),220)
		"Works":
			var res=snapshot.get("resources",{})
			ui.note("Bench   /   %d alloy  •  %d steel  •  %d rubber  •  %d electronics"%[snapshot.materials,res.get("steel",{}).get("qty",0),res.get("rubber",{}).get("qty",0),res.get("electronics",{}).get("qty",0)],20,ui.ICE)
			if not pending:
				ui.line()
				for r in ["steel","rubber","electronics"]:
					for d in snapshot.get("dealer",[]):
						if d.model==r and d.stock>0:ui.choice("%s $%.2f"%[r.capitalize(),d.price/100.],command.bind({"op":"buyResource","model":r}),150)
				var skills=snapshot.get("skills",{})
				for model in snapshot.get("recipes",{}):
					var r=snapshot.recipes[model]
					if r.skill==null or skills.get(r.skill[0],0)>=r.skill[1]:
						ui.line()
						ui.choice("Fabricate "+{"tour6":"Touring 6","slide":"Slide tires","rs":"RS engine"}.get(model,model),command.bind({"op":"fabricate","model":model}),240)
			var jobs=snapshot.get("jobs",[])
			var idle=true
			for job in jobs:
				ui.note("Rally 6   •   "+str(job.status).capitalize())
				if job.status!="collected":idle=false
				if job.status=="ready" and not pending:
					ui.line()
					ui.choice("Collect gearbox",command.bind({"op":"collect","job":job.id}),200)
			if idle and not pending and snapshot.materials>=3:
				ui.line()
				ui.choice("Start Rally 6 press   /   3 alloy + $5",command.bind({"op":"manufacture"}),300)
			ui.section("SUPPLY BOARD")
			var orders=snapshot.get("orders",[])
			if not orders:ui.note("No supply orders.")
			for order in orders:
				var role="Buyer" if order.owner==snapshot.id else "Supplier" if order.contractor==snapshot.id else "Public"
				ui.note("%s   /   %d %s   •   $%.0f   •   %s"%[role,order.get("quantity",2),order.get("item","alloy"),order.get("price",3500)/100.,str(order.status).capitalize()])
			ui.section("CREWS")
			for crew in snapshot.get("crews",[]):
				ui.note("%s   •   %d members   /   %d pts"%[crew.name,crew.members.size(),crew.score])
		"Wallet":
			for entry in snapshot.ledger:ui.note("$%.2f     /     %s"%[entry.amount/100.,entry.memo])
		"Inbox":
			if not snapshot.notifications:ui.note("No messages.")
			for text in snapshot.notifications:ui.note(text)
