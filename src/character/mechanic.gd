extends Skeleton3D

# Single vertex-painted skinned surface. Every section describes an anatomical
# cross section in metres [height, half width, depth, forward offset, x].
const JACKET="dc5026"
const SEAM="8b301d"
const DENIM="273747"
const BLACK="151d24"
const SKIN="bf8059"
const TAPE="f3cc77"
var tool=SurfaceTool.new()
var rest_positions:Array[Vector3]=[]
var hips:int
var spine:int
var head:int
var thighs:Array[int]=[]
var legs:Array[int]=[]
var boots:Array[int]=[]
var arms:Array[int]=[]
var elbows:Array[int]=[]

func bone(label:String,p:Vector3,parent:int=-1)->int:
	var index=add_bone(label)
	rest_positions.append(p)
	var offset=p
	if parent>=0:
		set_bone_parent(index,parent)
		offset-=rest_positions[parent]
	set_bone_rest(index,Transform3D(Basis.IDENTITY,offset))
	set_bone_pose_position(index,offset)
	return index

# Optional lateral offsets allow asymmetric sections such as boots and sleeves.
# Last weight at a joint is linearly blended onto the next bone e.g. knee/elbow.
func loft(j:int,col:String,rows:Array,n:int=12,child:int=-1):
	var base=vertices
	var color=Color(col)
	for k in rows.size():
		var r=rows[k]
		var x:float=r[4] if r.size()>=5 else 0.
		var w:float=r[5] if r.size()>=6 else 0.
		var weights=PackedFloat32Array([1.-w,w,0.,0.])
		var joints=PackedInt32Array([j,maxi(child,0),0,0])
		for i in n:
			var a=TAU*i/n
			var edge=Vector3(cos(a),0,sin(a))
			var normal=Vector3(edge.x/r[1],0,edge.z/r[2])
			if k==0:normal=normal.normalized()+Vector3.DOWN
			elif k==rows.size()-1:normal=normal.normalized()+Vector3.UP
			tool.set_normal(normal.normalized())
			tool.set_color(color)
			tool.set_bones(joints)
			tool.set_weights(weights)
			tool.add_vertex(Vector3(x+edge.x*r[1],r[0],edge.z*r[2]-r[3]))
			vertices+=1
			if k>0:
				var p=base+(k-1)*n+i
				var q=base+(k-1)*n+(i+1)%n
				tri(p,q,p+n)
				tri(q,q+n,p+n)
	var end=base+(rows.size()-1)*n
	for i in range(1,n-1):
		tri(base,base+i+1,base+i)
		tri(end,end+i,end+i+1)

var vertices=0

func tri(a:int,b:int,c:int):
	tool.add_index(a)
	tool.add_index(b)
	tool.add_index(c)

func band(j:int,col:String,x:float,y:float,z:float,rx:float,h:float,rz:float,n=10):
	loft(j,col,[[y-h*.5,rx,rz,z,x],[y+h*.5,rx,rz,z,x]],n)

func _ready():
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	hips=bone("Pelvis",Vector3(0,.945,0))
	spine=bone("Chest",Vector3(0,1.08,0),hips)
	head=bone("Neck",Vector3(0,1.53,0),spine)
	for side in [-1,1]:
		var suffix="L" if side<0 else "R"
		var hip=bone("Thigh"+suffix,Vector3(side*.1,.945,0),hips)
		var knee=bone("Shin"+suffix,Vector3(side*.105,.515,-.018),hip)
		var foot=bone("Foot"+suffix,Vector3(side*.11,.108,0),knee)
		var shoulder=bone("Arm"+suffix,Vector3(side*.232,1.408,0),spine)
		var elbow=bone("Forearm"+suffix,Vector3(side*.295,1.11,0),shoulder)
		thighs.append(hip)
		legs.append(knee)
		boots.append(foot)
		arms.append(shoulder)
		elbows.append(elbow)
		limbs(side,hip,knee,foot,shoulder,elbow)
	outfit()
	portrait()
	var paint=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.roughness=.74
	tool.set_material(paint)
	var skin_mesh=MeshInstance3D.new()
	skin_mesh.mesh=tool.commit()
	add_child(skin_mesh)
	skin_mesh.skeleton=NodePath("..")
	skin_mesh.skin=create_skin_from_rest_transforms()
	tool=null

func limbs(s:int,hip:int,knee:int,foot:int,shoulder:int,elbow:int):
	var x=.106*s
	loft(hip,DENIM,[
		[.155,.067,.074,-.005,x,1.],[.205,.078,.075,-.01,x,1.],
		[.238,.066,.07,-.012,x,1.],[.36,.081,.09,-.013,x,1.],
		[.453,.075,.075,.005,x,.92],[.49,.082,.084,.013,x,.71],
		[.521,.084,.094,.018,x,.46],[.576,.087,.09,.012,x,.08],
		[.647,.097,.101,.01,x],[.793,.106,.125,-.002,x],
		[.926,.11,.128,-.012,x],[.986,.09,.108,-.015,x]],12,knee)
	band(knee,BLACK,x,.178,.002,.07,.045,.081)
	# Reinforced pocket with contrast stitching and a folded flap.
	band(hip,"354b58",1.82*x,.726,.006,.026,.153,.078)
	band(hip,"445664",1.88*x,.79,.006,.028,.044,.083)
	band(hip,"c38751",1.94*x,.79,.045,.021,.017,.013)
	loft(foot,"171c22",[[.011,.078,.155,.06,x],[.047,.082,.158,.06,x],[.06,.075,.154,.06,x]])
	loft(foot,"65402e",[[.055,.078,.155,.06,x],[.095,.073,.15,.06,x],[.117,.068,.107,.026,x],[.165,.069,.083,0,x]])
	band(foot,BLACK,x,.098,.173,.062,.032,.043)
	for i in 3:band(foot,"b38b57",x,.108+i*.013,.128-i*.019,.052,.009,.009,6)
	loft(shoulder,JACKET,[
		[.875,.047,.05,.01,.301*s,1.],[.917,.062,.067,.01,.301*s,1.],
		[1.025,.072,.077,0,.298*s,1.],[1.08,.071,.07,-.003,.295*s,.87],
		[1.107,.077,.081,-.009,.295*s,.51],[1.16,.077,.078,0,.287*s,.09],
		[1.3,.085,.097,.004,.262*s],[1.39,.085,.098,0,.237*s],
		[1.437,.072,.083,0,.226*s],[1.469,.041,.063,0,.201*s]],12,elbow)
	band(shoulder,SEAM,.271*s,1.255,.002,.085,.059,.096)
	band(shoulder,TAPE,.271*s,1.257,.002,.087,.025,.097)
	band(elbow,BLACK,.301*s,.88,.01,.054,.072,.059)
	loft(elbow,SKIN,[[.715,.028,.04,.027,.29*s],[.77,.038,.06,.02,.299*s],[.842,.037,.051,.01,.301*s],[.865,.031,.042,.01,.301*s]],9)
	band(elbow,SKIN,.273*s,.793,.065,.016,.065,.019,7)

func outfit():
	loft(hips,DENIM,[[.847,.149,.124,-.01],[.912,.211,.148,-.016],[1.03,.187,.134,-.008]],16)
	band(hips,BLACK,0,.995,0,.21,.076,.148,16)
	loft(hips,JACKET,[[.999,.201,.138,0,0,0.],[1.04,.222,.158,0,0,.22],[1.087,.209,.156,.002,0,.59],[1.12,.213,.151,.005,0,.91],[1.19,.213,.155,.005,0,1.],[1.331,.245,.173,.007,0,1.],[1.423,.254,.146,-.004,0,1.],[1.477,.19,.124,.001,0,1.],[1.505,.109,.106,0,0,1.]],18,spine)
	band(spine,BLACK,0,1.252,.163,.012,.302,.017)
	band(spine,TAPE,-.112,1.342,.146,.069,.024,.021)
	band(spine,DENIM,.115,1.283,.141,.064,.094,.023)
	band(spine,"536370",.115,1.319,.153,.067,.025,.021)
	band(spine,BLACK,0,1.501,.003,.121,.059,.114)
	# Padded courier pack and webbing.
	for s in [-1,1]:
		loft(spine,BLACK,[[1.138,.025,.016,.108,.157*s],[1.32,.031,.016,.137,.151*s],[1.404,.031,.019,.119,.151*s],[1.476,.026,.105,-.006,.143*s]],8)
		band(spine,"bda773",.152*s,1.375,.136,.029,.035,.012)
	loft(spine,BLACK,[[1.083,.113,.054,-.168],[1.14,.161,.084,-.174],[1.36,.157,.089,-.162],[1.436,.115,.067,-.152]])
	band(spine,"39576b",0,1.242,-.237,.142,.213,.051)
	band(spine,TAPE,0,1.298,-.274,.12,.02,.019)

func portrait():
	band(spine,SKIN,0,1.558,.008,.076,.128,.071)
	loft(head,SKIN,[[1.552,.044,.061,.071],[1.588,.082,.093,.037],[1.641,.099,.111,.025],[1.688,.101,.113,.017],[1.755,.096,.107,.004],[1.795,.071,.078,.003]],16)
	loft(head,"2d211f",[[1.545,.043,.052,.074],[1.569,.078,.092,.04],[1.599,.087,.093,.039],[1.619,.091,.077,.031]],14)
	band(head,"773f34",0,1.604,.133,.029,.009,.007)
	loft(head,"b27250",[[1.626,.019,.024,.132],[1.641,.014,.026,.138],[1.68,.01,.009,.127]],7)
	band(head,BLACK,0,1.714,-.036,.109,.135,.087)
	for s in [-1,1]:
		band(head,SKIN,.102*s,1.647,.003,.014,.054,.024)
		band(head,"2a292c",.044*s,1.664,.122,.034,.025,.012)
		band(head,"0d151e",.042*s,1.683,.121,.041,.008,.011)
	band(head,"0c141c",0,1.704,.01,.117,.035,.136,16)
	loft(head,"223645",[[1.717,.118,.139,.009],[1.769,.117,.136,.012],[1.81,.089,.111,.012],[1.831,.028,.039,.015]],16)
	band(head,BLACK,0,1.709,.145,.116,.017,.089,16)
	band(head,TAPE,0,1.758,.145,.033,.027,.008)
