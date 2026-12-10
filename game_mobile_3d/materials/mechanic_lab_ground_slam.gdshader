shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://materials/mechanic_lab_neon_palette.gdshaderinc"

#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.9, 0.79, 0.58, 1.0);
uniform float progress = 0.0;
uniform float opacity_scale = 1.0;
uniform bool neon = false;
uniform bool aerial = false;
uniform vec2 original_aerial_radius_range = vec2(1.0);
uniform bool stone_receiver = false;
uniform int neon_palette = 0;
uniform int clip_count = 0;
uniform vec3 clip_planes[8];
uniform int support_plane_count = 0;
uniform int neighbor_count = 0;
uniform vec4 wave_to_support;
uniform vec4 support_caps[9];
uniform int cylinder_count = 0;
uniform int blocker_count = 0;
uniform vec4 blocker_axes[24];

varying vec2 floor_position;

void vertex() {
	floor_position = VERTEX.xz;
}

bool crosses_shared_cap(vec4 cap, vec4 next_cap, vec2 point) {
	const float epsilon = 0.00001;
	vec2 lower = max(cap.xy, next_cap.xy);
	vec2 upper = min(cap.zw, next_cap.zw);
	vec2 overlap = upper - lower;
	if (min(overlap.x, overlap.y) < -epsilon || max(overlap.x, overlap.y) <= epsilon) {
		return false;
	}
	upper = max(upper, lower);
	float entry = 0.0;
	float exit = 1.0;
	for (int axis = 0; axis < 2; axis++) {
		float distance = point[axis];
		if (abs(distance) <= epsilon) {
			if (lower[axis] > 0.0 || upper[axis] < 0.0) {
				return false;
			}
			continue;
		}
		float first = lower[axis] / distance;
		float last = upper[axis] / distance;
		entry = max(entry, min(first, last));
		exit = min(exit, max(first, last));
	}
	return entry <= exit;
}

bool has_cap_path(vec2 point) {
	int targets = 0;
	for (int i = 1; i <= neighbor_count; i++) {
		vec4 cap = support_caps[i];
		if (all(greaterThanEqual(point, cap.xy)) && all(lessThanEqual(point, cap.zw))) {
			if (crosses_shared_cap(support_caps[0], cap, point)) {
				return true;
			}
			targets |= 1 << i;
		}
	}
	if (targets == 0 || neighbor_count < 2) {
		return false;
	}
	// A level cap can receive the wave only along a continuous radial path.
	// Visit each cap once, following only shared footprints crossed by this ray.
	int pending = 1;
	int reached = 1;
	for (int pass = 0; pass < neighbor_count && pending != 0; pass++) {
		int current = 0;
		while ((pending & (1 << current)) == 0) {
			current++;
		}
		pending &= ~(1 << current);
		for (int i = 1; i <= neighbor_count; i++) {
			int bit = 1 << i;
			if ((reached & bit) != 0) {
				continue;
			}
			vec4 cap = support_caps[i];
			if (!crosses_shared_cap(support_caps[current], cap, point)) {
				continue;
			}
			if ((targets & bit) != 0) {
				return true;
			}
			reached |= bit;
			pending |= bit;
		}
	}
	return false;
}

vec4 ring_profile_area(vec4 distance_from_band, vec4 solid_width, vec4 fade_width) {
	vec4 distance_from_center = abs(distance_from_band);
	vec4 t = clamp((distance_from_center - solid_width) / fade_width, 0.0, 1.0);
	// Integral of the solid core followed by 1 - smoothstep through the fade.
	return sign(distance_from_band) * (min(distance_from_center, solid_width)
			+ fade_width * (t - t * t * t * (1.0 - 0.5 * t)));
}

void fragment() {
	float radius_ratio = mix(original_aerial_radius_range.x, original_aerial_radius_range.y,
			smoothstep(0.12, 0.50, progress));
	float radial_distance = length(UV * 2.0 - 1.0) / radius_ratio;
	// Measure one render pixel before the terrain tests diverge between fragments.
	float pixel_width = max(length(vec2(dFdx(radial_distance), dFdy(radial_distance))), 0.0001);
	float small_neon_rim = 0.0;
	if (aerial && neon) {
		// The orthographic footprint is constant across the plane. Keep the
		// radial derivative for antialiasing so it cannot skew the expansion.
		vec2 ground_dx = dFdx(UV * 2.0);
		vec2 ground_dy = dFdy(UV * 2.0);
		float footprint = sqrt(max(dot(ground_dx, ground_dx), dot(ground_dy, ground_dy)));
		small_neon_rim = smoothstep(0.065, 0.12, footprint);
	}
	float expansion_exponent = aerial && !neon ? 3.45 : mix(2.0, 2.72, small_neon_rim);
	float radius = mix(0.20, 0.90, 1.0 - pow(1.0 - progress, expansion_exponent));
	float distance_from_front = radial_distance - radius;
	float half_pixel = 0.5 * pixel_width;
	if (distance_from_front > 0.10 + half_pixel) {
		discard;
	}
	bool outside_support = false;
	for (int i = 0; i < clip_count; i++) {
		if (dot(floor_position, clip_planes[i].xy) + clip_planes[i].z < 0.0) {
			if (neighbor_count == 0 || i >= support_plane_count) {
				discard;
			}
			outside_support = true;
		}
	}
	if (outside_support) {
		vec2 point_on_cap = vec2(dot(floor_position, wave_to_support.xy),
				dot(floor_position, wave_to_support.zw));
		if (!has_cap_path(point_on_cap)) {
			discard;
		}
	}
	// Blocker transforms map from the centre of the wave to each unit shape.
	vec3 point = vec3(floor_position.x, 0.0, floor_position.y);
	int boxes_start = min(cylinder_count, blocker_count);
	for (int unit = 0; unit < boxes_start; unit++) {
		if (lab_unit_cylinder_occludes(vec3(0.0), point, blocker_axes[3 * unit], blocker_axes[3 * unit + 1], blocker_axes[3 * unit + 2])) {
			discard;
		}
	}
	for (int unit = boxes_start; unit < blocker_count; unit++) {
		if (lab_unit_box_occludes(vec3(0.0), point, blocker_axes[3 * unit],
				blocker_axes[3 * unit + 1], blocker_axes[3 * unit + 2])) {
			discard;
		}
	}
	// Average each band across the pixel so a narrow rim keeps its coverage at far zoom.
	// When Original's rim is less than a render pixel thick, widen it inward
	// so its leading edge and terrain clipping still follow the authored radius.
	const float thin_rim_threshold = 0.065;
	float extra_width = neon ? 0.0 : clamp(pixel_width - thin_rim_threshold, 0.0, min(0.16, radius * 0.5));
	vec4 band_distances = vec4(distance_from_front) + vec4(0.0, 0.08, 0.0, 0.21);
	band_distances.x += extra_width * 0.5;
	vec4 solid_width = vec4(0.023 + extra_width * 0.5, 0.0, 0.020, 0.018);
	const vec4 fade_width = vec4(0.062, 0.18, 0.027, 0.057);
	vec4 bands = clamp((ring_profile_area(band_distances + half_pixel, solid_width, fade_width)
			- ring_profile_area(band_distances - half_pixel, solid_width, fade_width)) / pixel_width, 0.0, 1.0);
	float front = bands.x;
	float skirt = bands.y;
	float fade_start = 0.05;
	float strength;
	if (neon) {
		fade_start = mix(fade_start, 0.31, small_neon_rim);
		float core = bands.z;
		float echo = bands.w;
		float hue = clamp(front * 0.86 + core * 0.14, 0.0, 1.0);
		vec3 rim = lab_neon_hue(neon_palette, hue);
		// The leading rim keeps the weapon colour. The wake takes its tint
		// from the surface sampled at the instant of impact.
		float surface_weight = smoothstep(0.055, 0.135, -distance_from_front);
		vec3 wake = mix(rim, tint.rgb * 1.35, surface_weight);
		ALBEDO = mix(wake, vec3(2.42, 2.36, 2.23), core * 0.72);
		strength = clamp(max(front * 0.64, echo * 0.56) + skirt * 0.18 + core * 0.36, 0.0, 1.0);
	} else {
		float thin_rim = smoothstep(thin_rim_threshold, 0.18, pixel_width);
		if (aerial) {
			// Keep the rim visible through the late expansion when it covers few render pixels.
			float visibility = smoothstep(0.045, 0.115, pixel_width);
			// A neutral dust tint has little contrast against the stone cap.
			float rim_tint = max(visibility * 0.72, stone_receiver ? 0.65 : 0.0);
			// Keep the warm edge legible when a render pixel only partly covers it.
			float rim_coverage = front * (1.0 + visibility * (1.0 - front));
			vec3 rim_color = mix(vec3(1.45, 1.23, 0.87), vec3(1.98, 1.65, 1.16), visibility);
			ALBEDO = mix(tint.rgb, rim_color, rim_tint * rim_coverage);
			fade_start = mix(fade_start, 0.33, visibility);
		} else {
			ALBEDO = mix(tint.rgb, vec3(0.97, 0.91, 0.77), thin_rim * 0.55 * front);
		}
		strength = max(front * mix(0.44, 0.66, thin_rim), skirt * 0.20);
	}
	ALPHA = strength * (1.0 - smoothstep(fade_start, 1.0, progress)) * opacity_scale;
}
