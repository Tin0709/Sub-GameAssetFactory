shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;

// Faces culled from the original map against a now-hidden solid cell.
// They are visible only while that storey is open and never cast shadows.
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float coverage = 0.;
varying vec3 tint;

void vertex() {
	int face = int(round(CUSTOM0.a * 255.));
	float sign_axis = (face & 1) == 0 ? -1. : 1.;
	NORMAL = face < 2 ? vec3(0., sign_axis, 0.) :
			(face < 4 ? vec3(0., 0., sign_axis) : vec3(sign_axis, 0., 0.));
	tint = pow(CUSTOM0.rgb, vec3(2.2));
}

void fragment() {
	vec2 size = vec2(textureSize(atlas, 0));
	vec2 px = UV * size;
	float lod = clamp(log2(max(1., max(length(dFdx(px)), length(dFdy(px))))) - .35, 0., 2.);
	vec2 width = clamp(fwidth(px), vec2(.001), vec2(1.));
	vec2 tap = floor(px) + .5 + clamp((fract(px) - .5) / width, vec2(-.5), vec2(.5));
	float rank = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711056, .00583715))));
	if (rank >= coverage) { discard; }
	vec4 texel = textureLod(atlas, tap / size, lod);
	if (texel.a < .4) { discard; }
	ALBEDO = texel.rgb * tint;
	ROUGHNESS = 1.;
}
