// Contact falls away on the lower blade, independently of its lighting.
float gaf_grass_root_attenuation(float height_fraction, float contact_ev) {
	return exp2(-contact_ev * (1.0 - smoothstep(0.04, 0.54, height_fraction)));
}
