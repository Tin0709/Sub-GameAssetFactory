#include "res://materials/mechanic_lab_ground_slam_cover.gdshaderinc"

uniform mat4 lab_grass_slam_to_wave;
uniform vec3 lab_grass_slam_origin;
uniform vec2 lab_grass_slam_bounds;
uniform vec2 lab_grass_slam_rim = vec2(0.0);

// xyz is the impact projected onto the receiving surface. w is time since impact.
uniform vec4 lab_grass_blast = vec4(0.0);

// Keep a separate snapshot while a melee wave and a rocket wake overlap.
uniform int blast_clip_count = 0;
uniform vec3 blast_clip_planes[8];
uniform int blast_support_plane_count = 0;
uniform int blast_neighbor_count = 0;
uniform vec4 blast_wave_to_support;
uniform vec4 blast_support_caps[9];
uniform int blast_cylinder_count = 0;
uniform int blast_blocker_count = 0;
uniform vec4 blast_blocker_axes[24];

vec3 lab_grass_blast_bend(vec3 root, vec3 rest, float height) {
	vec2 offset = root.xz - lab_grass_blast.xz;
	float r2 = dot(offset, offset);
	if (height <= 0.0 || r2 >= 9.0 || abs(root.y - lab_grass_blast.y) > 0.09) {
		return vec3(0.0);
	}
	if ((blast_clip_count > 0 || blast_blocker_count > 0)
			&& !lab_wave_covers(offset, blast_clip_count, blast_clip_planes, blast_support_plane_count,
				blast_neighbor_count, blast_wave_to_support, blast_support_caps, blast_cylinder_count,
				blast_blocker_count, blast_blocker_axes)) {
		return vec3(0.0);
	}
	float r = sqrt(r2);
	float front = 0.22 + 2.47 * (1.0 - pow(1.0 - min(lab_grass_blast.w / 0.32, 1.0), 2.0));
	float wake = smoothstep(-0.35, 0.14, front - r);
	float recovery = 1.0 - smoothstep(0.65, 1.6, lab_grass_blast.w);
	vec2 dir = offset / max(r, 0.28);
	vec3 bend = vec3(dir.x * 0.72, -0.84, dir.y * 0.72) * height * wake * recovery;
	// Even a blade rooted on the near side can reach through a narrow wall.
	// Test its maximum deflection so recovery cannot snap the tip sideways.
	if (blast_blocker_count > 0) {
		vec2 end = rest.xz - lab_grass_blast.xz + dir * ((rest.y - root.y) * 0.72 + 0.12);
		if (!lab_wave_covers(end, blast_clip_count, blast_clip_planes, blast_support_plane_count,
				blast_neighbor_count, blast_wave_to_support, blast_support_caps, blast_cylinder_count,
				blast_blocker_count, blast_blocker_axes)) {
			return vec3(0.0);
		}
	}
	return bend;
}

vec3 lab_grass_slam_bend(vec3 root, float height) {
	if (height <= 0.0) {
		return vec3(0.0);
	}
	vec3 wave = (lab_grass_slam_to_wave * vec4(root, 1.0)).xyz;
	float distance_to_ground = abs(wave.y + lab_grass_slam_bounds.y);
	float range_to_root = length(wave.xz);
	float distance_from_rim = range_to_root - lab_grass_slam_rim.x;
	if (distance_to_ground >= 0.09 || range_to_root >= lab_grass_slam_bounds.x
			|| distance_from_rim <= -0.82 || distance_from_rim >= 0.78 || !lab_ground_slam_covers(wave.xz)) {
		return vec3(0.0);
	}
	float leading = 1.0 - smoothstep(0.17, 0.78, distance_from_rim);
	float wake = smoothstep(-0.82, -0.20, distance_from_rim);
	float contact = 1.0 - smoothstep(0.045, 0.09, distance_to_ground);
	float edge = 1.0 - smoothstep(lab_grass_slam_bounds.x - 0.08, lab_grass_slam_bounds.x, range_to_root);
	float bend = height * leading * wake * contact * edge * lab_grass_slam_rim.y;
	vec2 away = root.xz - lab_grass_slam_origin.xz;
	vec2 heading = away / max(length(away), 0.28);
	return vec3(heading.x * 0.72, -0.91, heading.y * 0.72) * bend;
}
