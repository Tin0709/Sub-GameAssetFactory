shader_type spatial;
// Depth writes keep a closed door in front of the cutaway terrain. Leave the
// fully revealed core empty, including its depth, for the next layer.
render_mode depth_prepass_alpha, depth_draw_always;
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
	// The camera fade never punches a hole in the sun or lamp shadow.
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
			// Keep the soft edge clear of the shoulder as the door swings.
			opening = max(opening, smoothstep(0.03, 0.58, view) * building_sightline.w);
		}
	}
	if (opening >= 0.9999) discard;
	ALPHA = 1.0 - opening;
	ALBEDO = surface.rgb;
	ROUGHNESS = roughness;
	METALLIC = metallic;
#ifdef GAF_SHARED_MIST
	FOG = gaf_surface_mist(SCREEN_UV, -VERTEX.z, INV_VIEW_MATRIX[3].xyz, -INV_VIEW_MATRIX[2].xyz,
		vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]));
#endif
}
