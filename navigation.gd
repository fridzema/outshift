extends RefCounted

# North is negative Z. Split streets at driveways so routes enter the right side of a lot.
const Orders=preload("dispatch.gd").ORDERS
const STOPS={
	"home":{"client":"Motor Works","point":Vector2(0,-6)},
	"valet":Orders.valet, "breaker":Orders.breaker, "crew":Orders.crew,
	"pier":{"client":"West Quay","point":Vector2(-180,-106)},
	"east":{"client":"East Foundry","point":Vector2(180,-196)},
	"hotel":{"client":"Harbor Hotel","point":Vector2(-90,164)}
}
const APPROACH={
	"home":Vector2(0,-16), "valet":Vector2(45,-16),
	"breaker":Vector2(0,-68), "crew":Vector2(90,29)
}
var roads=[]
var graph=AStar2D.new()
var ids={}
var selected=""
var current=""
var route=PackedVector2Array()
var remaining=0.
var previous=Vector2.INF

func _init():
	for x in range(-180,181,90):
		for z in range(-196,165,90):
			var p=Vector2(x,z)
			if x<180:street(p,p+Vector2(90,0))
			# The garage and warehouse close the north/south street here.
			if z<164 and p!=Vector2(0,-16):street(p,p+Vector2(0,90))
	for key in APPROACH:link(APPROACH[key],STOPS[key].point)

func street(a,b):
	for p in APPROACH.values():
		if p!=a and p!=b and Geometry2D.get_closest_point_to_segment(p,a,b)==p:
			link(a,p)
			link(p,b)
			return
	link(a,b)

func link(a,b):
	for p in [a,b]:
		if not ids.has(p):
			ids[p]=ids.size()
			graph.add_point(ids[p],p)
	graph.connect_points(ids[a],ids[b])
	roads.append([a,b])

func path(pos,key):
	if not key:return PackedVector2Array()
	var dest=STOPS[key].point
	if pos.distance_to(dest)<9:return PackedVector2Array([dest])
	var closest=INF
	var edge
	var snapped_point
	for pair in roads:
		var candidate=Geometry2D.get_closest_point_to_segment(pos,pair[0],pair[1])
		var dist=pos.distance_squared_to(candidate)
		if dist<closest:
			closest=dist
			edge=pair
			snapped_point=candidate
	var best=INF
	var points=PackedVector2Array()
	for endpoint in edge:
		var option=graph.get_point_path(ids[endpoint],ids[dest])
		var length=distance(snapped_point,option)
		if length<best:
			best=length
			points=option
	if closest>100.:points.insert(0,snapped_point)
	# Collapse intermediate collinear junctions. Advance the cue before the turn
	# so there's enough space for the actual wheelbase and steering rack.
	var turns=PackedVector2Array()
	for i in points.size():
		if i<points.size()-1:
			if pos.distance_to(points[i])<8:continue
			var start=points[i-1] if i>0 else pos
			var incoming=points[i]-start
			if incoming.length()<.05 or (i==0 and closest<=100. and snapped_point.distance_to(points[i])<.05) or absf(incoming.angle_to(points[i+1]-points[i]))<.1:continue
		turns.append(points[i])
	return turns

func distance(pos,points):
	var length=0.
	for p in points:
		length+=pos.distance_to(p)
		pos=p
	return length

func refresh(pos,jobs,gate):
	var key=jobs.active if jobs.active else selected
	if gate>=0:key=""
	if key!=current or previous.distance_squared_to(pos)>.5:
		current=key
		previous=pos
		route=path(pos,key)
	remaining=distance(pos,route)
	if current and not jobs.active and remaining<5:
		var name=STOPS[current].client
		clear()
		return name
	return ""

func clear():
	selected=""
	current=""
	route.clear()
	remaining=0.

func cue(pos):
	if route.is_empty():return ""
	if route.size()==1:return "ARRIVE   %d m"%roundi(remaining)
	var next=route[0]-pos
	var turn=next.angle_to(route[1]-route[0])
	var text="RIGHT" if turn>0 else "LEFT"
	if absf(turn)<.4:text="AHEAD"
	if absf(turn)>2.6:text="TURN BACK"
	return "%s   %d m"%[text,roundi(next.length())]
