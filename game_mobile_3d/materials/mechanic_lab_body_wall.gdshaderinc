#include "res://materials/mechanic_lab_box_occlusion.gdshaderinc"

uniform int body_cover_count = 0;
uniform int body_cover_cylinders = 0;
uniform vec4 body_cover_axes[12];
uniform vec2 body_cover_actor_xz;

void lab_clip_body_cover(vec3 point) {
	for (int i = 0; i < body_cover_count; i++) {
		int row = i * 3;
		if (lab_solid_occludes_melee(body_cover_actor_xz, point,
				body_cover_axes[row], body_cover_axes[row + 1], body_cover_axes[row + 2],
				(body_cover_cylinders & (1 << i)) != 0)) {
			discard;
		}
	}
}
