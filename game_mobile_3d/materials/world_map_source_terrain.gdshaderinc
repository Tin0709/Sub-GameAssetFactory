// Optional private albedo preview. Keep the hashed base surface recipe independent.
uniform bool use_source_terrain = false;
uniform sampler2DArray source_terrain_tiles : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_clamped_grass_side = false;
uniform sampler2D source_grass_side : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D source_alternate_grass_side : source_color, filter_linear_mipmap, repeat_enable;
uniform float source_grass_atlas_blend = 0.0;
uniform float source_grass_top_atlas_blend = -1.0;
uniform vec2 source_ground_atlas_blend = vec2(0.0);
uniform float night_path_chroma = 0.0;
uniform float source_path_chroma = 0.0;
uniform float stone_twilight_color = 0.0;
uniform float stone_detail_mip = 0.0;
uniform float source_path_edge_filter = 0.0;

vec3 grade_stone_twilight(vec3 albedo) {
	if (ground_grade != 3 || stone_twilight_color <= 0.0) return albedo;
	// The verified stone atlas tile is neutral. Retain the authored texel
	// luminance and relief so the scene lights supply the cool/warm contrast.
	float reflectance = dot(albedo, vec3(0.2126, 0.7152, 0.0722));
	return mix(albedo, vec3(reflectance), stone_twilight_color);
}

vec3 grade_night_path(vec3 albedo, float top) {
	if (night_path_chroma <= 0.0 || !path_blending || use_source_terrain || top <= 0.9 || (ground_grade != 1 && ground_grade != 2)) {
		return albedo;
	}
	float warm = smoothstep(1.06, 1.35, albedo.r / max(albedo.g, 0.0001));
	float luminance = dot(albedo, vec3(0.2126, 0.7152, 0.0722));
	// Normalized linear median from the warm, horizontal Forest PIX samples.
	vec3 target = vec3(1.3236068, 0.9310745, 0.7298717) * luminance;
	return mix(albedo, target, warm * night_path_chroma);
}

vec3 source_terrain_sample(vec2 uv, float layer) {
	float grass_top = source_grass_top_atlas_blend < 0.0 ? source_grass_atlas_blend : source_grass_top_atlas_blend;
	float amount = layer == 0.0 ? grass_top :
		(layer == 3.0 ? source_ground_atlas_blend.x : (layer == 4.0 ? source_ground_atlas_blend.y : 0.0));
	float alternate_layer = layer == 0.0 ? 5.0 : layer + 3.0;
	float primary_layer = amount >= 1.0 ? alternate_layer : layer;
	bool between = amount > 0.0 && amount < 1.0;
	if (stone_detail_mip > 0.0 && layer == 4.0) {
		// Filter stone albedo in its own tile. Keep distant mip selection and
		// leave geometry coverage, grass edges, and lighting to their existing passes.
		vec2 dx = dFdx(uv);
		vec2 dy = dFdy(uv);
		float texels_per_pixel = float(textureSize(source_terrain_tiles, 0).x) * max(length(dx), length(dy));
		float scale = max(1.0, exp2(stone_detail_mip) / max(texels_per_pixel, 0.00001));
		vec3 primary = textureGrad(source_terrain_tiles, vec3(uv, primary_layer), dx * scale, dy * scale).rgb;
		if (between) {
			vec3 alternate = textureGrad(source_terrain_tiles, vec3(uv, alternate_layer), dx * scale, dy * scale).rgb;
			return mix(primary, alternate, amount);
		}
		return primary;
	}
	// At the ends of the phase curve only one layer is sampled.
	vec3 primary = texture(source_terrain_tiles, vec3(uv, primary_layer)).rgb;
	if (between) {
		vec3 alternate = texture(source_terrain_tiles, vec3(uv, alternate_layer)).rgb;
		return mix(primary, alternate, amount);
	}
	return primary;
}

vec3 grade_source_path(vec3 albedo) {
	if (source_path_chroma <= 0.0) return albedo;
	const vec3 luminance = vec3(.2126, .7152, .0722);
	vec3 target = albedo * vec3(.80, 1.0, 2.20);
	target *= dot(albedo, luminance) / max(dot(target, luminance), .000001);
	return mix(albedo, target, source_path_chroma);
}

float source_path_shade_weight(float edge_distance) {
	// Keep the correction in the path interior and ease it at the grass boundary.
	return 1.0 - .55 * (1.0 - smoothstep(.07, .52, edge_distance));
}

vec3 source_terrain_color(vec3 world, vec3 normal, out float edge_distance) {
	edge_distance = 1.0;
	// Derivatives must be taken before pixels diverge at a material or path cell.
	vec2 path_pixel = fwidth(world.xz);
	bool horizontal = abs(normal.y) > 0.9;
	vec2 uv = horizontal ? vec2(world.x, -world.z) :
		vec2(abs(normal.x) > 0.9 ? -world.z * sign(normal.x) : world.x * sign(normal.z), world.y);
	float layer = ground_grade == 3 ? 4.0 : (normal.y > 0.9 ? 3.0 : 2.0);
	if (ground_grade == 1) {
		layer = normal.y > 0.9 ? 0.0 : (horizontal ? 2.0 : 1.0);
		if (!horizontal) {
			vec2 dx = dFdx(uv);
			vec2 dy = dFdy(uv);
			if (use_clamped_grass_side) {
				// The doubled image mirrors the original tile in Y. Scale the
				// gradients with the coordinates to retain its original footprint.
				vec2 scale = vec2(1.0, 0.5);
				vec2 bounded = vec2(uv.x, fract(uv.y) * scale.y);
				vec3 side = textureGrad(source_grass_side, bounded, dx * scale, dy * scale).rgb;
				if (source_grass_atlas_blend > 0.0) {
					vec3 alternate = textureGrad(source_alternate_grass_side, bounded, dx * scale, dy * scale).rgb;
					return mix(side, alternate, source_grass_atlas_blend);
				}
				return side;
			}
			// Keep the bottom earth row out of the top grass edge.
			vec2 bounded = vec2(uv.x, clamp(fract(uv.y), 0.03125, 0.96875));
			return textureGrad(source_terrain_tiles, vec3(bounded, layer), dx, dy).rgb;
		}
	}
	vec3 base = source_terrain_sample(uv, layer);
	if (layer == 3.0) base = grade_source_path(base);
	if (!path_blending || normal.y < 0.9 || ground_grade == 3) return base;

	// Follow the existing layout's shoulder coverage with source albedo on both sides.
	vec2 grid = floor(world.xz) - path_map_origin;
	if (any(lessThan(grid, vec2(0.0))) || any(greaterThanEqual(grid, path_map_size))) return base;
	vec4 field = texture(path_surface_map, (grid + 0.5) / path_map_size);
	int mask = int(round(field.r)) & 255;
	if (mask == 0 || abs(field.g - world.y) > 0.02) return base;

	vec2 local = fract(world.xz);
	float distance_to_other = 10.0;
	const vec2 offsets[8] = vec2[8](vec2(-1,-1),vec2(0,-1),vec2(1,-1),vec2(-1,0),vec2(1,0),vec2(-1,1),vec2(0,1),vec2(1,1));
	for (int i = 0; i < 8; i++) {
		if ((mask & (1 << i)) == 0) continue;
		vec2 delta = max(abs(local - (offsets[i] + 0.5)) - 0.5, vec2(0.0));
		distance_to_other = min(distance_to_other, length(delta));
	}
	edge_distance = distance_to_other;
	float signed_distance = field.b > 1.5 ? distance_to_other : -distance_to_other;
	vec2 patch = floor(world.xz * 10.0) / 10.0;
	if (source_path_edge_filter > 0.0) {
		// Retain the authored 10 cm cells. Interpolate their sample position
		// only within the pixel footprint around each cell boundary.
		vec2 centered = world.xz * 10.0 + vec2(0.5);
		vec2 span = clamp(5.0 * path_pixel * source_path_edge_filter, vec2(0.001), vec2(0.5));
		vec2 transition = smoothstep(vec2(0.5) - span, vec2(0.5) + span, fract(centered));
		patch = (floor(centered) - 1.0 + transition) / 10.0;
	}
	float noise = edge_noise(patch * 2.8) * 0.70 + edge_noise(patch * 7.1) * 0.30;
	float dirt = smoothstep(-0.035, 0.035, signed_distance + (noise - 0.54) * 0.64);
	if (path_verge > 0.0) {
		float feather = smoothstep(-0.14, 0.15, signed_distance + (noise - 0.62) * 0.86);
		float worn_soil = 1.0 - 0.26 * (1.0 - smoothstep(0.0, 0.52, abs(signed_distance)));
		dirt = mix(dirt, feather * worn_soil, path_verge);
	}
	return mix(source_terrain_sample(uv, 0.0), grade_source_path(source_terrain_sample(uv, 3.0)), dirt);
}
