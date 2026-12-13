extends Node

# Auth and authoritative snapshots never enter local saves. One request in flight.
var endpoint="http://127.0.0.1:4177"
var token=""
var snapshot:Dictionary={}
var pending:Dictionary={}
var busy=false
var practice=false
var message=""
var selected=""
var signature=""
var refresh_at=0
var tab="Fleet"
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
	var headers=PackedStringArray(["Content-Type: application/json","X-Outshift: 1"])
	if token:headers.append("Authorization: Bearer "+token)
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
		message="Connection lost. Refresh or retry the pending purchase."
	elif status!=200 and status!=201:
		message=str(data.get("error","Request failed")).left(65)
		if status in [400,409]:pending={}
	elif data.get("version")==1 and data.has_all(["id","name","balance","assets","listings","notifications","xp","materials","ledger"]) and data.get("token",token):
		token=data.get("token",token)
		data.erase("token")
		snapshot=data
		message=""
		pending={}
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

func purchase(listing):
	if busy or pending:return
	var h=Crypto.new().generate_random_bytes(16).hex_encode()
	pending={"op":"buy","listing":listing,"key":"%s-%s-4%s-a%s-%s"%[h.left(8),h.substr(8,4),h.substr(13,3),h.substr(17,3),h.right(12)]}
	request("action",pending)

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

func stop():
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
		ui.choice("Retry purchase",request.bind("action",pending),205)
	ui.choice("Refresh",request.bind("state"))
	ui.note("%s     /     $%.2f     •     %d XP"%[snapshot.name,snapshot.balance/100.,snapshot.xp],26,ui.ICE)
	ui.line()
	for key in ["Fleet","Market","Wallet","Inbox"]:ui.choice(key,switch.bind(key),128)
	ui.section(tab.to_upper())
	match tab:
		"Fleet":
			ui.note("Practice only   /   No online rewards, wear or local saves.")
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
			ui.section("STORAGE    /    %d ALLOY"%snapshot.materials)
			for a in snapshot.assets:
				if a.kind=="component" and not a.vehicle:ui.note("%s   •   %d%%"%[a.model,a.hp])
		"Market":
			if not snapshot.listings:ui.note("No offers. Refresh for new listings.")
			for offer in snapshot.listings:
				ui.note("%s    /    %s    •    %d%%"%[offer.model,offer.seller,offer.get("hp",100) if offer.kind!="material" else 100])
				if offer.seller!=snapshot.name and not pending:
					ui.line()
					ui.choice("Buy   /   $%.2f"%(offer.price/100.),purchase.bind(offer.id),220)
		"Wallet":
			for entry in snapshot.ledger:ui.note("$%.2f     /     %s"%[entry.amount/100.,entry.memo])
		"Inbox":
			if not snapshot.notifications:ui.note("No messages.")
			for text in snapshot.notifications:ui.note(text)
