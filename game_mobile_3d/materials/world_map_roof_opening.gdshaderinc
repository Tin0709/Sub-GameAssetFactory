// Use the undeformed point for group membership and the rendered pose for projection.
uniform vec4 roof_min = vec4(0.0); // cover minimum, blend
uniform vec4 roof_max = vec4(0.0); // cover maximum, standing surface Y

uniform vec4 outgoing_roof_min = vec4(0.0);
uniform vec4 outgoing_roof_max = vec4(0.0);

uniform vec4 third_roof_min = vec4(0.0);
uniform vec4 third_roof_max = vec4(0.0);
uniform vec4 fourth_roof_min = vec4(0.0);
uniform vec4 fourth_roof_max = vec4(0.0);

uniform vec4 roof_wall_widths = vec4(0.0);
uniform vec4 roof_wall_floors = vec4(0.0);
uniform vec4 roof_stairs[4];
uniform vec4 roof_walls[4]; // optional outer wall footprint per room, XZ min and max

// Four optional footprints per active floor. Empty slots do no texture reads.
uniform vec4 roof_piece_floors = vec4(0.0);
uniform vec4 roof_piece_counts = vec4(0.0);
uniform vec4 roof_pieces[16];

#ifdef COLUMN_ROOFS
uniform sampler2D roof_columns : filter_nearest, repeat_disable;
#endif

float roof_weight_at(vec3 point, vec4 low, vec4 high, int slot) {
#ifdef COLUMN_ROOFS
	if (low.w <= 0. || point.y > high.y) { return 0.; }
	// Inverted wall rectangles address a per-storey mask. Resolve inside the
	// shared fade so rapid floor changes keep the normal outgoing slots.
	vec4 tile = roof_walls[slot];
	if (tile.z < tile.x) {
		// MSAA can shade just outside a covered edge. Clamp to this
		// tile, never into another floor. Only extend above the ceiling.
		vec2 local_xz = point.xz - low.xz;
		float margin = point.y >= low.y ? .021 : 0.;
		if (any(lessThan(local_xz, vec2(-margin))) || any(greaterThanEqual(local_xz, -tile.zw + margin))) { return 0.; }
		vec2 cell = clamp(floor(local_xz), vec2(0.), -tile.zw - 1.);
		int bits = int(round(texelFetch(roof_columns, ivec2(tile.xy + cell), 0).r * 255.));
#ifdef COLUMN_VINES
		if (foliage > .75 && (bits & 64) == 0) { return 0.; }
		int code = bits & 63;
#else
		int code = bits & 127;
#endif
		return code > 0 && point.y >= roof_wall_floors[slot] + float(code - 1) ? low.w : 0.;
	}
#endif
	if (low.w <= 0.0 || any(lessThan(point.xz, low.xz)) || any(greaterThan(point, high.xyz))) {
		return 0.0;
	}
	// The outside ring follows the whole roof down to the standing surface.
	// The middle keeps furniture, steps and the original ceiling feather.
	float width = roof_wall_widths[slot];
	if (roof_piece_counts[slot] > 0.0 && point.y >= roof_piece_floors[slot]) {
		int count = int(roof_piece_counts[slot]);
		for (int i = 0; i < count; i++) {
			vec4 piece = roof_pieces[slot * 4 + i];
			if (all(greaterThanEqual(point.xz, piece.xy)) && all(lessThan(point.xz, piece.zw))) {
				return low.w;
			}
		}
	}
	if (width > 0.0 && point.y >= roof_wall_floors[slot]) {
		vec4 wall = roof_walls[slot];
		if (wall.z <= wall.x) wall = vec4(low.xz, high.xz);
		vec2 edge = min(point.xz - wall.xy, wall.zw - point.xz);
		float distance_in = min(edge.x, edge.y);
		if (distance_in >= 0.0 && distance_in < width) {
			return low.w;
		}
		vec4 stairs = roof_stairs[slot];
		if (stairs.z > stairs.x && point.y >= low.y) {
			bool step = point.y < low.y + 1.0 && all(greaterThanEqual(point.xz, stairs.xy)) && all(lessThan(point.xz, stairs.zw));
			return step ? 0.0 : low.w;
		}
	}
	return point.y < low.y ? 0.0 : low.w * smoothstep(high.w + 1.8, high.w + 2.6, point.y);
}

// One flag per occupied room slot. Keep the two contributions separate
// so a marked span and a local opening can share a doorway.
uniform vec4 whole_roof_sections = vec4(0.0);

vec2 roof_weights(vec3 point, vec3 centre, float depth) {
	vec4 hits = vec4(roof_weight_at(mix(point, centre, whole_roof_sections.x), roof_min, roof_max, 0), 0.0, 0.0, 0.0);
	if (outgoing_roof_min.w > 0.0) {
		hits.y = roof_weight_at(mix(point, centre, whole_roof_sections.y), outgoing_roof_min, outgoing_roof_max, 1);
		if (third_roof_min.w > 0.0) {
			hits.z = roof_weight_at(mix(point, centre, whole_roof_sections.z), third_roof_min, third_roof_max, 2);
			hits.w = roof_weight_at(mix(point, centre, whole_roof_sections.w), fourth_roof_min, fourth_roof_max, 3);
		}
	}
	float local = dot(hits, vec4(1.0) - whole_roof_sections);
	float section = dot(hits, whole_roof_sections);
	return min(vec2(local * smoothstep(0.0, 0.45, depth), section), vec2(1.0));
}

float roof_opening(vec3 point, vec3 normal, vec2 face_uv, float depth, float radius) {
	// The terrain side UV runs from 0 at the top to 1 at the foot.
	// Pull classification inward so edge samples cannot cut the pier
	// or leave dots along a removed beam. Leave actual UV and depth alone.
	vec3 owner = point - normal * 0.08;
	// MSAA can shade a sample just outside the edge of its owning
	// triangle. Pull tangential coordinates inward too, or a thin strip
	// of a removed wall can survive against the sky at long zoom.
	vec2 inset = (vec2(0.5) - face_uv) * 0.40;
	if (abs(normal.y) > 0.99) {
		owner.xz += normal.y > 0.0 ? inset : -inset.yx;
	} else {
		owner.xz += vec2(normal.z, -normal.x) * inset.x;
		owner.y -= inset.y;
	}
	vec2 w = roof_weights(point, owner, depth);
	return min(1.0, w.y + w.x * (1.0 - smoothstep(2.05, 3.3, radius)));
}
