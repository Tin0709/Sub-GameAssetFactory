// Diffuse return for the portable actor when dynamic lamps are outside the budget.
uniform vec3 portable_night_return = vec3(0.0);

vec3 gaf_actor_night_return(vec3 albedo, float metal, float up) {
	// Keep top faces and polished metal cool.
	float ground = 1.0 - 0.72 * max(up, 0.0);
	return albedo * (1.0 - metal) * portable_night_return * ground;
}
