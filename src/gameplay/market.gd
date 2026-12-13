extends RefCounted
const Fleet=preload("fleet.gd")

static func set_active(c,active):
	c.visible=active
	c.freeze=not active
	c.process_mode=Node.PROCESS_MODE_PAUSABLE if active else Node.PROCESS_MODE_DISABLED
	c.collision_layer=1 if active else 0
	c.collision_mask=1 if active else 0
	c.view.contact_shadow.visible=active

static func trade(g,i:int,buy:bool):
	var d=g.state
	if d.mode!="career" or i<=0 or i>=g.cars.size() or not g.near_shop():return false
	var c=g.cars[i]
	var rec=Fleet.record(d,i)
	if buy:
		if rec.status!="listed" or d.cash<Fleet.PRICES[i]:return false
		var point=g.free_bay(c)
		if point==null:return false
		rec.paid=Fleet.PRICES[i]
		d.cash-=rec.paid
		rec.status="owned"
		set_active(c,true)
		c.park(point,0.)
		g.index=i
		Fleet.log_event(rec,"Acquired from "+Fleet.SOURCES[i])
	else:
		if rec.status!="owned" or d.seat==i or not g.at_shop(c.position) or c.linear_velocity.length()>1.:return false
		d.cash+=Fleet.value(i,c)
		rec.status="sold"
		set_active(c,false)
		g.index=0
	g.checkpoints.save(g)
	return true
