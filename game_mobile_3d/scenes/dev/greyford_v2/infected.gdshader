shader_type spatial;
render_mode diffuse_burley;
uniform float flash = 0.;
uniform float fade = 1.;
uniform float grey = 0.;
uniform float pack_pressure = 0.;
void vertex() {
	// Compress the soft pack between the spine and a hard landing.
	VERTEX.z += max(-VERTEX.z-.10,0.)*pack_pressure;
}
void fragment() {
	if (fade < 1. && fract(52.982 * fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.00584)))) > fade) discard;
	vec3 ink = COLOR.rgb;
	// WalkerModel already writes linear vertex colours.
	ALBEDO = mix(ink,vec3(dot(ink,vec3(.2126,.7152,.0722))),grey*.86);
	ROUGHNESS = .94;
	EMISSION = flash*vec3(2.,1.93,.70)*.88;
}
