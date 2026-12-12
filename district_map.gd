extends Control
# North-up street plan. Coordinates come from the physics world and road graph.
const MINT=Color("69f6db")
const GOLD=Color("ffb55d")
const PAPER=Color("e0edf5")
const WATER=Color("062230")
const ROAD=Color("456074")
var game
var preview=""
var span
var scale_m
var center

func project(point):
	return center+(point+Vector2(0,16))*scale_m

func caption(text,at,pt,color):
	draw_string(ThemeDB.fallback_font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,color)

func show_route(key):
	preview=key
	queue_redraw()

func _draw():
	if not game:return
	span=minf(size.x,size.y)
	center=size*.5
	scale_m=span/468.
	var nav=game.nav
	var a=game.life
	draw_rect(Rect2(Vector2.ZERO,size),WATER)
	var origin=project(Vector2(-199,-215))
	draw_rect(Rect2(origin,Vector2.ONE*398*scale_m),Color("112f3f"))
	for i in range(-200,201,20):
		draw_line(center+Vector2(-199,i)*scale_m,center+Vector2(199,i)*scale_m,Color("193949"))
		draw_line(center+Vector2(i,-199)*scale_m,center+Vector2(i,199)*scale_m,Color("193949"))
	for b in game.world.blocks:
		var box=b[1]
		var at=project(Vector2(box.position.x,box.position.z))
		var footprint=Rect2(at,Vector2(box.size.x,box.size.z)*scale_m)
		draw_rect(footprint,Color("27495a"))
		draw_rect(footprint,Color("305467"),false,1.)
	for z in [-160,-65,30,125]:
		draw_rect(Rect2(project(Vector2(-215,z-7)),Vector2(26,14)*scale_m),ROAD)
	for radius in [10,23,29]:
		draw_arc(project(Vector2(135,29)),radius*scale_m,0,TAU,64,ROAD,1.8,true)
	for edge in nav.roads:
		var width=10. if edge[0].distance_to(edge[1])>=30 else 6.
		draw_line(project(edge[0]),project(edge[1]),ROAD,width*scale_m)
	for p in nav.ids:
		draw_circle(project(p),4.8*scale_m,ROAD)
	var color=GOLD if a.jobs.active else MINT
	var points=nav.path(game.flat(),preview)
	if a.gate>=0:points=PackedVector2Array(a.ROUTE.slice(a.gate))
	if points.size():
		var line=PackedVector2Array([project(game.flat())])
		for p in points:line.append(project(p))
		draw_polyline(line,Color("091e29"),9,true)
		draw_polyline(line,color,5,true)
		for p in points:draw_circle(project(p),4,PAPER)
	var n=0
	for key in nav.STOPS:
		n+=1
		var point=project(nav.STOPS[key].point)
		# Offset the number where the player would hide it at a destination.
		if point.distance_to(project(game.flat()))<32:
			var shifted=point+Vector2(-38 if point.x>center.x else 38,0)
			draw_line(point,shifted,PAPER,2,true)
			point=shifted
		var active=key==preview
		if active:draw_arc(point,21,0,TAU,32,color,2,true)
		draw_circle(point,15,Color("0a1a28"))
		draw_circle(point,13,color if active else PAPER)
		caption(str(n),point+Vector2(-5,6),16,Color("081624"))
	var player=project(game.flat())
	var direction=-game.actor().global_basis.z
	var tip=Vector2(direction.x,direction.z).normalized()
	var side=tip.orthogonal()*7
	draw_circle(player,14,Color("081624"))
	draw_colored_polygon(PackedVector2Array([player+tip*12,player-tip*8+side,player-tip*5,player-tip*8-side]),MINT)
	caption("G R E Y H A V E N    /    0 7",Vector2(18,25),14,MINT)
	caption("N   ↑",Vector2(size.x-54,25),15,PAPER)
	var base=Vector2(18,size.y-19)
	draw_line(base,base+Vector2.RIGHT*50*scale_m,PAPER,3)
	caption("50 m",base+Vector2(50*scale_m+9,4),13,PAPER)
	caption("▲   YOU",Vector2(size.x-84,size.y-15),14,MINT)
