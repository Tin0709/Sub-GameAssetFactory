uniform vec4 lab_grass_slash_window;
uniform vec2 lab_grass_slash_height;
uniform vec4 lab_grass_slash_start[49];
uniform vec4 lab_grass_slash_end[49];
uniform int lab_grass_slash_count = 0;
uniform int lab_grass_slash_quads = 0;
uniform float lab_grass_slash_feather = 0.025;
uniform float lab_grass_slash_weight = 0.0;

float lab_grass_edge(vec2 a, vec2 b, vec2 point) {
	vec2 edge = b - a;
	vec2 offset = point - a;
	return (edge.x * offset.y - edge.y * offset.x) * inversesqrt(max(dot(edge, edge), 0.000001));
}

float lab_grass_triangle_distance(vec2 a, vec2 b, vec2 c, vec2 point) {
	vec3 edges = vec3(lab_grass_edge(a, b, point), lab_grass_edge(b, c, point), lab_grass_edge(c, a, point));
	return max(min(edges.x, min(edges.y, edges.z)), -max(edges.x, max(edges.y, edges.z)));
}

float lab_grass_quad_coverage(vec4 a, vec4 b, vec2 point) {
	float feather = lab_grass_slash_feather;
	vec2 lower = min(min(a.xy, a.zw), min(b.xy, b.zw)) - vec2(feather * 2.0);
	vec2 upper = max(max(a.xy, a.zw), max(b.xy, b.zw)) + vec2(feather * 2.0);
	if (any(lessThan(point, lower)) || any(greaterThan(point, upper))) {
		return 0.0;
	}
	float edge = max(lab_grass_triangle_distance(a.xy, a.zw, b.xy, point),
			lab_grass_triangle_distance(a.xy, b.xy, b.zw, point));
	return smoothstep(-2.0 * feather, -feather, edge);
}

float lab_grass_slash_transmission(vec2 point, float world_height) {
	vec2 feather = vec2(0.08);
	if (world_height < lab_grass_slash_height.x || world_height > lab_grass_slash_height.y ||
			any(lessThan(point, lab_grass_slash_window.xy - feather)) ||
			any(greaterThan(point, lab_grass_slash_window.zw + feather))) {
		return 1.0;
	}
	float coverage = 0.0;
	for (int i = 0; i < lab_grass_slash_count; i++) {
		vec4 a = lab_grass_slash_start[i];
		vec4 b = lab_grass_slash_end[i];
		float edge;
		if (i < lab_grass_slash_quads) {
			edge = lab_grass_quad_coverage(a, b, point);
		} else {
			vec2 axis = b.xy - a.xy;
			float along = clamp(dot(point - a.xy, axis) / max(dot(axis, axis), 0.00001), 0.0, 1.0);
			vec3 center = mix(a.xyz, b.xyz, along);
			edge = 1.0 - smoothstep(max(0.0, center.z - 0.045), center.z + 0.045, distance(point, center.xy));
		}
		coverage = max(coverage, edge);
		if (coverage >= 1.0) {
			break;
		}
	}
	return 1.0 - coverage * lab_grass_slash_weight;
}
