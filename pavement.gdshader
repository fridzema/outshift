shader_type spatial;
varying vec3 world;
uniform vec4 yard;
uniform float wet = 1.;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 lights[6];
uniform vec3 tints[6];
uniform int count = 0;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float patch = texture(grain,p*.014).r;
	float grit = texture(grain,p*.13).r;
	vec2 lane = abs(mod(p+vec2(45.,61.),90.)-45.);
	float r = min(lane.x,lane.y);
	float road = 1.-step(7.,r);
	float walk = step(7.,r)-step(10.,r);
	vec2 seam = abs(fract(p*.65+.5)-.5);
	float joint = 1.-smoothstep(.007,.032,min(seam.x,seam.y));
	float curb = 1.-smoothstep(.06,.12,abs(r-7.12));
	float track = 1.-smoothstep(.16,.56,abs(abs(r-3.3)-.87));
	track *= smoothstep(7.,12.,max(lane.x,lane.y));
	float base = .12+.10*step(7.,r)+walk*(.10-.15*joint)+.14*grit+.08*patch;
	base += .17*curb-.048*track;
	float water = wet*smoothstep(.35,.68,patch+.12*grit-.1*walk);
	ALBEDO = vec3(.83,.94,1.)*base*(1.-.18*water);
	ROUGHNESS = mix(.84,.24+.19*grit+.18*walk,wet)-.13*water;
	METALLIC = .12*wet;
	vec2 ripple = vec2(grit-.5,texture(grain,p.yx*.113).r-.5);
	// Match the apron blend in surface.gd. Rust dust, loose chips and paired
	// wheel ruts distinguish the yard even under the blue night lighting.
	vec2 edge = abs(p-yard.xy)-yard.zw;
	float gravel = 1.-smoothstep(-.55,.55,max(edge.x,edge.y));
	if (gravel > 0.) {
		float aggregate = texture(grain,p*.31).r;
		float chips = smoothstep(.5,.7,aggregate+.27*(grit-.5));
		float path = abs(p.x+26.+.65*sin(.33*p.y));
		float ruts = 1.-smoothstep(.17,.37,abs(path-.86));
		vec3 soil = mix(vec3(.24,.16,.11),vec3(.55,.45,.32),patch);
		soil *= .72+.56*chips+.32*grit-.21*ruts;
		ALBEDO = mix(ALBEDO,soil*(1.-.24*water),gravel);
		ROUGHNESS = mix(ROUGHNESS,.91-.33*water,gravel);
		METALLIC *= 1.-gravel;
		ripple += vec2(aggregate-.5,grit-.5)*gravel;
	}
	NORMAL = normalize(NORMAL+vec3(ripple,0.)*(.09-.055*water+.36*gravel));

	// Mirror each local light below the ground plane. Stretch the glint
	// along the sightline and break it up where the asphalt is rough.
	vec3 shine = vec3(0.);
	vec3 eye = CAMERA_POSITION_WORLD-world;
	vec2 along = normalize(eye.xz+vec2(.0001));
	vec2 across = vec2(-along.y,along.x);
	for (int i=0; i<count; i++) {
		vec2 delta = lights[i].xz-p + eye.xz*(lights[i].y/max(eye.y,.5));
		vec2 d = vec2(dot(delta,across),dot(delta,along)) + ripple*.84;
		float glow = 1./(1.+dot(d*d,vec2(3.8,.22)));
		shine += tints[i]*glow*glow;
	}
	EMISSION = shine*(1.-.84*gravel)*wet*(.22+water)*(.34+grit)*(.71+.29*road);
}
