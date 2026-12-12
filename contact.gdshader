shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
void fragment() {
	vec2 q = abs(UV*2.-1.);
	float edge = length(max(q-vec2(.39,.55),vec2(0.)));
	ALBEDO = vec3(.005,.009,.014);
	ALPHA = .74*(1.-smoothstep(.10,.47,edge));
}
