extends RefCounted

# A single opaque leaf mesh per tree avoids alpha-sort and cutout overdraw.
# Crown variations come from rotating and scaling the shared branch mesh.
static func generate() -> ArrayMesh:
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var random=RandomNumberGenerator.new()
	random.seed=9343
	for branch in 16:
		var azimuth=branch*2.39996
		var growth=Vector3(cos(azimuth),0.,sin(azimuth))
		var root=Vector3.UP*(1.15+branch*.167)
		var fork=root+growth*(.65-.019*branch)+Vector3.UP*.56
		var tip=fork+growth*(.94-.041*branch)+Vector3.UP*random.randf_range(.41,.81)
		stem(st,root,fork,.093-.0038*branch,.047)
		stem(st,fork,tip,.05,.024)
		for j in 59:
			var p=tip+Vector3(random.randfn(0,.35),random.randfn(0,.32),random.randfn(0,.35))
			var a=random.randf()*TAU
			var u=Vector3(cos(a),random.randf_range(-.62,.25),sin(a))*random.randf_range(.19,.39)
			var v=u.cross(Vector3.UP)*.53
			var c=Color(["344e37","80963f","627136","547240","768c4b"][j%5])
			c=c.darkened(clampf((tip.y-p.y)*.45+.13,0,.49))
			var mid=p+u*.44+.058*Vector3.UP
			triangle(st,p,mid+v,p+u,c)
			triangle(st,p,p+u,mid-v,c.darkened(.07))
	stem(st,Vector3.ZERO,Vector3(0,4.59,0),.174,.037)
	st.generate_normals()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.83
	st.set_material(mat)
	return st.commit()

static func stem(st,start,end,r,r2):
	var direction=(end-start).normalized()
	var along=direction.cross(Vector3.BACK).normalized()
	for i in 6:
		var u=along.rotated(direction,TAU*i/6.)
		var v=along.rotated(direction,TAU*(i+1)/6.)
		var c=Color("645441")
		triangle(st,start+u*r,end+u*r2,end+v*r2,c)
		triangle(st,start+u*r,end+v*r2,start+v*r,c)

static func triangle(st,a,b,c,color):
	st.set_color(color)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
