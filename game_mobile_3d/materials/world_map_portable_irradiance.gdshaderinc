// RGB sky transfer from the map's optional vertex bake.
varying vec3 gaf_portable_sky_transfer;
uniform vec4 portable_terrain_sky_state = vec4(0.0); // linear ambient RGB and strength

void gaf_apply_portable_sky(vec3 albedo, float metallic, inout float occlusion, inout float direct_affect, inout vec3 emission) {
	vec3 target = clamp(gaf_portable_sky_transfer, vec3(.52), vec3(1.0));
	vec3 transfer = mix(vec3(1.0), target, portable_terrain_sky_state.w);
	float neutral = min(min(transfer.r, transfer.g), transfer.b);
	float prior_occlusion = occlusion;
	occlusion *= neutral;
	// Preserve the preexisting direct-light attenuation when ambient occlusion changes.
	direct_affect *= (1.0 - prior_occlusion) / max(1.0 - occlusion, .00001);
	emission += albedo * (1.0 - metallic) * prior_occlusion * portable_terrain_sky_state.rgb * (transfer - neutral);
}
