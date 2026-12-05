shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://materials/mechanic_lab_neon_palette.gdshaderinc"

#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.9, 0.79, 0.58, 1.0);
uniform float progress = 0.0;
uniform float opacity_scale = 1.0;
uniform bool neon = false;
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

bool crosses_cap_edge(vec4 cap, vec4 next_cap, vec2 point) {
	const float epsilon = 0.00001;
	for (int axis = 0; axis < 2; axis++) {
		float distance = point[axis];
		if (abs(distance) <= epsilon) {
			continue;
		}
		float edge = distance > 0.0 ? cap[axis + 2] : cap[axis];
		float entry = distance > 0.0 ? next_cap[axis] : next_cap[axis + 2];
		if (abs(edge - entry) > epsilon) {
			continue;
		}
		int along = 1 - axis;
		float low = max(cap[along], next_cap[along]);
		float high = min(cap[along + 2], next_cap[along + 2]);
		float fraction = edge / distance;
		float crossing = point[along] * fraction;
		if (high - low > epsilon && fraction >= 0.0 && fraction <= 1.0 && crossing >= low && crossing <= high) {
			return true;
		}
	}
	return false;
}

bool has_cap_path(vec2 point) {
	int targets = 0;
	for (int i = 1; i <= neighbor_count; i++) {
		vec4 cap = support_caps[i];
		if (all(greaterThanEqual(point, cap.xy)) && all(lessThanEqual(point, cap.zw))) {
			if (crosses_cap_edge(support_caps[0], cap, point)) {
				return true;
			}
			targets |= 1 << i;
		}
	}
	if (targets == 0 || neighbor_count < 2) {
		return false;
	}
	// A level cap can receive the wave only along a continuous radial path.
	// Visit each cap once, following only the shared edges crossed by this ray.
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
			if (!crosses_cap_edge(support_caps[current], cap, point)) {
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

void fragment() {
	vec2 offset = UV * 2.0 - 1.0;
	if (neon && dot(offset, offset) > 1.0) {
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
	float sector = floor(atan(offset.y, offset.x) * 3.81972);
	float step_edge = mod(sector * sector + 3.0 * sector, 5.0) * 0.012;
	float radius = mix(0.20, 0.90, 1.0 - pow(1.0 - progress, 2.0));
	float distance_from_front = length(offset) - radius + step_edge;
	float front = 1.0 - smoothstep(0.023, 0.085, abs(distance_from_front));
	float skirt = 1.0 - smoothstep(0.0, 0.18, abs(distance_from_front + 0.08));
	ALBEDO = tint.rgb;
	float strength = max(front * 0.44, skirt * 0.20);
	if (neon) {
		float core = 1.0 - smoothstep(0.020, 0.047, abs(distance_from_front));
		float echo = 1.0 - smoothstep(0.018, 0.075, abs(distance_from_front + 0.21));
		// Keep the moving rim continuous. Break only the trailing energy into facets.
		float echo_gaps = mix(0.24, 1.0, step(1.0, mod(sector + 12.0, 3.0)));
		float hue = clamp(front * 0.86 + core * 0.14, 0.0, 1.0);
		vec3 rim = lab_neon_hue(neon_palette, hue);
		// The leading rim keeps the weapon colour. The wake takes its tint
		// from the surface sampled at the instant of impact.
		float surface_weight = smoothstep(0.055, 0.135, -distance_from_front);
		vec3 wake = mix(rim, tint.rgb * 1.35, surface_weight);
		ALBEDO = mix(wake, vec3(2.42, 2.36, 2.23), core * 0.72);
		strength = clamp(max(front * 0.64, echo * echo_gaps * 0.56) + skirt * 0.18 + core * 0.36, 0.0, 1.0);
	}
	ALPHA = strength * (1.0 - smoothstep(0.05, 1.0, progress)) * opacity_scale;
}
