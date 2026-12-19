// Use the undeformed point for group membership and the rendered pose for projection.
uniform vec4 roof_min = vec4(0.0); // cover minimum, blend
uniform vec4 roof_max = vec4(0.0); // cover maximum, standing surface Y

uniform vec4 outgoing_roof_min = vec4(0.0);
uniform vec4 outgoing_roof_max = vec4(0.0);

float roof_weight_at(vec3 point, vec4 low, vec4 high) {
	return all(greaterThanEqual(point, low.xyz)) && all(lessThanEqual(point, high.xyz)) ? low.w : 0.0;
}

float roof_opening(vec3 point, float depth, float radius) {
	float weight = roof_weight_at(point, roof_min, roof_max);
	// Adjacent rooms on one floor share the ceiling above the doorway.
	// Blend before applying the feather so the shared edge stays steady.
	if (outgoing_roof_min.w > 0.0) {
		weight = min(1.0, weight + roof_weight_at(point, outgoing_roof_min, outgoing_roof_max));
	}
	if (weight <= 0.0) {
		return 0.0;
	}
	float upper = smoothstep(roof_max.w + 1.8, roof_max.w + 2.6, point.y);
	return weight * upper * (1.0 - smoothstep(2.05, 3.3, radius)) * smoothstep(0.0, 0.45, depth);
}
