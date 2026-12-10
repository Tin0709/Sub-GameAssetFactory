#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

uniform int clip_count = 0;
uniform vec3 clip_planes[8];
uniform int support_plane_count = 0;
uniform int neighbor_count = 0;
uniform vec4 wave_to_support;
uniform vec4 support_caps[9];
uniform int cylinder_count = 0;
uniform int blocker_count = 0;
uniform vec4 blocker_axes[24];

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

bool lab_ground_slam_covers(vec2 floor_position) {
	bool outside_support = false;
	for (int i = 0; i < clip_count; i++) {
		if (dot(floor_position, clip_planes[i].xy) + clip_planes[i].z < 0.0) {
			if (neighbor_count == 0 || i >= support_plane_count) {
				return false;
			}
			outside_support = true;
		}
	}
	if (outside_support) {
		vec2 point_on_cap = vec2(dot(floor_position, wave_to_support.xy),
				dot(floor_position, wave_to_support.zw));
		if (!has_cap_path(point_on_cap)) {
			return false;
		}
	}
	// Blocker transforms map from the centre of the wave to each unit shape.
	vec3 point = vec3(floor_position.x, 0.0, floor_position.y);
	int boxes_start = min(cylinder_count, blocker_count);
	for (int unit = 0; unit < boxes_start; unit++) {
		if (lab_unit_cylinder_occludes(vec3(0.0), point, blocker_axes[3 * unit], blocker_axes[3 * unit + 1], blocker_axes[3 * unit + 2])) {
			return false;
		}
	}
	for (int unit = boxes_start; unit < blocker_count; unit++) {
		if (lab_unit_box_occludes(vec3(0.0), point, blocker_axes[3 * unit],
				blocker_axes[3 * unit + 1], blocker_axes[3 * unit + 2])) {
			return false;
		}
	}
	return true;
}
