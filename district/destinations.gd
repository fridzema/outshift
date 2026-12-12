extends RefCounted

var world

func _init(district):
	world=district

func petrol():
	world.building(45,-85,29,14,6,"406471","GREYHAVEN   FUEL")
	# The canopy cuts away without hiding the islands or their collision bodies.
	world.start(45,-53)
	world.box(0,5,0,26,.76,13,"243645")
	world.box(0,5.21,0,26.2,.25,13.2,world.RED,true)
	world.box(0,4.7,0,26.2,.07,13.2,"fff2da",true)
	for side in [-1,1]:
		world.box(0,5.04,side*6.62,14,1.08,.14,"1a2734")
		world.label("G R E Y H A V E N    F U E L",0,5.04,6.71*side,"fff4e1",.009,PI if side<0 else 0)
		for j in 3:
			world.box(side*(8.4+j*.48),5.44,0,.25,.06,12.6,[world.GOLD,world.RED,"bd3922"][j],false,-.16)
		# Louvered heat exchangers and cap rails
		world.box(side*11.4,5.65,0,2.1,.54,6.3,"62767b")
		world.box(side*11.4,5.94,0,1.91,.05,6.01,world.IRON)
		for j in 19:world.box(side*11.4,6,-2.79+.31*j,1.85,.06,.085,world.TRIM)
		world.box(0,5.46,side*6.35,26,.17,.18,world.TRIM)
		for x in [-9,0,9]:
			world.box(x,4.6,side*3,2,.15,1,"fceede",true)
			world.lamps.append([Vector3(45+x,4,-53+side*3),Color("ffe7c0")])
	# Twin amber and vermilion chevrons, repeated on the forecourt.
	for side in [-1,1]:
		world.box(0,5.43,side*3.4,12,.06,.08,"9eabaa")
		for j in 2:
			world.box(-.68+j*1.72,5.46,side*1.11,1.08,.08,2.78,world.RED if j else world.GOLD,false,side*.56)
	world.stencil("GREYHAVEN",0,5.54,4.62,"ffeed0",.018)
	world.flush()
	world.blocks.append([world.group,AABB(Vector3(32,4,-60),Vector3(26,2,14))])

	world.start(45,-53)
	for x in [-9,0,9]:
		world.box(x,2.45,0,.6,4.9,.6,world.IRON)
		world.solid(45+x,2.4,-53,1.5,4.8,5.2)
		world.box(x,.16,0,1.5,.32,5.2,world.TRIM)
		world.box(x,.18,0,1.52,.12,5.22,world.GOLD)
		for side in [-1,1]:
			world.box(x,1,side*1.5,1.1,1.8,.85,world.RED)
			world.box(x,1.35,side*1.5,1.13,.53,.88,world.IRON)
			world.box(x,1.46,side*1.5,.7,.25,.91,world.CYAN,true)
			world.box(x,1.93,side*1.5,1.2,.14,.95,"f4e3bf")
			world.box(x,2.71,side*.32,.36,2.16,.055,"ffbc69",true)
			for k in [-1,1]:
				world.box(x+.58*k,1.13,side*1.5,.07,1.27,.14,world.IRON)
				world.box(x+.62*k,.89,side*1.5,.07,.45,.17,world.GOLD)
				world.box(x+.52*k,.67,side*2.35,.13,.93,.13,world.GOLD)
				world.box(x+.52*k,1,side*2.35,.14,.1,.14,world.IRON)
		for k in 6:
			world.box(x,.012,-3.3-.56*k,1.84,.014,.19,world.GOLD,false,-.32)
	for side in [-1,1]:
		for i in 4:
			world.box(side*(4.5+9*i),.014,-16,.11,.015,8,"dbd8cb")
		world.box(side*4.5,.013,0,.13,.015,15.2,"d6d5bd")
	world.flush(75)
	fuel_apron()

func fuel_apron():
	world.start(45,-42)
	# Paint stays outside the delivery ring, apart from the stop box corners.
	for side in [-1,1]:
		for k in [-1,1]:
			world.box(side*1.93,.014,k*2.77,.81,.018,.12,"faf4dd")
			world.box(side*2.28,.014,k*2.36,.12,.018,.84,"faf4dd")
		world.box(side*5.96,.014,.34,.14,.016,8.8,world.GOLD)
		world.box(side*6.98,.014,.34,.14,.016,8.8,world.GOLD)
		for i in 10:
			world.box(side*6.48,.014,-3.58+i*.87,1.16,.016,.22,world.GOLD,false,-side*.54)
		for i in 2:
			world.box(.83*side,.014,9.52+i*1.92,2.18,.016,.75,world.RED if i else world.GOLD,false,-side*.57)
		for i in 5:
			world.box(side*4.86,.014,5.9+i*1.87,.17,.012,1.03,"ecdbc0")
			world.box(side*8.15,.016,5.92+i*1.61,.12,.016,1.07,"fff2b0",true)
	# Slim monolith on the forecourt margin. All entrance lanes remain open.
	var x=10.4
	var z=9.7
	world.box(x,.29,z,3.54,.56,1.22,world.IRON)
	world.box(x,2.83,z,2.92,5.28,.59,"162739")
	world.box(x,4.86,z,3.03,1.26,.62,"ae331f")
	world.box(x,5.55,z,3.06,.1,.63,world.GOLD,true)
	for side in [-1,1]:
		world.box(x+side*1.51,2.88,z,.09,5.24,.64,world.RED,true)
		world.box(x,3.83,z+side*.31,2.5,.06,.04,world.TRIM)
		for j in 3:
			world.box(x,1.23+.82*j,z+side*.31,2.49,.045,.04,"6a8087")
	world.label("GH   /   24",x,4.89,z+.34,"fff2e1",.006)
	world.label("95    1.89
98    2.09
D      1.79",x,2.56,z+.34,"ffab48",.0054)
	world.lamps.append([Vector3(45+x,3.4,-42+z),Color("ff732a")])
	world.stencil("G R E Y H A V E N    F U E L",0,.039,6.82,"ffe5ad",.009)
	world.flush(78)

const VIOLET="9554ea"
const ACID="d4f853"
const CHALK="d3dbd3"

func drift_pad():
	world.start(135,29)
	for r in [10,23,29]:
		for i in 84:
			var a=TAU*i/84
			# Break the circles at the west gate to leave a clear receiving lane.
			if r>10 and sin(a)<0 and abs(r*cos(a))<6.:continue
			world.box(r*sin(a),.018,r*cos(a),r*.078,.02,.18,ACID if r==23 else world.TRIM,false,a)
			if r==29 and i%7<3:
				world.box((r+.61)*sin(a),.018,(r+.61)*cos(a),r*.074,.02,.69,VIOLET,false,a)
	for i in 14:
		var a=TAU*i/14
		world.box(5*sin(a),.018,5*cos(a),1,.02,3,world.TRIM,false,a)
	world.stencil("D C",0,.04,0,ACID,.024)
	for s in [-1,1]:
		for t in [-1,1]:
			world.lamp(29*s,29*t,VIOLET if t<0 else "ff8054")
			for i in 9:
				world.box((10+3*i)*s,.42,33*t,2.99,.84,.6,VIOLET if i%2 else world.TRIM)
			world.solid(135+22*s,.42,29+33*t,27,.84,.6)
	world.flush()
	for i in 12:
		var a=TAU*i/12
		world.prop(135+15*sin(a),29+15*cos(a),0)
	for i in [-1,1]:world.container(135+i*18,-6,0,"514294")
	drift_entry()
	drift_tower()

func drift_entry():
	world.start(113,29)
	# Checker strip, painted pit box and slanted crew emblem.
	for j in 3:
		for i in 14:
			world.box(-10+j*.53,.015,(i-6.5)*.53,.52,.014,.52,CHALK if (i+j)%2 else world.IRON)
	for side in [-1,1]:
		world.box(-6,.015,side*5.42,14,.014,.19,ACID)
		world.box(-6,.015,side*5.83,14,.014,.39,VIOLET)
		for k in [-1,1]:
			world.box(k*2.82,.015,side*1.58,.12,.014,.71,CHALK)
			world.box(k*2.34,.015,side*1.89,1,.014,.12,CHALK)
		for j in 2:
			world.box(-6.3-j*1.16,.015,side*.65,.39,.014,1.6,ACID,false,-side*.55)
		# Lightweight floodlight trusses outside the 12 m approach.
		var z=7.1*side
		world.box(-11,.18,z,1.35,.36,1.35,world.IRON)
		for offset in [-1,1]:
			world.box(-11+offset*.32,2.26,z,.11,4.42,.16,world.TRIM)
		for k in 7:
			world.box(-11,.64+k*.52,z,.74,.08,.23,world.IRON)
		world.box(-11,4.64,z,1.79,1.02,.52,world.IRON)
		for i in 3:
			for j in 2:
				world.box(-11+(i-1)*.52,4.44+j*.41,z,.43,.33,.55,"d7b4ff",true)
		world.box(-11,2.32,z,.55,3.2,.32,VIOLET,true)
		world.lamps.append([Vector3(102,4.44,29+z),Color("b78bff")])
		for i in 4:
			world.box(-8.2+i*2.3,.018,z,1.58,.021,.12,VIOLET,true)
	for i in 3:
		world.box(-4.88+i*.64,.014,-7.95,.49,.016,1.94,VIOLET if i==0 else ACID,false,.37)
	world.stencil("D R I F T   C R E W",1.14,.039,-7.95,"e0ebc8",.013)
	world.stencil("P I T    /    0 1",-5.1,.039,8,"e0ebc8",.008)
	world.flush(80)

func drift_tower():
	# Container-top timing booth, supported entirely by the existing container.
	world.start(117,-6)
	world.box(0,2.85,0,11.8,.3,2.52,world.IRON)
	world.box(0,4.17,0,10.43,2.43,2.23,"273542")
	world.box(0,4.38,0,10.63,1.24,2.32,"426075")
	for i in 7:
		world.box(-5.1+i*1.7,4.4,0,.12,1.24,2.38,world.IRON)
	world.box(0,5.45,0,11.28,.29,2.48,VIOLET,true)
	world.box(0,5.73,0,11.33,.16,2.54,world.IRON)
	world.box(0,3.17,0,10.44,.09,2.25,ACID,true)
	world.box(0,1.62,1.44,10.98,1.73,.11,world.IRON)
	world.label("D R I F T   C R E W    /    0 1",0,1.64,1.51,ACID,.009)
	for side in [-1,1]:
		world.box(side*4.63,5.91,0,.13,4.28,.14,world.TRIM)
		world.box(side*4.63,8.1,0,.18,.21,.18,world.RED,true)
		world.box(side*4.63,6.62,0,1.24,1.21,.86,world.IRON)
		for i in 3:
			world.box(side*4.63,6.23+i*.4,0,1,.27,.87,"e1cbff",true)
		world.lamps.append([Vector3(117+side*4.63,6.43,-4),Color("d8b8ff")])
	world.flush(95)
	world.blocks.append([world.group,AABB(Vector3(111,2.7,-7.3),Vector3(12,5.4,2.6))])

func salvage_yard():
	world.building(-55,-86,42,14,8,"865342","TIDE   /   SALVAGE")
	for i in 7:world.prop(-70+4*i,-27,7)
	for i in 6:
		for j in 3:
			world.prop(-69+i*6,-50-j*4,[2,3,5][j])
		world.container(-72+19*(i%3),-33-4*floor(i/3.),0,"a65935")
	# Leave the lanes between the gate, crate rows and salvage office clear.
	for i in 4:
		wreck_stack(-17,-52-i*3.3,1+i%3,i)
	wreck_stack(-64,-60,2,2)
	wreck_stack(-56,-60,3,1)
	world.start(-45,-61)
	world.lamp(-30,-14,world.GOLD)
	world.lamp(3,-14,world.GOLD)
	world.lamp(-12,14,world.GOLD)
	world.lamp(28,14,world.GOLD)
	for i in 6:
		for side in [-1,1]:
			world.box(-24+i*6+side*2,.03,6,.12,.02,12,"bb9452")
			world.box(-24+i*6+side*1.6,.03,12,.9,.02,.1,"bb9452")
	world.flush()
	# The gantry spans the entry. Only its legs obstruct vehicles.
	world.start(-26,-32)
	for side in [-1,1]:
		var x=side*5.8
		world.solid(-26+x,2.7,-32,.96,5.4,1.8)
		world.box(x,.38,0,.96,.76,1.8,world.IRON)
		world.box(x,3,0,.64,5.35,.72,"a84c2b")
		world.box(x,3,0,.19,5.35,.8,"522f23")
		for i in 5:world.box(x,.2+i*.33,0,1,.14,1.85 if i<2 else .81,world.GOLD)
		world.box(x,5.9,0,.21,.24,.21,world.RED,true)
		world.box(0,5.7,side*.54,13.2,.11,.08,world.GOLD,true)
		world.label("TIDE    /    SALVAGE",0,5.04,side*.55,world.GOLD,.015,PI if side<0 else 0)
	world.box(0,5,0,13,1.43,1,world.IRON)
	world.box(0,4.27,0,12,.08,.54,"ffe493",true)
	world.lamps.append([Vector3(-26,4.1,-32),Color("ffb259")])
	world.flush()
	world.blocks.append([world.group,AABB(Vector3(-32.5,4.22,-32.6),Vector3(13,1.7,1.2))])

func wreck_stack(x,z,count,variant):
	world.start(x,z)
	var rust=["a54a28","3a675f","baa15f","5c342e"]
	for level in count:
		var y=.42+level*1.14
		var c=rust[(variant+level)%4]
		var offset=.22 if level%2 else -.22
		world.box(offset,y,0,4.64,.72,1.84,c)
		world.box(offset,y+.06,0,4.71,.15,1.88,"503b31")
		world.box(offset+.22,y+.45,0,2.42,.43,1.68,"1f2c32")
		world.box(offset+.22,y+.71,0,2.36,.1,1.68,c)
		world.box(offset-1.68,y+.36,0,1.2,.05,1.48,world.IRON)
		for s in [-1,1]:
			world.box(offset-1.7,y+.45,s*.49,.3,.16,.31,"4a4646")
			for a in [-1,1]:
				world.box(offset+.22+a*1.07,y+.52,s*.81,.18,.39,.09,c)
				world.box(offset+a*1.5,y-.1,s*.92,.66,.47,.12,"242125")
				world.box(offset+a*1.5,y-.1,s*.99,.28,.26,.05,"826653")
			world.box(offset+.3,y+.55,s*.84,.12,.3,.08,c)
	world.flush(70)
	var h=count*1.14
	world.solid(x,h*.5,z,4.95,h,2)
	world.blocks.append([world.group,AABB(Vector3(x-2.5,0,z-1),Vector3(5,h,2))])
