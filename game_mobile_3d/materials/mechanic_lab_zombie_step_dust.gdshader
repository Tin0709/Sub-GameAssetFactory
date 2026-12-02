shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

uniform sampler2D smoke_mask : filter_nearest, repeat_disable;
uniform vec4 dust_tint : source_color;
uniform vec4 dirt_tint : source_color;
uniform vec4 stone_tint : source_color;
uniform float alpha_curve[54];
uniform float alpha_duration;
uniform float camera_range_squared;
uniform float source_step_seconds;
uniform bool crop_smoke_atlas = false;
uniform vec4 cell_bounds[32];
// Integer physics tick modulo 2048, interpolation offset in ticks, seconds per tick.
uniform vec3 contact_clock;
uniform int wall_count = 0;
uniform vec3 wall_centers[2];
uniform vec3 wall_extents[2];

varying flat vec3 sprite_data;
varying flat vec3 sprite_tint;
varying flat vec3 puff_origin;
varying flat int nearby_walls;
varying vec3 world_point;

void vertex() {
	// Cell and surface share one attribute. Other values are tick, lifetime and drag.
	float cell = mod(INSTANCE_CUSTOM.x, 32.0);
	int surface = int(INSTANCE_CUSTOM.x / 32.0);
	sprite_tint = surface == 2 ? stone_tint.rgb : (surface == 1 ? dirt_tint.rgb : dust_tint.rgb);
	float lifetime = INSTANCE_CUSTOM.z;
	float drag = INSTANCE_CUSTOM.w;
	float age = max(mod(contact_clock.x - INSTANCE_CUSTOM.y, 2048.0) + contact_clock.y, 0.0) * contact_clock.z;
	// Match the player's semi-implicit velocity solve and tick interpolation.
	float tick = floor(age / source_step_seconds);
	float divisor = 1.0 + drag * source_step_seconds;
	float decay = pow(divisor, -tick);
	float inv_drag = 1.0 / drag;
	float travel = (1.0 - decay) * inv_drag + (age - tick * source_step_seconds) * decay / divisor;
	float lift = (age - travel) * inv_drag;
	vec4 origin = MODEL_MATRIX[3] + MODEL_MATRIX[1] * lift;
	puff_origin = MODEL_MATRIX[3].xyz;
	nearby_walls = 0;
	// Enclose the corners of a one-metre billboard at any camera angle.
	vec3 reach = vec3(0.71) + abs(origin.xyz - puff_origin);
	for (int wall = 0; wall < wall_count; wall++) {
		if (all(lessThanEqual(abs(puff_origin - wall_centers[wall]), wall_extents[wall] + reach))) {
			nearby_walls |= 1 << wall;
		}
	}
	vec3 to_camera = origin.xyz - CAMERA_POSITION_WORLD;
	if (dot(to_camera, to_camera) > camera_range_squared) {
		// Cull the rendered puff without discarding its remaining lifetime.
		POSITION = vec4(2.0, 2.0, 0.0, 1.0);
	} else {
		vec3 sprite_vertex = VERTEX;
		if (crop_smoke_atlas) {
			vec4 bounds = cell_bounds[int(cell)];
			vec2 center = (bounds.xy + bounds.zw) * 0.5 - vec2(0.5);
			sprite_vertex.xy = VERTEX.xy * (bounds.zw - bounds.xy) + vec2(center.x, -center.y);
			UV = mix(bounds.xy, bounds.zw, UV);
		}
		vec4 vertex_world = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],
			INV_VIEW_MATRIX[2], origin) * vec4(sprite_vertex, 1.0);
		world_point = vertex_world.xyz;
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vertex_world;
	}
	float cursor = clamp(age / (lifetime * alpha_duration), 0.0, 1.0) * 53.0;
	int sample = int(cursor);
	float opacity = mix(alpha_curve[sample], alpha_curve[min(sample + 1, 53)], fract(cursor));
	sprite_data = vec3(mod(cell, 8.0), floor(cell / 8.0), opacity);
}

void fragment() {
	vec2 uv = (UV + sprite_data.xy) / vec2(8.0, 4.0);
	float opacity = texture(smoke_mask, uv).a * sprite_data.z;
	if (nearby_walls != 0 && opacity > 0.0) {
		for (int wall = 0; wall < wall_count; wall++) {
			if ((nearby_walls & (1 << wall)) != 0 &&
					lab_box_occludes_segment(puff_origin - wall_centers[wall],
						world_point - puff_origin, wall_extents[wall])) {
				discard;
			}
		}
	}
	ALBEDO = sprite_tint;
	ALPHA = opacity;
}
