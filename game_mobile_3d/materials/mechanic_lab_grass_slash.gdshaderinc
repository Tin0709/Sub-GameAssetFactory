uniform vec4 lab_grass_slash_window;
uniform vec4 lab_grass_slash_start[24];
uniform vec4 lab_grass_slash_end[24];
uniform int lab_grass_slash_count = 0;
uniform float lab_grass_slash_weight = 0.0;

float lab_grass_slash_transmission(vec3 point) {
	vec2 feather = vec2(0.08);
	if (any(lessThan(point.xy, lab_grass_slash_window.xy - feather)) ||
			any(greaterThan(point.xy, lab_grass_slash_window.zw + feather))) {
		return 1.0;
	}
	float coverage = 0.0;
	for (int i = 0; i < lab_grass_slash_count; i++) {
		vec4 a = lab_grass_slash_start[i];
		vec4 b = lab_grass_slash_end[i];
		vec2 vector = b.xy - a.xy;
		float along = clamp(dot(point.xy - a.xy, vector) / max(dot(vector, vector), 0.00001), 0.0, 1.0);
		vec4 center = mix(a, b, along);
		// Keep the slash legible against nearby overlapping leaves on both sides
		// of the ribbon. The solid terrain and actors still depth-test the effect.
		float relative_depth = point.z - center.z;
		float depth = smoothstep(-2.25, -2.05, relative_depth) *
			(1.0 - smoothstep(2.70, 2.95, relative_depth));
		float edge = 1.0 - smoothstep(max(0.0, center.w - 0.045), center.w + 0.045, distance(point.xy, center.xy));
		coverage = max(coverage, edge * depth);
		if (coverage >= 1.0) {
			break;
		}
	}
	return 1.0 - coverage * lab_grass_slash_weight;
}
