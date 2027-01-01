uniform float cp16_sun = 0.;
uniform sampler2D cp16_openings : filter_nearest, repeat_enable;

// All tiers of one tree share one sun-plane lookup. The local direction
// is independent of both camera origin and directional cascade position.
bool cp16_light_gap(vec3 site_world, vec3 root, mat3 shadow_view) {
	vec2 relative = (shadow_view * (site_world - root)).xy;
	vec2 phase = fract(root.xz * vec2(.1531,.2713));
	float light = textureLod(cp16_openings,relative/16. + phase,0.).r;
	return light > 1. - .64 * cp16_sun;
}
