// Both the WorldMap field and EVG1 supply eight coplanar neighbours,
// ordered NW, N, NE, W, E, SW, S, SE. Distance is in world blocks.
float gaf_trail_edge(int mask, bool is_soil, vec2 ground_xz, vec2 path_pixel,
		float edge_filter, float rim, float radius, out float edge_distance) {
	vec2 local = fract(ground_xz);
	float distance_to_other = 10.0;
	const vec2 offsets[8] = vec2[8](vec2(-1,-1),vec2(0,-1),vec2(1,-1),vec2(-1,0),vec2(1,0),vec2(-1,1),vec2(0,1),vec2(1,1));
	for (int i = 0; i < 8; i++) {
		if ((mask & (1 << i)) == 0) continue;
		vec2 delta = max(abs(local - (offsets[i] + 0.5)) - 0.5, vec2(0.0));
		distance_to_other = min(distance_to_other, length(delta));
	}
	if (radius > 0.) {
		// Round only the corner whose two sides and diagonal agree.
		// The diagonally opposing cell follows the outside of the same arc.
		vec2 near_edge = min(local, 1. - local);
		int x_bit = local.x < .5 ? 8 : 16;
		int z_bit = local.y < .5 ? 2 : 64;
		int corner = local.x < .5 ? z_bit >> 1 : z_bit << 1;
		int sides = x_bit | z_bit;
		int adjacent = mask & sides;
		bool diagonal = (mask & corner) != 0;
		if (diagonal && adjacent == sides) {
			distance_to_other = radius - length(max(vec2(radius) - near_edge, vec2(0.)));
		} else if ((diagonal && adjacent == 0) || (!diagonal && (adjacent == x_bit || adjacent == z_bit))) {
			// There are three cells outside a convex turn. In an edge
			// neighbour the arc centre lies across just one of its axes.
			vec2 sign_axis = adjacent == 0 ? vec2(1.) : (adjacent == x_bit ? vec2(1., -1.) : vec2(-1., 1.));
			float outer = length(max(radius + sign_axis * near_edge, vec2(0.))) - radius;
			vec2 fade = smoothstep(vec2(.10), vec2(.50), near_edge) * max(sign_axis, vec2(0.));
			distance_to_other = mix(outer, distance_to_other, max(fade.x, fade.y));
		}
	}
	edge_distance = distance_to_other;
	float signed_distance = is_soil ? distance_to_other : -distance_to_other;
	vec2 patch = floor(ground_xz * 10.0) / 10.0;
	if (edge_filter > 0.0) {
		// Retain the authored 10 cm cells. Interpolate their sample position
		// only within the pixel footprint around each cell boundary.
		vec2 centered = ground_xz * 10.0 + vec2(0.5);
		vec2 span = clamp(5.0 * path_pixel * edge_filter, vec2(0.001), vec2(0.5));
		vec2 transition = smoothstep(vec2(0.5) - span, vec2(0.5) + span, fract(centered));
		patch = (floor(centered) - 1.0 + transition) / 10.0;
	}
	float noise = edge_noise(patch * 2.8) * 0.70 + edge_noise(patch * 7.1) * 0.30;
	float dirt = smoothstep(-0.035, 0.035, signed_distance + (noise - 0.54) * 0.64);
	if (rim > 0.0) {
		float feather = smoothstep(-0.14, 0.15, signed_distance + (noise - 0.62) * 0.86);
		float worn_soil = 1.0 - 0.26 * (1.0 - smoothstep(0.0, 0.52, abs(signed_distance)));
		dirt = mix(dirt, feather * worn_soil, rim);
	}
	return dirt;
}
