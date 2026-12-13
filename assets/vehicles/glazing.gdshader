shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

// Opaque, single-pass privacy glass. Low-frequency sky and dock silhouettes
// make the reflections respond to viewing angle without an additional viewport.
uniform bool storm = true;
void fragment() {
	vec3 v = normalize(VIEW);
	vec3 n = normalize(NORMAL);
	float fresnel = pow(1.0 - clamp(abs(dot(v,n)),0.0,1.0),3.0);
	vec3 r = mat3(INV_VIEW_MATRIX) * reflect(-v,n);
	vec2 edge = floor(r.xz * vec2(14.0,10.0));
	float roof = .075 + .24 * fract(dot(edge, vec2(.3571,.733)));
	float sky = smoothstep(roof-.06,roof+.06,r.y);
	float glow = smoothstep(.83,1.,r.y);
	vec3 horizon = storm ? vec3(.103,.176,.25) : vec3(.31,.464,.543);
	vec3 tint = mix(vec3(.016,.038,.057), horizon, sky*(.67-.32*glow));
	vec3 glass = mix(tint,horizon,fresnel);
	ALBEDO = vec3(.012,.024,.042);
	EMISSION = OUTPUT_IS_SRGB ? glass : pow(glass,vec3(2.2));
	METALLIC = .55;
	ROUGHNESS = .18;
	SPECULAR = .54;
}
