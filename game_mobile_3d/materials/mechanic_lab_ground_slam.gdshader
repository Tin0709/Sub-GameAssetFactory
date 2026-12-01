shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.9, 0.79, 0.58, 1.0);
uniform float progress = 0.0;
uniform float opacity_scale = 1.0;
uniform int clip_count = 0;
uniform vec3 clip_planes[8];
uniform int support_plane_count = 0;
uniform int neighbor_count = 0;
uniform vec4 wave_to_support;
uniform vec4 neighbor_edges[8];
uniform vec4 neighbor_caps[8];
uniform int cylinder_count = 0;
uniform int blocker_count = 0;
uniform vec4 blocker_axes[24];

varying vec2 floor_position;

void vertex() {
	floor_position = VERTEX.xz;
}

void fragment() {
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
		bool supported = false;
		for (int i = 0; i < neighbor_count; i++) {
			vec4 cap = neighbor_caps[i];
			if (any(lessThan(point_on_cap, cap.xy)) || any(greaterThan(point_on_cap, cap.zw))) {
				continue;
			}
			vec4 seam = neighbor_edges[i];
			vec2 path = seam.x < 0.5 ? point_on_cap : point_on_cap.yx;
			if (abs(path.x) <= 0.00001) {
				continue;
			}
			// A supported endpoint still needs a path across the finite shared edge.
			float crossing = seam.y / path.x;
			float along = path.y * crossing;
			if (crossing >= 0.0 && crossing <= 1.0 && along >= seam.z && along <= seam.w) {
				supported = true;
				break;
			}
		}
		if (!supported) {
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
	vec2 offset = UV * 2.0 - 1.0;
	float sector = floor(atan(offset.y, offset.x) * 3.81972);
	float step_edge = mod(sector * sector + 3.0 * sector, 5.0) * 0.012;
	float radius = mix(0.20, 0.90, 1.0 - pow(1.0 - progress, 2.0));
	float distance_from_front = length(offset) - radius + step_edge;
	float front = 1.0 - smoothstep(0.023, 0.085, abs(distance_from_front));
	float skirt = 1.0 - smoothstep(0.0, 0.18, abs(distance_from_front + 0.08));
	ALBEDO = tint.rgb;
	ALPHA = max(front * 0.44, skirt * 0.20) * (1.0 - smoothstep(0.05, 1.0, progress)) * opacity_scale;
}
