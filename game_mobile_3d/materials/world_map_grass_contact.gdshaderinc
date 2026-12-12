uniform vec3 grass_blade_gain = vec3(1.0);

// Keep the ground attachment intact and let the blade pick up the biome palette.
vec3 gaf_grass_blade_color(float height_fraction) {
	return mix(vec3(1.0), grass_blade_gain, smoothstep(0.02, 0.38, height_fraction));
}

// Contact falls away on the lower blade, independently of its lighting.
float gaf_grass_root_attenuation(float height_fraction, float contact_ev) {
	return exp2(-contact_ev * (1.0 - smoothstep(0.04, 0.54, height_fraction)));
}
