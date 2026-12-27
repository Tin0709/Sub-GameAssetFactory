#include "res://materials/world_map_point_kernel.gdshaderinc"
global uniform vec4 gaf_portable_turf_shade;

vec3 gaf_portable_turf_scale(vec3 direction, float coverage, vec3 color, vec3 beam) {
	if (gaf_portable_turf_shade.w <= 0.0 || coverage >= .63 ||
			dot(direction, gaf_portable_turf_shade.xyz) < .9999) return vec3(1.);
	float green = smoothstep(1.04, 1.22, color.g / max(.001, max(color.r, color.b)));
	return gaf_turf_cast_scale(color, beam, coverage, green * gaf_portable_turf_shade.w);
}

#ifdef GAF_TURF_SURFACE
#include "res://materials/world_map_mobile_direct.gdshaderinc"
#else
void light() {
	vec3 beam = LIGHT_COLOR;
	if (LIGHT_IS_DIRECTIONAL && plant_kind != 1)
		beam *= gaf_portable_turf_scale(mat3(INV_VIEW_MATRIX) * LIGHT, ATTENUATION, ALBEDO, LIGHT_COLOR);
	DIFFUSE_LIGHT += beam * (max(dot(NORMAL, LIGHT), 0.) * ATTENUATION / PI);
}
#endif
