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

// One flag per occupied room slot. Keep the two contributions separate
// so a marked span and a local opening can share a doorway.
uniform vec4 whole_roof_sections = vec4(0.0);

vec2 roof_weights(vec3 point, vec3 centre, float depth) {
	vec4 hits = vec4(roof_weight_at(mix(point, centre, whole_roof_sections.x), roof_min, roof_max), 0.0, 0.0, 0.0);
	if (outgoing_roof_min.w > 0.0) {
		hits.y = roof_weight_at(mix(point, centre, whole_roof_sections.y), outgoing_roof_min, outgoing_roof_max);
		if (third_roof_min.w > 0.0) {
			hits.z = roof_weight_at(mix(point, centre, whole_roof_sections.z), third_roof_min, third_roof_max);
			hits.w = roof_weight_at(mix(point, centre, whole_roof_sections.w), fourth_roof_min, fourth_roof_max);
		}
	}
	float local = dot(hits, vec4(1.0) - whole_roof_sections);
	float section = dot(hits, whole_roof_sections);
	return min(vec2(local * smoothstep(0.0, 0.45, depth), section), vec2(1.0));
}

float roof_opening(vec3 point, vec3 normal, float face_v, float depth, float radius) {
	// The terrain side UV runs from 0 at the top to 1 at the foot.
	// Pull classification inward so edge samples cannot cut the pier
	// or leave dots along a removed beam. Leave actual UV and depth alone.
	vec3 owner = point - normal * 0.08;
	owner.y += (1.0 - abs(normal.y)) * (face_v - 0.5) * 0.24;
	vec2 w = roof_weights(point, owner, depth);
	return min(1.0, w.y + w.x * (1.0 - smoothstep(2.05, 3.3, radius)));
}
