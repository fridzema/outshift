extends RefCounted

var orbit=0.
var lead=Vector3.ZERO
func update(g,dt:float,snap:bool):
	var p=g.actor().position if snap else g.actor().get_global_transform_interpolated().origin
	var vel=g.car().linear_velocity if g.car() else g.pilot.velocity
	var ahead=vel.limit_length(36)*(.37+.14*smoothstep(14.,32.,vel.length()))
	lead=ahead if snap else lead.lerp(ahead,1.-exp(-dt*9.))
	var focus=p+lead
	var distance=(19+vel.length()*.44 if g.car() else 14)*g.zoom
	var pitch=.99
	var turn=g.yaw
	if g.ui.page in ["shop","title","online","tires","wash","build","market","slots","replace_career","replace_sandbox"]:
		p=g.selected().position
		pitch=.42 if g.ui.page!="title" else .62
		distance=9.6 if g.ui.page!="title" else 13.
		turn=-2.56+orbit if g.ui.page!="title" else -2.56
		# Keep the selected car centered in the unobstructed viewport.
		var panel=g.ui.panel.get_parent()
		var right_edge=panel.position.x+panel.size.x
		var offset=right_edge/g.ui.size.y*tan(deg_to_rad(g.cam.fov*.5))
		focus=p-Vector3.RIGHT.rotated(Vector3.UP,turn)*distance*offset
	var rot=Vector3(-pitch,turn,0)
	var t=1. if snap else 1.-exp(-dt*(12. if g.ui.page else 7.))
	g.cam.rotation=Vector3(lerpf(g.cam.rotation.x,rot.x,t),lerp_angle(g.cam.rotation.y,turn,t),0)
	g.cam.position=g.cam.position.lerp(focus+g.cam.basis.z*distance,t)
	if g.ui.page:g.world.cutaway(g.cam.position,p)
	g.cam.h_offset=randf_range(-g.shake,g.shake)
	g.shake=move_toward(g.shake,0,dt)
	g.rain.position=p+Vector3.UP*15
	g.ring.visible=g.life.gate>=0 or g.life.jobs.active!="" or g.nav.selected!=""
	g.ring.mesh.material.emission=Color("ff9933" if g.life.jobs.active else "54ffe3")
	g.ring.position=Vector3(g.goal().x,.28,g.goal().y)
