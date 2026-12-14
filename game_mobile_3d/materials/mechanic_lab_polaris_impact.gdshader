shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://materials/mechanic_lab_neon_palette.gdshaderinc"
#include "res://materials/mechanic_lab_spark_fan.gdshaderinc"

#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

varying vec4 spark_color;
varying float receiver_distance;
varying flat int cover_slot;
varying flat int contact_glint;
varying vec3 spark_world;
uniform float opacity_scale = 1.0;
uniform bool neon = false;
uniform int neon_palette = 0;
// Up to one magazine, with two transforms (three rows each) per hit.
uniform vec4 cover_emitters[25];
uniform vec4 cover_axes[150];

void vertex() {
	spark_color = INSTANCE_CUSTOM;
	receiver_distance = dot(COLOR.rg * 2.0 - 1.0, VERTEX.xy) + COLOR.b;
	int effect = int(round(COLOR.a * 255.0));
	contact_glint = effect >= 128 && effect < 255 ? 1 : 0;
	cover_slot = effect - contact_glint * 128;
	spark_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (spark_color.a >= 2.0 && spark_color.a < 4.0 && PROJECTION_MATRIX[3].w == 1.0) {
		float lift = 1.65;
		if (cover_slot < 25) {
			vec3 eye = INV_VIEW_MATRIX[2].xyz;
			vec4 emitter = cover_emitters[cover_slot];
			int count = int(emitter.w) & 3;
			lift = lab_spark_lift(MODEL_MATRIX, eye, MODEL_MATRIX[3].xyz - emitter.xyz, 2.99);
			for (int i = 0; i < count && lift > 0.0; i++) {
				int base = 6 * cover_slot + 3 * i;
				lift = lab_spark_wall_lift(lift, MODEL_MATRIX, eye,
					cover_axes[base], cover_axes[base + 1], cover_axes[base + 2]);
			}
		}
		MODELVIEW_MATRIX[3].z += lift;
	}
}

void fragment() {
	if (receiver_distance < 0.0) {
		discard;
	}
	if (cover_slot < 25) {
		vec4 emitter = cover_emitters[cover_slot];
		// The low two bits hold the count. The next two hold the shape flags.
		int cover_info = int(emitter.w);
		int count = cover_info & 3;
		int cylinders = cover_info >> 2;
		for (int i = 0; i < count; i++) {
			int axis_offset = 6 * cover_slot + 3 * i;
			if (lab_unit_solid_occludes(emitter.xyz, spark_world, cover_axes[axis_offset],
					cover_axes[axis_offset + 1], cover_axes[axis_offset + 2], (cylinders & (1 << i)) != 0)) {
				discard;
			}
		}
	}
	// Custom data carries the linear Niagara color divided by its maximum.
	// This exposure conversion keeps the orange-to-red gradient on Mobile.
	ALBEDO = spark_color.rgb * 5.0;
	ALPHA = spark_color.a * opacity_scale;
	if (spark_color.a >= 2.0) {
		vec3 tint = neon ? lab_neon_hue(neon_palette, 1.0 - UV.y) * 1.55 : vec3(3.6, 0.49, 0.032);
		// Preserve the brief blue accent of a charged arrow.
		if (!neon && spark_color.b > spark_color.r) {
			tint = spark_color.rgb * 5.0;
		}
		vec4 streak = lab_spark_fan(UV, tint);
		ALBEDO = streak.rgb;
		ALPHA = streak.a * mod(spark_color.a, 2.0) * opacity_scale;
	} else if (neon) {
		vec2 p = abs(UV * 2.0 - 1.0);
		if (contact_glint != 0) {
			float diamond = p.x + p.y;
			float ray = max(p.x, p.y) + min(p.x, p.y) * 4.0;
			float rim = 1.0 - smoothstep(0.02, 0.15, abs(diamond - 0.60));
			float arms = 1.0 - smoothstep(0.12, 0.91, ray);
			float core = 1.0 - smoothstep(0.08, 0.48, diamond);
			float halo = 1.0 - smoothstep(0.12, 0.98, length(p));
			vec3 tint = lab_neon_hue(neon_palette, 0.85);
			ALBEDO = mix(tint, vec3(2.10, 2.30, 2.68), core);
			ALPHA *= max(max(core, arms * 0.78), max(rim * 0.70, halo * 0.36));
		} else {
			float taper = 1.0 - smoothstep(0.52, 1.0, p.y + p.x * 0.35);
			float core = 1.0 - smoothstep(0.10, 0.69, p.x);
			vec3 tint = lab_neon_hue(neon_palette, UV.y);
			ALBEDO = mix(tint, vec3(2.1, 2.3, 2.68), core * taper);
			ALPHA *= taper * (0.48 + 0.95 * core);
		}
	}
}
