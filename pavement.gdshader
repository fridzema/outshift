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
	// Motor Works interrupts the central avenue between the two crossings.
	if (abs(p.x)<11. && p.y> -9. && p.y<67.) lane.x=45.;
	float r = min(lane.x,lane.y);
	float road = 1.-step(7.,r);
	float walk = step(7.,r)-step(10.,r);
	vec2 seam = abs(fract(p*.65+.5)-.5);
	float joint = 1.-smoothstep(.007,.032,min(seam.x,seam.y));
	float curb = 1.-smoothstep(.06,.12,abs(r-7.12));
	float track = 1.-smoothstep(.16,.56,abs(abs(r-3.3)-.87));
	track *= smoothstep(7.,12.,max(lane.x,lane.y));
	float gutter = 1.-smoothstep(.07,.22,abs(r-6.89));
	float base = .115+.085*step(7.,r)+walk*(.11-.15*joint)+.12*grit+.09*patch;
	base += .17*curb-.052*track-.051*gutter;
	float water = wet*smoothstep(.38,.72,patch+.12*grit-.1*walk+.26*gutter);
	ALBEDO = vec3(.83,.94,1.)*base*(1.-.18*water);
	ROUGHNESS = mix(.84,.24+.19*grit+.18*walk,wet)-.13*water;
	METALLIC = .12*wet;
	vec2 ripple = vec2(grit-.5,texture(grain,p.yx*.113).r-.5);
	// Polished concrete, compressed rubber tracks, expansion joints and oil
	// patches. Blend the roughness toward the drains rather than tiling a decal.
	vec2 apron_edge = abs(p-vec2(0.,1.))-vec2(7.,7.7);
	float apron = 1.-smoothstep(-.06,.06,max(apron_edge.x,apron_edge.y));
	if (apron > 0.) {
		vec2 local = vec2(mod(p.x+2.,4.)-2.,p.y);
		float tire = 1.-smoothstep(.04,.31,abs(abs(local.x)-.82));
		tire *= 1.-smoothstep(1.7,3.8,local.y);
		vec2 slab = abs(fract((p-vec2(.0,.5))/vec2(4.,4.))-.5)*4.;
		float groove = 1.-smoothstep(.009,.049,min(slab.x,slab.y));
		float run = 1.-smoothstep(.12,.78,abs(6.91-abs(p.x)));
		float oil = smoothstep(.49,.72,patch+.2*grit)*(1.-smoothstep(.18,.92,length(local*vec2(.9,.52))));
		float shade = .24+.105*grit+.07*patch-.076*tire-.106*groove-.134*oil;
		float pool = smoothstep(.41,.72,patch+.1*grit+.13*tire+.22*run);
		water=mix(water,pool*wet,apron);
		vec3 cement = vec3(.83,.94,1.)*shade*(1.-.26*water);
		ALBEDO=mix(ALBEDO,cement,apron);
		ROUGHNESS=mix(ROUGHNESS,mix(.68,.35,wet)-.16*water-.04*oil,apron);
		ripple*=1.-.41*apron;
	}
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
	// Expanding rain rings perturb the reflected light only on nearby puddles.
	float close_view=1.-smoothstep(17.,32.,length(CAMERA_POSITION_WORLD-world));
	if (water*close_view>.01) {
		vec2 cell=p*1.7;
		float seed=fract(dot(floor(cell),vec2(.75487766,.56984029)));
		vec2 radial=fract(cell)-.5+.23*(fract(seed*vec2(7.,11.))-.5);
		float age=fract(TIME*1.8+seed*3.);
		float ring=1.-smoothstep(.008,.066,abs(length(radial)-age*.37));
		ripple+=radial*ring*(1.-age)*water*close_view*3.1;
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
	// Approximate the three glazed transoms as long, broken specular streaks.
	if (apron>0. && wet>0.) {
		vec2 mirror = p-eye.xz*(2.5/max(eye.y,.5))+ripple*.43;
		vec2 offset = vec2(mod(mirror.x+3.,6.)-3.,mirror.y-8.55);
		float mask = (1.-smoothstep(2.,2.77,abs(offset.x)))/(1.+offset.y*offset.y*.83);
		vec3 window = mix(vec3(1.,.43,.17),vec3(.12,.78,.85),smoothstep(-4.,-2.,mirror.x));
		shine+=apron*mask*window*.59;
	}
	EMISSION = shine*(1.-.84*gravel)*wet*(.22+water)*(.34+grit)*(.71+.29*road);
}
