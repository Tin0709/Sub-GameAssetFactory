shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://materials/mechanic_lab_neon_palette.gdshaderinc"
#include "res://materials/mechanic_lab_spark_fan.gdshaderinc"

#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

uniform sampler2D streak_mask : filter_nearest, repeat_disable;
uniform float opacity_scale = 1.0;
uniform bool neon = false;
uniform int wall_box_count = 0;
uniform float cover_limit = 0.0;
uniform int wall_cylinder_mask = 0;
uniform vec4 wall_box_axes[24];

varying flat vec3 emitter_world;
varying flat int effect_code;
varying vec3 spark_world;

void vertex() {
	spark_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	emitter_world = MODEL_MATRIX[3].xyz - INSTANCE_CUSTOM.xyz;
	effect_code = int(round(INSTANCE_CUSTOM.w));
	// Unrelated props in the shared wall list must not bury the whole fan.
	// The dense fallback has an incomplete list, so keep physical depth there.
	if (cover_limit == 0.0 && (effect_code & 17) != 0 && PROJECTION_MATRIX[3].w == 1.0) {
		vec3 eye = INV_VIEW_MATRIX[2].xyz;
		float lift = lab_spark_lift(MODEL_MATRIX, eye, INSTANCE_CUSTOM.xyz, 3.0);
		for (int i = 0; i < wall_box_count && lift > 0.0; i++) {
			lift = lab_spark_wall_lift(lift, MODEL_MATRIX, eye,
				wall_box_axes[3 * i], wall_box_axes[3 * i + 1], wall_box_axes[3 * i + 2]);
		}
		MODELVIEW_MATRIX[3].z += lift;
	}
}

void fragment() {
	for (int index = 0; index < wall_box_count; index++) {
		vec4 x = wall_box_axes[3 * index];
		vec4 y = wall_box_axes[3 * index + 1];
		vec4 z = wall_box_axes[3 * index + 2];
		if (lab_unit_solid_occludes(emitter_world, spark_world, x, y, z, (wall_cylinder_mask & (1 << index)) != 0)) {
			discard;
		}
	}
	float mask = texture(streak_mask, UV).a;
	ALBEDO = COLOR.rgb * 3.0;
	ALPHA = mask * COLOR.a;
	if ((effect_code & 16) != 0) {
		int palette = (effect_code >> 1) & 7;
		vec3 tint = neon ? lab_neon_hue(palette, 1.0 - UV.y) * 1.55 : vec3(3.6, 0.49, 0.032);
		vec4 streak = lab_spark_fan(UV, tint);
		ALBEDO = streak.rgb;
		ALPHA = streak.a * COLOR.a;
		if (cover_limit > 0.0) {
			ALPHA *= 1.0 - smoothstep(cover_limit * 0.70, cover_limit, distance(spark_world, emitter_world));
		}
	} else if (neon || (effect_code & 1) != 0) {
		vec2 p = abs(UV * 2.0 - 1.0);
		int palette = effect_code >> 1;
		if ((effect_code & 1) != 0) {
			float radius = length(p);
			float cross_ray = max(p.x, p.y) + min(p.x, p.y) * 5.0;
			float rays = 1.0 - smoothstep(0.13, 0.82, cross_ray);
			float facet_radius = max(p.x, p.y) + min(p.x, p.y) * 0.45;
			float ring = 1.0 - smoothstep(0.017, 0.092, abs(facet_radius - 0.59));
			float halo = 1.0 - smoothstep(0.10, 0.92, radius);
			float core = 1.0 - smoothstep(0.08, 0.38, cross_ray);
			vec3 tint = neon ? lab_neon_hue(palette, 0.90) : vec3(3.5, 0.60, 0.05);
			ALBEDO = mix(tint, vec3(4.8, 4.0, 2.4), core);
			ALPHA = COLOR.a * max(max(rays, neon ? ring * 0.62 : 0.0), halo * 0.48);
		} else {
			float taper = 1.0 - smoothstep(0.72, 1.0, p.y);
			float halo = (1.0 - smoothstep(0.10, 0.98, p.x)) * taper;
			float core = smoothstep(0.28, 0.84, mask) * (1.0 - smoothstep(0.20, 0.74, p.x));
			vec3 tint = lab_neon_hue(palette, smoothstep(0.18, 0.81, UV.y));
			ALBEDO = mix(tint, vec3(2.4, 2.34, 2.26), core * 0.80);
			ALPHA = COLOR.a * max(sqrt(mask), halo * 0.68);
		}
	}
	ALPHA *= opacity_scale;
}
