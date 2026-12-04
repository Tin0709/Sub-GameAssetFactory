shader_type spatial;

uniform sampler2D source_tile : source_color, filter_nearest_mipmap, repeat_enable;
uniform bool road = false;
uniform float street_center_z = -4.0;
uniform vec4 motel_lot;
uniform bool civic_refinement = false;
uniform vec4 civic_lane;
uniform vec4 civic_turn;
uniform vec4 civic_yard;
uniform vec4 civic_court;
varying vec2 world_ground;
varying float top_facing;

float scatter(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * 0.1031);
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float patch_border(vec2 p, vec2 center, vec2 half_size, float noise) {
	vec2 edge = abs(p - center) - half_size;
	return 1.0 - step(0.0, max(edge.x, edge.y) + (noise - 0.5) * 0.16);
}

bool inside_rect(vec2 p, vec4 bounds) {
	return all(greaterThanEqual(p, bounds.xy)) && all(lessThan(p, bounds.zw));
}

float distance_to_segment(vec2 p, vec4 segment) {
	vec2 delta = segment.zw - segment.xy;
	vec2 offset = p - segment.xy;
	return length(offset - delta * clamp(dot(delta, offset) / dot(delta, delta), 0.0, 1.0));
}

vec3 civic_stone(vec2 p, float lane, bool court, bool yard, vec2 ground_dx, vec2 ground_dy) {
	// Terrain swatch is 16 by 16. One world metre repeats one source swatch.
	vec3 source = textureGrad(source_tile, p, ground_dx, ground_dy).rgb;
	vec2 cell_size = court ? vec2(11.0) : vec2(13.0, 9.0);
	vec2 pixels = p * 16.0;
	vec2 pattern = pixels;
	if (!court) {
		pattern.x += 6.0 * mod(floor(pattern.y / cell_size.y), 2.0);
	}
	vec2 slab = floor(pattern / cell_size);
	vec2 local = mod(pattern, cell_size);
	float block = scatter(slab);
	float stone_edge = min(local.x, local.y);
	vec2 pixel_width = (abs(ground_dx) + abs(ground_dy)) * 16.0;
	float antialias = max(pixel_width.x, pixel_width.y);
	float grout = 1.0 - smoothstep(0.42, max(0.65, antialias), stone_edge);
	vec2 whole = floor(local);
	float chip = step(0.72, block) * step(whole.x, 2.0) * step(whole.y, 1.0);
	float dry_scuff = (1.0 - smoothstep(1.0, 3.0, antialias))
		* step(0.82, scatter(floor((floor(pixels) + vec2(0.0, 1.0)) * 0.5)));
	vec3 pigment = mix(vec3(0.57, 0.52, 0.46), vec3(0.74, 0.68, 0.59), block);
	if (court) {
		pigment *= vec3(1.05, 0.98, 0.90);
	} else if (yard) {
		pigment *= vec3(0.81, 0.85, 0.84);
	}
	vec3 stone = source * pigment * (1.0 - 0.24 * max(grout, 0.55 * chip));
	stone += vec3(0.012, 0.010, 0.006) * dry_scuff;
	// Tumbled edge blocks follow the path from the street round the dogleg.
	float edging = smoothstep(0.74, 0.82, lane) * (1.0 - smoothstep(1.04, 1.19, lane));
	float cap_seam = 1.0 - smoothstep(0.016, 0.05, mod(p.y, 0.625));
	vec3 rim = source * vec3(0.80, 0.74, 0.63) * (1.0 - 0.16 * cap_seam);
	return mix(stone, rim, edging * (court || yard ? 0.38 : 0.83));
}

void vertex() {
	world_ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	top_facing = abs((MODEL_NORMAL_MATRIX * NORMAL).y);
}

void fragment() {
	vec3 source = texture(source_tile, UV).rgb;
	float street_edge = abs(world_ground.y - street_center_z);
	vec2 small_cells = floor(world_ground * 18.0);
	float chips = scatter(small_cells);
	float patch = scatter(floor(world_ground * 0.53));
	if (road) {
		float margin = smoothstep(3.13, 3.49, street_edge) * (1.0 - step(3.51, street_edge));
		float dry_chips = smoothstep(0.84 - patch * 0.13, 0.99, chips);
		ALBEDO = source * vec3(0.18, 0.194, 0.225) * (0.93 + patch*0.15);
		ALBEDO += dry_chips * (0.004 + 0.008 * margin) + vec3(0.022,0.018,0.010) * margin;
		if (all(greaterThan(world_ground, motel_lot.xy)) && all(lessThan(world_ground, motel_lot.zw))) {
			vec2 lot_point = floor((world_ground - motel_lot.xy) * 16.0) / 16.0;
			float repair = max(patch_border(lot_point, vec2(8.1, 8.1), vec2(1.66, 0.53), chips),
				patch_border(lot_point, vec2(21.92, 6.3), vec2(1.41, 0.46), chips));
			float parked_oil = 1.0 - smoothstep(0.60, 0.94,
				length((lot_point - vec2(21.3, 3.80)) * vec2(2.45, 1.65)) + (chips - 0.5) * 0.33);
			float verge_dist = min(lot_point.y, motel_lot.w - world_ground.y);
			float curb_dust = (1.0 - smoothstep(0.05, 0.71, verge_dist + chips * 0.32))
				* step(0.48, patch);
			ALBEDO = ALBEDO * (1.0 - 0.17 * repair - 0.31 * parked_oil)
				+ vec3(0.019, 0.014, 0.008) * curb_dust;
		}
	} else {
		vec2 tile = vec2(world_ground.x / 0.76, world_ground.y / 0.51);
		tile.x += 0.5 * mod(floor(tile.y),2.0);
		vec2 joints = min(fract(tile), 1.0 - fract(tile));
		vec2 feather = max(fwidth(tile), vec2(0.008));
		vec2 seam = smoothstep(vec2(0.014), vec2(0.014) + feather, joints);
		float grout = 1.0 - min(seam.x, seam.y);
		float slab = scatter(floor(tile));
		vec3 stone = source * mix(vec3(0.50,0.46,0.41), vec3(0.68,0.64,0.59), slab);
		float curb = 1.0 - smoothstep(0.08,0.13,abs(street_edge-3.63));
		float curb_end = min(fract(world_ground.x/0.84),1.0-fract(world_ground.x/0.84));
		vec3 rim = source * vec3(0.65,0.63,0.57) * (0.73 + 0.27*smoothstep(0.011,0.035,curb_end));
		ALBEDO = mix(stone * (1.0 - 0.32*grout*top_facing),rim,curb*top_facing);
		vec2 ground_dx = dFdx(world_ground);
		vec2 ground_dy = dFdy(world_ground);
		if (civic_refinement && top_facing > 0.9 &&
				world_ground.x >= civic_yard.x - 0.18 && world_ground.x <= civic_turn.z + 1.30 &&
				world_ground.y >= civic_turn.w - 1.24 && world_ground.y <= civic_lane.y + 0.55) {
			float lane = min(distance_to_segment(world_ground, civic_lane),
				distance_to_segment(world_ground, civic_turn));
			bool court = inside_rect(world_ground, civic_court);
			bool yard = inside_rect(world_ground, civic_yard);
			float paint = court || yard ? 1.0 : 1.0 - smoothstep(1.13, 1.34, lane);
			if (paint > 0.0) {
				ALBEDO = mix(ALBEDO, civic_stone(world_ground, lane, court, yard, ground_dx, ground_dy), paint);
			}
		}
	}
	ROUGHNESS = 0.96;
	SPECULAR = 0.16;
}
