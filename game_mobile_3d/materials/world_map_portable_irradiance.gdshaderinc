// RGB sky transfer from the map's optional vertex bake.
varying vec3 gaf_portable_sky_transfer;
uniform vec4 portable_terrain_sky_state = vec4(0.0); // linear ambient RGB and strength
uniform vec2 portable_wall_sky_axis = vec2(0.0); // horizontal sun direction scaled by the biome and weather

float gaf_apply_portable_sky(vec3 albedo, float metallic, vec3 wall_normal, inout float occlusion, inout float direct_affect, inout vec3 emission) {
	vec3 target = clamp(gaf_portable_sky_transfer, vec3(.52), vec3(1.0));
	vec3 transfer = mix(vec3(1.0), target, portable_terrain_sky_state.w);
	float original_neutral = min(min(transfer.r, transfer.g), transfer.b);
	if (ground_grade == 3 && abs(wall_normal.y) < .1) {
		float facing = dot(wall_normal.xz, portable_wall_sky_axis);
		if (facing > .0001) {
			// Normalize after the albedo and sky spectrum so this changes hue at the receiver.
			vec3 luma_weights = vec3(.2126, .7152, .0722) * albedo * portable_terrain_sky_state.rgb;
			vec3 tinted = transfer * vec3(1.0 + .25 * facing, 1.0, 1.0 - .32 * facing);
			float tinted_luma = dot(tinted, luma_weights);
			if (tinted_luma > .00001) {
				transfer = tinted * (dot(transfer, luma_weights) / tinted_luma);
			}
		}
	}
	float neutral = min(min(transfer.r, transfer.g), transfer.b);
	float prior_occlusion = occlusion;
	occlusion *= neutral;
	// Preserve the preexisting direct-light attenuation when ambient occlusion changes.
	direct_affect *= (1.0 - prior_occlusion) / max(1.0 - occlusion, .00001);
	emission += albedo * (1.0 - metallic) * prior_occlusion * portable_terrain_sky_state.rgb * (transfer - neutral);
	// Local bounce keeps its original visibility when only the sky hue changes.
	return prior_occlusion * original_neutral;
}
