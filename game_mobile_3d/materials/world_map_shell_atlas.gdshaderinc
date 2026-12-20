// Static atlas surfaces and rigid door panels share one camera opening.
#include "res://materials/world_map_player_opening.gdshaderinc"
#include "res://materials/world_map_shell_mesh.gdshaderinc"
#ifdef GAF_SHARED_MIST
#include "res://materials/world_map_mist.gdshaderinc"
#endif

instance uniform vec4 building_sightline = vec4(0.0);
uniform sampler2D source_atlas : source_color, filter_nearest_mipmap_anisotropic, repeat_disable, hint_default_white;
uniform float cutout : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glow : source_color = vec4(0.0);
uniform float roughness : hint_range(0.0, 1.0) = 1.0;
#ifdef SHELL_FADE
// Several layers of a roof can cross the same ray. Reduce their combined
// opacity during the transition without changing the two endpoints.
uniform float overlap_relief : hint_range(0.0, 1.0) = 0.0;
#endif
#ifdef SHELL_OPAQUE
// Interior faces normally hidden under a wall use complementary samples.
uniform bool interior_cap = false;
// A blended wall needs a solid receiver behind it even at partial coverage.
uniform bool solid_backing = false;
#endif

void fragment() {
	float opening = 0.0;
	if (!IN_SHADOW_PASS) {
		opening = building_opening;
		if (interior_sightline.w > 0.0 && PROJECTION_MATRIX[3][3] > 0.5) {
			vec3 point = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
			opening = max(opening, gaf_interior_view(point, INV_VIEW_MATRIX[2].xyz));
		}
		if (building_sightline.w > 0.0 && PROJECTION_MATRIX[3][3] > 0.5) {
			vec3 travel = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - building_sightline.xyz;
			vec3 axis = INV_VIEW_MATRIX[2].xyz;
			float view = max(gaf_player_opening(travel, axis), gaf_exterior_view(travel, axis));
			opening = max(opening, smoothstep(0.03, 0.58, view) * building_sightline.w);
		}
	}
#ifdef SHELL_FADE
	if (opening >= 0.9999) discard;
	ALPHA = (1.0 - opening) * (1.0 - overlap_relief * opening);
#endif
#ifdef SHELL_OPAQUE
	if (interior_cap && solid_backing) {
		if (opening <= 0.0001) discard;
	} else if (gaf_hide_exterior(opening, FRAGCOORD.xy) != interior_cap) {
		discard;
	}
#endif
	vec4 pixel = texture(source_atlas, UV);
	if (pixel.a * COLOR.a < cutout) discard;
#ifdef SHELL_GLASS
	if (opening >= 0.9999) discard;
	ALPHA = pixel.a * COLOR.a * (1.0 - opening);
#endif
	ALBEDO = pixel.rgb * COLOR.rgb;
	ROUGHNESS = roughness;
	EMISSION = pixel.rgb * glow.rgb;
	if (!FRONT_FACING) NORMAL = -NORMAL;
#ifdef GAF_SHARED_MIST
	FOG = gaf_surface_mist(SCREEN_UV, -VERTEX.z, INV_VIEW_MATRIX[3].xyz, -INV_VIEW_MATRIX[2].xyz,
		vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]));
#endif
}
