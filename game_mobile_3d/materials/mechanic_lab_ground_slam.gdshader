shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

uniform vec4 tint : source_color = vec4(0.9, 0.79, 0.58, 1.0);
uniform float progress = 0.0;
uniform float opacity_scale = 1.0;
uniform int clip_count = 0;
uniform vec3 clip_planes[8];
uniform int support_plane_count = 0;
uniform int neighbor_plane_count = 0;
uniform vec3 neighbor_planes[4];
uniform vec3 neighbor_edge;
uniform vec4 neighbor_span;
uniform int cylinder_count = 0;
uniform int blocker_count = 0;
uniform vec4 blocker_axes[24];

varying vec2 floor_position;

void vertex() {
	floor_position = VERTEX.xz;
}

bool cylinder_occludes(vec3 point, vec4 x, vec4 y, vec4 z) {
	vec3 start = vec3(x.w, y.w, z.w);
	vec3 travel = vec3(dot(point, x.xyz), dot(point, y.xyz), dot(point, z.xyz));
	float entry = 0.0;
	float exit = 1.0;
	// The segment must pass within the caps before its radial distance counts.
	if (abs(travel.y) > 0.000001) {
		vec2 caps = (vec2(-1.0, 1.0) - start.y) / travel.y;
		entry = max(entry, min(caps.x, caps.y));
		exit = min(exit, max(caps.x, caps.y));
		if (entry > exit) {
			return false;
		}
	} else if (abs(start.y) > 1.0) {
		return false;
	}
	float closest = clamp(-dot(start.xz, travel.xz) / max(dot(travel.xz, travel.xz), 0.00000001), entry, exit);
	vec2 radial = start.xz + closest * travel.xz;
	return dot(radial, radial) <= 1.0;
}

void fragment() {
	bool outside_support = false;
	for (int i = 0; i < clip_count; i++) {
		if (dot(floor_position, clip_planes[i].xy) + clip_planes[i].z < 0.0) {
			if (neighbor_plane_count == 0 || i >= support_plane_count) {
				discard;
			}
			outside_support = true;
		}
	}
	if (outside_support) {
		for (int i = 0; i < neighbor_plane_count; i++) {
			if (dot(floor_position, neighbor_planes[i].xy) + neighbor_planes[i].z < 0.0) {
				discard;
			}
		}
		// Extend onto the next cap only when this ray crosses their shared edge.
		float across = dot(floor_position, neighbor_edge.xy);
		if (abs(across) <= 0.00001) {
			discard;
		}
		float crossing = -neighbor_edge.z / across;
		float along = dot(floor_position, neighbor_span.xy) * crossing;
		if (crossing < 0.0 || crossing > 1.0 || along < neighbor_span.z || along > neighbor_span.w) {
			discard;
		}
	}
	// Blocker transforms map from the centre of the wave to each unit shape.
	vec3 point = vec3(floor_position.x, 0.0, floor_position.y);
	int boxes_start = min(cylinder_count, blocker_count);
	for (int unit = 0; unit < boxes_start; unit++) {
		if (cylinder_occludes(point, blocker_axes[3 * unit], blocker_axes[3 * unit + 1], blocker_axes[3 * unit + 2])) {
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
