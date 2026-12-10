#include "res://materials/mechanic_lab_ground_slam_cover.gdshaderinc"

uniform mat4 lab_grass_slam_to_wave;
uniform vec3 lab_grass_slam_origin;
uniform vec2 lab_grass_slam_bounds;
uniform vec2 lab_grass_slam_rim = vec2(0.0);

vec3 lab_grass_slam_bend(vec3 root, float height) {
	if (lab_grass_slam_rim.y <= 0.0 || height <= 0.0) {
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
