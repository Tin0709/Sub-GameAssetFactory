shader_type spatial;
render_mode diffuse_burley;
uniform float flash = 0.;
uniform float fade = 1.;
uniform float grey = 0.;
void fragment() {
	if (fade < 1. && fract(52.982 * fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.00584)))) > fade) discard;
	vec3 ink = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) ink = mix(ink/12.92, pow((ink+.055)/1.055,vec3(2.4)),step(.04045,ink));
	ALBEDO = mix(ink,vec3(dot(ink,vec3(.2126,.7152,.0722))),grey*.86);
	ROUGHNESS = .94;
	EMISSION = flash*vec3(3.2,1.93,.70)*.88;
}
