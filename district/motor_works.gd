extends RefCounted
const STATIONS={"Inventory":Vector2(-5,7.4),"Service":Vector2(0,7.4),"Wash":Vector2(5,7.4)}

const INTERIOR=preload("res://district/workshop.gd")
var world

func _init(district):
	world=district

func forecourt():
	world.building(0,18,24,18,6.8,"455762","M O T O R     W O R K S",true)
	facade(world.group)
	workstations()
	INTERIOR.new(world).build()
	world.start(0,0)
	# Work bays
	for side in [-1,1]:
		# Wall sconces serve the rear of the forecourt without lamp posts in the aisle.
		world.lamps.append([Vector3(side*5.,3.55,7.3),Color("ffb765" if side<0 else "55e3eb")])
		world.lamp(side*8,-5,world.GOLD)
		for i in range(-5,7):
			world.box(side*6,.024,i,.22,.025,.62,world.GOLD)
		world.box(side*2,.016,.5,.072,.012,8,"c0c6ae")
		world.box(side*4,.016,4.5,4,.012,.073,"c0c6ae")
		# Wheel guides and recessed inspection strips
		for strip in [-2,2]:
			world.box(side*2,.022,strip,.148,.014,1.3,world.IRON)
			world.box(side*2,.035,strip,.055,.01,1.2,"bfdcbb",true)
		world.box(side*6.6,.017,0,.045,.02,8.2,world.GOLD)
		world.box(side*7,.02,0,.55,.026,8,world.IRON)
		for i in 38:
			world.box(side*7,.037,i*.21-3.9,.51,.03,.044,world.TRIM)
		for i in 12:
			world.box(side*(8.5+i*.62),.015,3.8,.29,.02,2.2,world.GOLD,false,.5)
		for i in 4:
			world.box(side*(9+i*3),.015,-2,.12,.02,6,world.TRIM)
		# Neon canopy
		world.box(side*9.5,2.2,8.5,.37,4.4,.4,world.IRON)
		world.box(side*9.5,2.2,8.26,.15,4.4,.06,world.CYAN,true)
		world.box(side*9.5,3.6,6.1,.19,.16,5.1,world.IRON)
		world.box(side*9.5,3.46,6.1,.1,.11,5,world.CYAN,true)
		# 80 mm stepped pedestrian verge. Leave the garage driveway flush.
		world.solid(side*21.,.04,-7.36,19.5,.08,2.87)
		for i in 13:
			world.box(side*(12.+1.5*i),.037,-7.36,1.485,.078,2.87,"979691")
			world.box(side*(12.+1.5*i),.049,-8.77,1.482,.091,.17,"b1ae9e")
			if i in [3,9]:
				world.box(side*(12.+1.5*i),.091,-8.37,.91,.022,.46,SEAL)
				for k in 10:world.box(side*(11.58+1.5*i+k*.09),.109,-8.37,.043,.018,.44,STEEL)
	# Identification tabs, flush access covers and a continuous walking aisle.
	for k in 3:
		var x=(k-1)*4
		world.box(x,.018,3.54,1.04,.012,.7,"243542")
		world.stencil("0"+str(k+1),x,.04,3.54,"deb672",.008)
		for side in [-1,1]:
			world.box(x+.61*side,.019,3.54,.06,.012,.63,"c59851")
			world.box(x+1.67*side,.013,-3.22,.42,.012,.089,"ded4bf")
			world.box(x+1.84*side,.013,-3.05,.08,.012,.42,"ded4bf")
		for i in 4:
			world.box(x+.8*(i-1.5),.016,4.92,.45,.012,.07,"c8c0ab")
	world.stencil("G R E Y H A V E N     /     M O T O R   W O R K S",0,.04,-5.24,"e4c185",.0065)
	for side in [-1,1]:
		for i in 3:
			world.box(side*(4.88+i*.35),.014,-5.24,.13,.012,.55,[world.CYAN,world.TRIM,world.GOLD][i],false,-.38)
	world.flush()
	for s in [-1,1]:
		for i in 4: world.tree(s*(12+6*i),-4.8)
		for i in 4: world.prop(s*(7.4+i*.86),-3.2,0)
		world.prop(s*9,2,2)
		world.prop(s*11,2,3)
		world.prop(s*9,4,4)
		world.container(s*24,7,0,"c4472e")
		world.container(s*24,10,0,"147981")
	world.building(-25,25,17,18,12,"875d50","IRONWORKS")
	world.building(27,24,15,19,9,"457379")
	world.building(0,51,60,19,8,"67504a","GREYHAVEN   /   FREIGHT")

const STEEL="344653"
const SEAL="101b23"
const WHITE="dfdfcf"
const RUST="a04d2c"
const STRIPE="ff993b"
const ICE="6dcfe2"

# All facade details inherit the main roof's camera cutaway. Station fixtures
# are kept in a separate batch so they remain visible during interaction.
func facade(shell):
	world.start(0,0)
	# Paint booth transoms, shutter rails, rubber skirts and safety stops.
	for bay in [-1,0,1]:
		var x=bay*6
		if bay==0:
			world.box(0,3.8,8.48,5.7,.4,.92,SEAL)
			world.box(0,3.54,8.33,5.04,.068,.25,WHITE,true)
			for s in [-1,1]:
				world.box(s*2.7,1.86,8.68,.083,3.72,.24,world.TRIM)
				world.box(s*2.59,1.96,8.63,.045,2.94,.04,"71fadc",true)
			world.label("02    /    SERVICE",0,3.81,7.99,WHITE,.0047,PI)
			continue
		world.box(x,1.93,8.73,5.46,3.83,.12,"435360")
		for i in 13:
			var y=.21+i*.278
			world.box(x,y,8.646,5.36,.026,.064,SEAL)
			world.box(x,y+.033,8.65,5.36,.019,.058,"83929a")
		world.box(x,2.52,8.59,5.37,.96,.08,SEAL)
		for i in 8:
			var u=x+(i-3.5)*.655
			var glass=["8d7366","5a8695","4d8e96"][bay+1]
			world.box(u,2.52,8.547,.59,.78,.024,glass,true)
			world.box(u,2.77,8.51,.59,.06,.04,SEAL)
			world.box(u,2.21,8.522,.59,.08,.04,STEEL)
		world.box(x,.13,8.59,5.44,.2,.11,SEAL)
		world.box(x,3.85,8.43,5.82,.35,.72,SEAL)
		world.box(x,3.64,8.23,4.89,.063,.21,WHITE,true)
		var client=["PARTS","SERVICE","WASH"][bay+1]
		world.label("0%d    /    %s"%[bay+2,client],x,3.29,8.58,WHITE,.0057,PI)
	for side in [-1,1]:
		for i in 2:
			var x=side*(3+i*6)
			world.box(x,2.15,8.57,.54,4.3,.55,SEAL)
			world.box(x,2.15,8.29,.21,4.3,.09,STEEL)
			world.box(x,1.02,8.23,.55,2.04,.12,RUST)
			for k in 5:world.box(x,.29+k*.34,8.15,.53,.105,.05,STRIPE)
			world.box(x,2.91,8.19,.084,1.32,.08,ICE,true)
		for i in 3:
			var x=side*(10+i*.27)
			world.box(x,3.24,8.47,.16,6.48,.21,[STEEL,RUST,STEEL][i])
			for j in 3:world.box(x,.8+j*2.15,8.47,.22,.21,.23,world.TRIM)
		world.box(side*11.41,2.97,8.78,.78,5.94,.53,SEAL)
		for j in 32:world.box(side*11.41,.2+.17*j,8.46,.76,.072,.19,STEEL)
	# Hose conduits and cantilevered maintenance walkways on both wings.
	for s in [-1,1]:
		var x=s*10.51
		world.box(x,4.52,8.17,2.17,.155,1.44,SEAL)
		world.box(x,5.18,7.53,2.16,.058,.068,STRIPE)
		for i in 5:
			var u=x+(i-2)*.49
			world.box(u,4.86,7.53,.042,.65,.051,STRIPE)
			if i%2==0:
				var brace=Basis(Vector3.RIGHT,-.8).scaled_local(Vector3(.082,1.22,.082))
				world.batches[0].append([Transform3D(brace,Vector3(u,4.,8.09)),Color(STEEL)])
		for i in 7:
			world.box(x,4.62,7.59+i*.146,2.11,.041,.08,STEEL)
		# Offset steel ribs with tall smoked side transoms.
		for i in 5:
			var z=11.+3.45*i
			world.box(s*12.23,3.24,z,.34,6.48,.24,SEAL)
			world.box(s*12.23,3.76,z+1.6,.062,3.19,2.79,"38505f")
			for j in 4:
				world.box(s*12.279,3.77,z+.554+.686*j,.045,2.98,.61,"677e86" if i%2 else "365359")
			world.box(s*12.34,2.16,z+1.6,.24,.13,2.95,RUST)
			world.box(s*12.34,4.54,z+1.6,.074,.073,2.95,SEAL)
	# Ribbed cornice and a run of inset hangar glazing.
	world.box(0,5.94,8.55,24.32,.28,.92,SEAL)
	world.box(0,5.82,8.064,22.94,.052,.059,"ffa352",true)
	for k in 30:
		world.box((k-14.5)*.78,6.29,8.766,.7,.33,.13,"466073",true)
	world.box(0,6.63,8.64,24.49,.22,.96,STEEL)
	for j in 32:world.box(-11.63+j*.75,6.98,9.9,.079,.12,2.91,STEEL)
	world.flush(70)
	world.group.reparent(shell)

func workstations():
	world.start(0,0)
	for id in STATIONS:
		var p=STATIONS[id]
		var x=p.x
		var tint={"Inventory":"ffb65b","Service":"89edca","Wash":"68cdf7"}[id]
		# The flat island extends from z=5.45 to the terminal at z=8.1.
		# Use an open outline so the apron shader and headlamp pools show through.
		for side in [-1,1]:
			world.box(x+side*1.59,.017,6.7,.07,.012,2.31,tint)
			world.box(x+side*1.42,.017,5.57,.37,.012,.067,tint)
			world.box(x+side*1.49,.018,6.17,.085,.014,1,tint,true)
		world.stencil(id.to_upper(),x,.04,5.89,tint,.0049)
		if id=="Service":
			for s in [-1,1]:
				world.box(s*1.52,.022,8.84,.077,.022,2.8,tint)
				for k in 3:world.box(s*.23,.021,7.18+k*.48,.52,.021,.098,tint,false,s*.51)
			continue
		world.box(x,.08,8.33,2.7,.16,.54,SEAL)
		world.solid(x,.6,8.34,2.7,1.2,.6)
		for side in [-1,1]:
			world.box(x+side*1.23,.49,8.31,.13,.91,.16,STRIPE)
			world.box(x+side*1.23,.77,8.31,.14,.12,.17,SEAL)
		# Customer display with recessed touch panel, reader and status line.
		world.box(x,.71,8.22,.47,1.42,.39,STEEL)
		world.box(x,1.34,8.22,.56,.47,.44,SEAL)
		world.box(x,1.39,7.992,.44,.25,.034,tint,true)
		world.box(x,1.18,7.98,.24,.045,.071,world.TRIM)
		world.box(x,1.57,8.22,.56,.06,.45,tint,true)
		world.box(x,.64,8.005,.09,.56,.04,tint,true)
	lockers(STATIONS.Inventory.x)
	wash_rack(STATIONS.Wash.x)
	world.flush(48)

func lockers(x):
	for side in [-1,1]:
		world.box(x+side*.71,.99,8.31,.81,1.78,.43,SEAL)
		for row in 3:
			var y=.45+.56*row
			world.box(x+side*.71,y,8.24,.74,.51,.39,"935235" if row else STEEL)
			world.box(x+side*.92,y,8.026,.08,.17,.045,world.TRIM)
			for i in 3:world.box(x+side*.62,y+.08+.04*i,8.03,.28,.019,.035,SEAL)
		world.box(x+side*.71,1.92,8.31,.88,.082,.55,STRIPE)

func wash_rack(x):
	for side in [-1,1]:
		var u=x+side*.73
		world.box(u,.85,8.32,.75,1.58,.44,"246077")
		world.box(u,1.59,8.31,.79,.146,.52,ICE,true)
		world.box(u,.33,8.052,.74,.13,.103,SEAL)
		# Hanging pressure hose, reel and spray wand.
		world.box(u,1,7.994,.23,.23,.21,world.TRIM)
		for i in 20:
			var a=i*TAU/20
			var twist=Basis(Vector3.BACK,-a)
			var pos=Vector3(u+.293*sin(a),1+.367*cos(a),7.99)
			world.batches[0].append([Transform3D(twist.scaled_local(Vector3(.121,.065,.09)),pos),Color(SEAL)])
		world.box(u+side*.35,1.08,7.95,.056,1.11,.056,WHITE)
		world.box(u+side*.35,.72,7.95,.118,.41,.13,STRIPE)
