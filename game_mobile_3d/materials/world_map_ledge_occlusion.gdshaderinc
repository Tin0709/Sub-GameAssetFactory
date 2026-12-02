global uniform float gaf_portable_ledge_occlusion;
global uniform float gaf_portable_tread_contact_transport;

#ifdef GAF_PORTABLE_STONE_SHELF
#include "res://materials/world_map_stone_shelf.gdshaderinc"
#endif

vec2 portable_tread_contact(vec3 normal, float contact) {
	if (gaf_portable_tread_contact_transport <= 0.0 || !path_blending ||
			ground_grade != 3 || normal.y < .998 || contact >= 1.0) {
		return vec2(contact, 1.0);
	}
	float albedo_contact = mix(contact, 1.0, gaf_portable_tread_contact_transport);
	// Relieve the direct light at the foot of the step. The product of
	// albedo and ambient contact still equals the original contact.
	return vec2(albedo_contact, contact / albedo_contact);
}

float portable_ledge_visibility(vec3 position, vec3 normal) {
#ifdef GAF_PORTABLE_STONE_SHELF
	if (path_blending && ground_grade == 3 && normal.y > .998) {
		return gaf_stone_shelf_multiplier(position.xz);
	}
#endif
	if (gaf_portable_ledge_occlusion <= 0.0 || !path_blending || ground_grade != 3 || abs(normal.y) >= .1) {
		return 1.0;
	}
	// The exposed side must have a tread at the foot of the riser.
	float height = position.y - surface_height_at(position.xz + normal.xz * .028);
	float falloff = smoothstep(-.025, .015, height) * (1.0 - smoothstep(.10, .41, height));
	// The material already has a short contact core. Feather the sky loss above it.
	float core = mix(.35, 1.0, smoothstep(.025, .12, height));
	return 1.0 - gaf_portable_ledge_occlusion * falloff * core;
}
