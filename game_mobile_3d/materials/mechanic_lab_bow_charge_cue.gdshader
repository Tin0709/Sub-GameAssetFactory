shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

instance uniform float charge_age = 0.0;
instance uniform float opacity_scale = 1.0;
uniform int cover_count = 0;
uniform int cover_cylinder_mask = 0;
uniform vec4 cover_axes[6];
varying float onset;
varying vec3 world_offset;

void vertex() {
	onset = 1.0 - smoothstep(0.0, 0.14, charge_age);
	// Keep the small glint facing the display camera with normal depth testing.
	vec3 center = MODELVIEW_MATRIX[3].xyz;
	vec2 offset = VERTEX.xy * mix(0.66, 1.0, onset);
	world_offset = mat3(INV_VIEW_MATRIX) * vec3(offset, 0.0);
	POSITION = PROJECTION_MATRIX * vec4(center + vec3(offset, 0.0), 1.0);
}

void fragment() {
	for (int box = 0; box < cover_count; box++) {
		if (lab_unit_solid_occludes(vec3(0.0), world_offset, cover_axes[box * 3],
				cover_axes[box * 3 + 1], cover_axes[box * 3 + 2], (cover_cylinder_mask & (1 << box)) != 0)) {
			discard;
		}
	}
	vec2 cell = abs(floor(UV * 11.0) - vec2(5.0));
	float distance = cell.x + cell.y;
	float core = 1.0 - step(1.5, distance);
	float rays = (1.0 - step(0.5, min(cell.x, cell.y))) * (1.0 - smoothstep(2.0, 5.0, distance));
	float glow = (1.0 - smoothstep(1.0, 6.0, distance)) * 0.28;
	ALBEDO = mix(vec3(0.12, 0.91, 1.5), vec3(1.65, 1.75, 1.8), core);
	ALPHA = max(core, max(rays * 0.82, glow)) * mix(0.74, 1.0, onset) * opacity_scale;
}
