extends RefCounted

# Orders travel with the player's pack. Goods are only consumed at handoff.
const ORDERS = {
	"breaker": {"client":"Tide Salvage","item":"ECU","pay":125,"point":Vector2(-26,-68)},
	"valet": {"client":"Greyhaven Fuel","item":"Detail","pay":75,"point":Vector2(45,-42)},
	"crew": {"client":"Drift Crew","item":"Service","pay":160,"point":Vector2(113,29)}
}
const STOP_TIME=1.5
const RADIUS=5.
var active=""
var clean=true
var completed=0
var dwell=0.

func snapshot():
	return {"active":active,"clean":clean,"completed":completed}

func valid(record):
	if not record is Dictionary or not record.has_all(["active","clean","completed"]):return false
	if not record.active is String or not (record.active=="" or ORDERS.has(record.active)):return false
	var count=record.completed
	return record.clean is bool and (count is int or count is float) and count>=0 and count<=1e9 and count==int(count)

func restore(record):
	active=record.active
	clean=record.clean
	completed=int(record.completed)
	dwell=0.

func accept(id,bag):
	if active or not ORDERS.has(id) or not bag.has(ORDERS[id].item):return false
	active=id
	clean=true
	dwell=0.
	return true

func cancel():
	active=""
	dwell=0.

func order():
	return ORDERS[active]

func status(bag,pos):
	var o=order()
	if not bag.has(o.item):return "Missing "+o.item+"   /   Restock at G"
	if pos.distance_to(o.point)>RADIUS:return "%s    %d m"%[o.client,roundi(pos.distance_to(o.point))]
	if dwell==0:return "Stop inside the ring"
	return "Unloading   %d%%"%int(100*dwell/STOP_TIME)

func tick(dt,pos,speed,impact,career):
	if not active:return ""
	if impact>5:clean=false
	var o=order()
	if speed>1.0 or pos.distance_to(o.point)>RADIUS or not career.data.bag.has(o.item):
		dwell=0.
		return ""
	dwell+=dt
	if dwell<STOP_TIME:return ""
	var payout=o.pay+(30 if clean else 0)
	if not career.change(o.item,-1):return ""
	career.data.cash+=payout
	career.data.xp.Driving+=40
	completed+=1
	cancel()
	return "%s delivered    +$%d    +40 XP"%[o.item,payout]
