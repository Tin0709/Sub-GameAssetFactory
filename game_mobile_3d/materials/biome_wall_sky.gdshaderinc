uniform sampler2D sky_heights : filter_linear, repeat_disable;
uniform vec4 sky_bounds = vec4(0.);
uniform vec3 wall_sky = vec3(0.);
// The second column can see daylight beyond a one-block roof lip.
// Reduce this contribution under the eave, and keep deep rooms dark.
float wall_visibility(vec3 pos, vec3 axis, vec3 sun_axis, bool wood) {
	vec2 st = pos.xz - sky_bounds.xy;
	float near_y = textureLod(sky_heights, (st + axis.xz * .6) * sky_bounds.zw, 0.).r * 255. - 15.;
	float far_y = textureLod(sky_heights, (st + axis.xz * 1.5) * sky_bounds.zw, 0.).r * 255. - 15.;
	float nearby = 1. - smoothstep(-.65, 2.6, near_y - pos.y);
	float opening = 1. - smoothstep(-.2, 3., far_y - pos.y);
	float away = 1. - smoothstep(-.32, .33, dot(axis, sun_axis));
	float sky = .41 * nearby + .59 * opening;
	// Even in deep shade the wood receives light through the canopy.
	if (wood) { sky = .50 + .50 * sky; }
	return sky * away;
}

// Preserve the darkest pixels in the texture while lifting dark wood
// more than pale trim. No contribution on black or unexposed surfaces.
vec3 wall_diffuse(vec3 color) {
	return .56 * color + .22 * sqrt(color);
}
