// Use the undeformed point for group membership and the rendered pose for projection.
uniform vec4 roof_min = vec4(0.0); // cover minimum, blend
uniform vec4 roof_max = vec4(0.0); // cover maximum, standing surface Y

uniform vec4 outgoing_roof_min = vec4(0.0);
uniform vec4 outgoing_roof_max = vec4(0.0);

uniform vec4 third_roof_min = vec4(0.0);
uniform vec4 third_roof_max = vec4(0.0);
uniform vec4 fourth_roof_min = vec4(0.0);
uniform vec4 fourth_roof_max = vec4(0.0);

float roof_weight_at(vec3 point, vec4 low, vec4 high) {
	if (low.w <= 0.0 || any(lessThan(point, low.xyz)) || any(greaterThan(point, high.xyz))) {
		return 0.0;
	}
	return low.w * smoothstep(high.w + 1.8, high.w + 2.6, point.y);
}

float roof_strength(vec3 point, float depth) {
	float weight = roof_weight_at(point, roof_min, roof_max);
	// Each floor protects its own landing. Shared ceilings stay open in both.
	if (outgoing_roof_min.w > 0.0) {
		weight += roof_weight_at(point, outgoing_roof_min, outgoing_roof_max);
		if (third_roof_min.w > 0.0) {
			weight += roof_weight_at(point, third_roof_min, third_roof_max);
			weight += roof_weight_at(point, fourth_roof_min, fourth_roof_max);
		}
		weight = min(1.0, weight);
	}
	if (weight <= 0.0) {
		return 0.0;
	}
	return weight * smoothstep(0.0, 0.45, depth);
}

float roof_opening(vec3 point, float depth, float radius) {
	return roof_strength(point, depth) * (1.0 - smoothstep(2.05, 3.3, radius));
}
