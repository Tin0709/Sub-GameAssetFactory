shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://materials/mechanic_lab_neon_palette.gdshaderinc"

#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

varying vec4 spark_color;
varying float receiver_distance;
varying flat int cover_slot;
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
	cover_slot = int(round(COLOR.a * 255.0));
	spark_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
	if (neon) {
		vec2 p = abs(UV * 2.0 - 1.0);
		float taper = 1.0 - smoothstep(0.52, 1.0, p.y + p.x * 0.35);
		float core = 1.0 - smoothstep(0.10, 0.69, p.x);
		vec3 tint = lab_neon_hue(neon_palette, UV.y);
		ALBEDO = mix(tint, vec3(2.1, 2.3, 2.68), core * taper);
		ALPHA *= taper * (0.48 + 0.95 * core);
	}
}
