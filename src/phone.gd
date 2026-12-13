extends RefCounted
const Fleet=preload("gameplay/fleet.gd")
const Roadside=preload("gameplay/roadside.gd")

static func request(g,i):
	var message=Roadside.guarantee(g) if i==-1 else Roadside.recall(g,i)
	g.say(message)
	g.ui.menu("phone")

static func show(ui,g):
	var d=g.state
	ui.choice("Map",ui.menu.bind("map"),96)
	ui.choice("Dispatch",ui.menu.bind("deliveries"),140)
	if d.mode=="career":ui.choice("Market",ui.menu.bind("market"),127)
	ui.section("DRIVER     /     "+d.mode.to_upper())
	var best="No time set" if not d.best else "%.2f s"%d.best
	ui.note("Harbor Run   •   "+best+"     /     Deliveries   •   "+str(g.life.jobs.completed),18,ui.ICE)
	if d.mode=="career":
		var project=Fleet.record(d,1)
		if project.status=="listed":
			ui.note("Yard Kestrel   /   $270 + $145 for a replacement engine\n"+("Ready to buy and restore" if d.cash>=415 else "Earn $%d more to cover both costs."%(415-d.cash)))
		elif project.status=="owned" and g.cars[1].condition[0]<=0:
			ui.note("Select GH-320 at Motor Works → Inspect & fit.\nBuy a factory long block to replace the seized engine.")
	if not g.near_shop():
		ui.line()
		ui.choice("Navigate to Motor Works",g.navigate.bind("home"),315).disabled=g.life.gate>=0 or g.life.jobs.active!=""
	ui.section("MY CARS     /     GREYHAVEN")
	for i in g.cars.size():
		var rec=Fleet.record(d,i)
		if rec.status!="owned":continue
		var c=g.cars[i]
		var home=g.at_shop(c.position)
		var where="Motor Works" if home else "%d m away"%g.actor().position.distance_to(c.position)
		if c==g.car():where="Driving"
		ui.note(Fleet.IDS[i]+"    •    "+g.names[c.kind]+"    /    "+where,20,ui.ICE)
		ui.note("%d km    •    Engine %d%%    •    Gearbox %d%%    •    Tires %d%%"%[rec.km,c.condition[0],c.condition[1],c.condition[3]],16)
		if rec.history.size():ui.note(rec.history.back(),16)
		ui.line()
		if home:
			ui.choice("Inspect",g.inspect_owned.bind(i),155).disabled=not g.near_shop()
			if i==0 and d.mode=="career" and minf(c.condition[0],c.condition[1])<=0:
				ui.choice("Emergency restart   /   12%",request.bind(g,-1),315).disabled=not Roadside.eligible(g,i)
		else:
			ui.choice("Tow to Motor Works",request.bind(g,i),260).disabled=not Roadside.eligible(g,i)
	ui.note("On foot at Motor Works you can recall parked cars.\nThe starter Vela includes an emergency restart.",16)
