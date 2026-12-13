extends RefCounted

const Fleet=preload("fleet.gd")

static func eligible(g,i:int) -> bool:
	if not g.checkpoints.active or i<0 or i>=g.cars.size():return false
	if g.car() or not g.near_shop() or g.life.gate>=0:return false
	return Fleet.record(g.state,i).status=="owned"

static func recall(g,i:int) -> String:
	if not eligible(g,i):return "Request a tow on foot at Motor Works"
	var c=g.cars[i]
	if g.at_shop(c.position):return "Already at Motor Works"
	var bay=g.free_bay(c)
	if bay==null:return "All bays occupied"
	c.park(bay,0.)
	g.index=i
	Fleet.log_event(Fleet.record(g.state,i),"Recovered to Motor Works")
	g.checkpoints.save(g)
	return "Returned to the forecourt"

# A failed starter must not lock a broke player out of every paid activity.
# The guarantee only applies to the unsellable Vela, yields no parts or XP,
# and gives enough compression to drive home and earn a real repair.
static func guarantee(g) -> String:
	if not eligible(g,0) or g.state.mode!="career":return "Visit Motor Works on foot"
	var c=g.cars[0]
	if not g.at_shop(c.position):return "Recover the Vela first"
	if c.condition[0]>0 and c.condition[1]>0:return "Powertrain already runs"
	for slot in [0,1]:
		if c.condition[slot]<=0:c.condition[slot]=12.
	c.refresh()
	Fleet.log_event(Fleet.record(g.state,0),"Emergency restart at 12%")
	g.checkpoints.save(g)
	return "Starter running   /   Book a proper repair"
