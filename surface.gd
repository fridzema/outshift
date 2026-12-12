extends RefCounted

# Greyhaven map coordinates in metres (X,Z). The pavement shader shares this footprint.
const YARD := Rect2(-79,-95,68,68)

static func gravel_at(point: Vector3) -> float:
	var local := (Vector2(point.x,point.z)-YARD.get_center()).abs() - YARD.size*.5
	# Loose aggregate thins across the last metre of each driveway.
	return 1.-smoothstep(-.55,.55,maxf(local.x,local.y))

static func crossing_at(point: Vector3) -> float:
	# Crossings repeat every 90 m, centered at (0,-16). Their 52 cm stripes
	# are averaged over the contact width so the grip change is continuous.
	var x := absf(wrapf(point.x+45.,0.,90.)-45.)
	var z := absf(wrapf(point.z+61.,0.,90.)-45.)
	var across := minf(x,z)
	var along := maxf(x,z)
	if across>6.36 or absf(along-8.)>1.325: return 0.
	var stripe := 1.-smoothstep(.16,.36,absf(across-roundf(across)))
	return stripe*(1.-smoothstep(1.125,1.325,absf(along-8.)))

static func friction(wet: bool, gravel: float, crossing: float) -> float:
	var road := .94 if wet else 1.11
	var paint := .78 if wet else 1.03
	var soil := .54 if wet else .72
	return lerpf(lerpf(road,paint,crossing),soil,gravel)
