shader_type spatial;
#ifdef GAF_LAB_SLASH_BEHIND_GRASS
// Composite the ribbon over the visible grass marked by the foliage pass.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, depth_test_disabled;
stencil_mode read, compare_equal, 123;
uniform float lab_slash_floor_height;
#else
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#ifdef GAF_LAB_SLASH_DEPTH
stencil_mode read, compare_not_equal, 123;
#endif
#endif

#include "res://materials/mechanic_lab_neon_palette.gdshaderinc"

#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

uniform sampler2D source_slash : filter_linear, repeat_disable;
uniform sampler2D source_stab : filter_linear, repeat_disable;
uniform bool use_source_slash = false;
uniform bool use_source_stab = false;
uniform bool sword_ribbon_head = false;
uniform bool sword_amber_tail = false;
uniform bool sabre_spin_head = false;
uniform bool tool_spin_head = false;
uniform float opacity_scale = 1.0;
uniform bool neon = false;
uniform int neon_palette = 0;
uniform vec2 neon_arc_band;
uniform int blade_blocker_count = 0;
uniform int blade_blocker_cylinders = 0;
uniform vec4 blocker_axes[12];
uniform vec2 actor_xz;
uniform bool use_historical_cover_origin = false;

void fragment() {
	// Rounded spans are only submitted after their clearance is established.
	bool rounded_arc = UV.y >= 2.0;
#ifdef GAF_LAB_SLASH_BEHIND_GRASS
	vec3 point = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (point.y < lab_slash_floor_height) {
		discard;
	}
	// A grass tip may stand closer to the camera than a nearby fixture.
	vec3 camera_ray_start = (INV_VIEW_MATRIX * vec4(VERTEX.xy, 0.0, 1.0)).xyz;
	if (blade_blocker_count > 0) {
#else
	if (blade_blocker_count > 0 && !rounded_arc) {
		vec3 point = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
#endif
		// Even two unobstructed blade samples can span a thin post.
		// UV2 stores the horizontal attack origin of each ribbon sample.
		vec2 origin = use_historical_cover_origin ? UV2 : actor_xz;
		for (int i = 0; i < blade_blocker_count; i++) {
			vec4 x = blocker_axes[3 * i];
			vec4 y = blocker_axes[3 * i + 1];
			vec4 z = blocker_axes[3 * i + 2];
			bool cylinder = (blade_blocker_cylinders & (1 << i)) != 0;
#ifdef GAF_LAB_SLASH_BEHIND_GRASS
			if (lab_unit_solid_occludes(camera_ray_start, point, x, y, z, cylinder)) {
				discard;
			}
#endif
			if (!rounded_arc && lab_solid_occludes_melee(origin, point, x, y, z, cylinder)) {
				discard;
			}
		}
	}
	if (neon && rounded_arc) {
		float age = UV.y - 2.0;
		float leading = 1.0 - smoothstep(0.04, 0.68, age);
		// The mesh already shapes the circular path. Keep the visible band on
		// that centerline and vary its width to taper the rounded ends.
		float arc_length = UV2.x + UV2.y;
		float sweep = UV2.x / max(arc_length, 0.001);
		float chord = 2.0 * clamp(sweep, 0.0, 1.0) - 1.0;
		float bow = 2.0 * sqrt(1.0 - 0.75 * chord * chord) - 1.0;
		// UV2.x starts at the oldest point. Ease the tail in only once the
		// arc spans several widths, so new and clipped strokes keep their tips.
		float tail = (1.0 - smoothstep(0.0, 0.52, sweep)) * smoothstep(2.0, 7.0, arc_length);
		float width_scale = mix(0.78, 1.06, smoothstep(0.0, 1.0, bow)) * (1.0 - 0.56 * tail);
		// Narrow the fading tail without displacing the arc or flattening the caps.
		width_scale *= 1.0 - 0.30 * smoothstep(0.22, 0.88, age);
		float width = neon_arc_band.y * width_scale;
		float across = (UV.x - neon_arc_band.x) / width;
		float end = max(0.0, 1.0 - min(UV2.x, UV2.y) / width_scale);
		float profile = length(vec2(across, end));
		// The core and halo share cap centers, with a smaller radius for the core.
		float core_radius = mix(0.35, 0.412, bow);
		float core = (1.0 - smoothstep(core_radius * 0.24, core_radius, profile)) * mix(0.76, 1.0, leading);
		float halo = 1.0 - smoothstep(0.0, 0.98, profile);
		vec3 tint = lab_neon_hue(neon_palette, leading);
		// Keep the luminous edge translucent so grass shows through the falloff.
		float energy = halo * halo;
		ALBEDO = mix(tint * 2.12, vec3(2.4, 2.34, 2.26), core);
		ALPHA = min(COLOR.a * (energy * 0.97 + core * 2.12), 0.98) * (1.0 - 0.52 * tail);
	} else if (UV.y < 0.0 && use_source_stab) {
		// Fit the padded alpha rectangle to the existing thrust quad.
		// The crescent tip in the atlas points toward the blade tip (U = 1).
		vec2 atlas_uv = mix(vec2(82.0, 23.0), vec2(128.0, 100.0),
				vec2(UV.x, UV.y + 1.5)) / 128.0;
		float mask = texture(source_stab, atlas_uv).a / (240.0 / 255.0);
		float core = smoothstep(0.37, 0.90, mask);
		ALBEDO = vec3(2.7, 1.6, 0.43) + core * vec3(1.6, 1.6, 0.85);
		ALPHA = COLOR.a * sqrt(mask);
	} else if (UV.y < 0.0) {
		float across = abs(UV.y + 1.0) * 2.0;
		float tip = UV.x;
		float bowed_tip = tip + 0.21 * across * across;
		float width = mix(0.12, 0.87, smoothstep(0.08, 0.76, tip));
		float profile = smoothstep(0.06, 0.73, tip) * (1.0 - smoothstep(0.87, 1.0, bowed_tip));
		profile *= 1.0 - smoothstep(width * 0.30, width, across);
		float core = (1.0 - smoothstep(0.0, width * 0.53, across)) * smoothstep(0.44, 0.85, tip);
		ALBEDO = vec3(2.7, 1.6, 0.43) + core * vec3(1.6, 1.6, 0.85);
		ALPHA = COLOR.a * profile;
	} else {
		float hot = smoothstep(0.09, 0.34, COLOR.a);
		float edge = smoothstep(0.36, 0.94, UV.x);
		float opacity = mix(0.18, 1.0 + hot * 0.50, edge);
		if (use_source_slash) {
			// The source arc occupies a sector in the lower-right of the atlas.
			// Sample it from the bright head of the ribbon to the older tail.
			float angle = radians(mix(44.0, 107.0, UV.y));
			float radius = mix(0.30, 0.64, UV.x);
			vec2 atlas_uv = vec2(0.5) + vec2(cos(angle), sin(angle)) * radius;
			edge = texture(source_slash, atlas_uv).a / (135.0 / 255.0);
			opacity = edge * (1.0 + hot * 0.50);
		}
		ALBEDO = COLOR.rgb * (1.0 + hot * edge * 5.0);
		ALPHA = COLOR.a * opacity;
		if (sabre_spin_head || tool_spin_head) {
			// Keep the flare near the moving tip and taper the older sweep.
			float leading = 1.0 - smoothstep(0.08, 0.34, UV.y);
			float outer = smoothstep(0.46, 0.83, UV.x);
			float head = leading * outer * smoothstep(0.05, 0.58, edge);
			vec3 tail_tint = sabre_spin_head ? COLOR.rgb * vec3(1.58, 0.98, 0.44) : COLOR.rgb * 1.20;
			vec3 flare = sabre_spin_head ? vec3(1.8, 1.25, 0.42) : mix(COLOR.rgb, vec3(1.0), 0.55) * 1.15;
			ALBEDO = mix(tail_tint, ALBEDO, leading) + flare * head;
			float tail_edge = smoothstep(mix(0.64, 0.30, leading), mix(0.92, 0.58, leading), UV.x);
			ALPHA = min(0.95, ALPHA * mix(0.60, 1.16, leading) * mix(0.32, 1.0, tail_edge));
		}
		if (sword_ribbon_head) {
			// UV.y is sample age; keep the brightest part on the moving edge.
			float fresh = 1.0 - smoothstep(0.025, 0.26, UV.y);
			float blade_edge = smoothstep(0.32, 0.76, UV.x);
			float head = fresh * blade_edge * smoothstep(0.02, 0.54, edge);
			if (sword_amber_tail) {
				// Warm the sweep behind the moving edge, then fade its terminal tail.
				float amber = (1.0 - fresh) * (1.0 - smoothstep(0.52, 0.88, UV.y));
				float tail = 1.0 - smoothstep(0.56, 0.96, UV.y);
				ALBEDO += vec3(1.0, 0.78, 0.34) * head * 1.85
						+ vec3(1.0, 0.46, 0.05) * amber * smoothstep(0.04, 0.46, edge) * 1.6;
				ALPHA = min(ALPHA * (1.0 + head * 1.15) * tail, 0.95);
			} else {
				ALBEDO += vec3(1.0, 0.78, 0.34) * head * 2.4;
				ALPHA = min(ALPHA * (1.0 + head * 1.3), 0.95);
			}
		}
	}
	if (neon && UV.y < 0.0) {
		float center = 1.0 - abs(UV.y + 1.0) * 2.0;
		float core = smoothstep(0.47, 0.95, center) * smoothstep(0.15, 0.65, UV.x);
		float halo = smoothstep(0.0, 0.60, center) * smoothstep(0.08, 0.65, UV.x);
		ALBEDO = mix(lab_neon_hue(neon_palette, 0.95), vec3(2.4, 2.28, 2.14), core);
		ALPHA = min(max(ALPHA * 1.55, COLOR.a * halo * 1.45), 0.93);
	} else if (neon && !rounded_arc) {
		float leading = 1.0 - smoothstep(0.04, 0.68, UV.y);
		float core = (1.0 - smoothstep(0.025, 0.14, abs(UV.x - 0.65))) * mix(0.35, 1.0, leading);
		float wash = smoothstep(0.10, 0.48, UV.x) * (1.0 - smoothstep(0.78, 1.0, UV.x));
		float echo = 1.0 - smoothstep(0.012, 0.09, abs(UV.x - 0.84));
		vec3 tint = lab_neon_hue(neon_palette, leading);
		ALBEDO = mix(tint, vec3(2.4, 2.34, 2.26), clamp(core * 0.88 + echo * 0.16, 0.0, 1.0));
		ALPHA = min(COLOR.a * (wash * 1.7 + core * 1.25 + echo * 0.72), 0.96);
	}
	ALPHA *= opacity_scale;
}
