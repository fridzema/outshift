shader_type spatial;
varying vec3 world;
uniform vec4 yard;
uniform float wet = 1.;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 lights[6];
uniform vec3 tints[6];
uniform int count = 0;
// 1 on Forward+: real screen-space reflections replace part of the faked glints.
uniform float hifi = 0.;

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
	// Narrow asphalt repairs, jagged sealed joints and aggregate wear.
	// Use a shared grain sample to break the edges at road scale.
	if (road>0. && abs(p.x)<35. && abs(p.y+16.)<7.) {
		vec2 local = vec2(mod(p.x+5.,11.)-5.5,p.y+16.);
		float split=abs(local.x+.37*sin(local.y*1.4)+.27*grit+.29*patch-.31);
		float tar=1.-smoothstep(.017,.046,split);
		vec2 repair=abs(local-vec2(2.4,2.1))-vec2(1.13,1.88);
		float seal=1.-smoothstep(-.032,.04,max(repair.x,repair.y)+.24*(grit-.5));
		ALBEDO*=1.-.39*tar-.18*seal;
		ROUGHNESS+=.08*seal-.07*tar;
	}
	bool indoor=abs(p.x)<11.86 && p.y>9. && p.y<26.85;
	if (indoor) {
		// Dry epoxy floor with aggregate, tire shadows and anti-slip wash tile.
		vec2 uv=abs(fract(p*vec2(.33333,.25)+.5)-.5);
		float groove=1.-smoothstep(.003,.011,min(uv.x,uv.y));
		float marks=(1.-smoothstep(.04,.44,abs(abs(p.x)-.86)))*(1.-smoothstep(17.,21.,p.y));
		float pit=1.-smoothstep(1.2,1.44,abs(p.x));
		float channels=1.-smoothstep(2.81,3.21,abs(p.y-16.));
		float grime=clamp(.19*groove+.36*marks+.29*pit*channels+.23*patch,0.,.77);
		float ao=smoothstep(.04,1.91,min(11.9-abs(p.x),26.6-p.y));
		float ambient=.43+.57*ao;
		float wash=(1.-smoothstep(2.09,2.16,abs(p.x-7.)))*(1.-smoothstep(5.41,5.51,abs(p.y-17.)));
		vec2 tile=abs(fract(p*2.)-.5);
		float grout=1.-smoothstep(.012,.036,min(tile.x,tile.y));
		vec3 coat=mix(vec3(.41,.48,.51),vec3(.16,.42,.49)*(1.-.43*grout),wash);
		ALBEDO=ambient*coat*(1.-grime)*(.83+.31*grit);
		ROUGHNESS=.35+.26*grit-.18*wash;
		METALLIC=.075;
		water=wash*smoothstep(.41,.74,patch+.12*grit);
		ripple*=.56;
	}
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
	if (!indoor && water*close_view>.01) {
		vec2 cell=p*1.7;
		float seed=fract(dot(floor(cell),vec2(.75487766,.56984029)));
		vec2 radial=fract(cell)-.5+.23*(fract(seed*vec2(7.,11.))-.5);
		float age=fract(TIME*1.8+seed*3.);
		float ring=1.-smoothstep(.008,.066,abs(length(radial)-age*.37));
		ripple+=radial*ring*(1.-age)*water*close_view*3.1;
	}
	if (!indoor) {
		// Wet asphalt is darker and close to a mirror; SSR supplies the neon.
		float soak = wet*hifi*(1.-gravel);
		ALBEDO *= 1.-.42*soak;
		ROUGHNESS = max(.05,ROUGHNESS-soak*(.14+.1*water));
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
	// Project the facade cornice and two rows of roof lights into puddles.
	// A fixed plane intersection keeps this branch local to Motor Works.
	if (p.y<8.5 && p.y>-23. && abs(p.x)<26. && eye.z<-.1 && wet>0.) {
		vec3 ray=eye*((8.55-p.y)/-eye.z);
		vec2 q=vec2(p.x-ray.x,ray.y)+ripple*.91;
		float frame=1.-smoothstep(11.2,12.1,abs(q.x));
		float cornice=1.-smoothstep(.015,.31,abs(q.y-5.79));
		float lintel=1.-smoothstep(.14,.83,abs(q.y-4.9));
		float glazing=1.-smoothstep(.07,.36,abs(q.y-6.29));
		float dividers=1.-smoothstep(.27,.39,abs(mod(q.x+.39,.78)-.39));
		shine+=frame*(vec3(.76,.27,.12)*cornice+vec3(.09,.49,.5)*dividers*(glazing+lintel));
	}
	EMISSION = (1.-.45*hifi)*shine*(1.-.84*gravel)*wet*(.22+water)*(.34+grit)*(.71+.29*road);
}
