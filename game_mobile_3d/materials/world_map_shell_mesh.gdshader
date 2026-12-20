shader_type spatial;
#include "res://materials/world_map_player_opening.gdshaderinc"
instance uniform vec4 building_sightline = vec4(0.0);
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
	if (surface.a < cutout) discard;
	if (!IN_SHADOW_PASS) {
		float opening = building_opening;
		if (building_sightline.w > 0.0 && PROJECTION_MATRIX[3][3] > 0.5) {
			vec3 travel = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - building_sightline.xyz;
			vec3 axis = INV_VIEW_MATRIX[2].xyz;
			float view = max(gaf_player_opening(travel, axis), gaf_exterior_view(travel, axis));
			// Keep the dither transition out of the silhouette, especially on
			// hinged doors crossing the shoulder at an oblique angle.
			opening = max(opening, smoothstep(0.03, 0.58, view) * building_sightline.w);
		}
		if (gaf_hide_exterior(opening, FRAGCOORD.xy)) discard;
	}
	ALBEDO = surface.rgb;
	ROUGHNESS = roughness;
	METALLIC = metallic;
#ifdef GAF_SHARED_MIST
	FOG = gaf_surface_mist(SCREEN_UV, -VERTEX.z, INV_VIEW_MATRIX[3].xyz, -INV_VIEW_MATRIX[2].xyz,
		vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]));
#endif
}
