shader_type spatial;
#include "res://materials/world_map_shell_mesh.gdshaderinc"
#ifdef GAF_SHARED_MIST
#include "res://materials/world_map_mist.gdshaderinc"
#endif

uniform sampler2D source_atlas : source_color, filter_nearest_mipmap, repeat_disable, hint_default_white;
uniform vec4 tint : source_color = vec4(1.0);
uniform float roughness : hint_range(0.0, 1.0) = 1.0;
uniform float metallic : hint_range(0.0, 1.0) = 0.0;
uniform float cutout : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 surface = texture(source_atlas, UV) * tint;
	if (surface.a < cutout || (!IN_SHADOW_PASS && gaf_hide_exterior(building_opening, FRAGCOORD.xy))) {
		discard;
	}
	ALBEDO = surface.rgb;
	ROUGHNESS = roughness;
	METALLIC = metallic;
#ifdef GAF_SHARED_MIST
	FOG = gaf_surface_mist(SCREEN_UV, -VERTEX.z, INV_VIEW_MATRIX[3].xyz, -INV_VIEW_MATRIX[2].xyz,
		vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]));
#endif
}
