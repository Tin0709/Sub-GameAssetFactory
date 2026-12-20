#include "res://materials/world_map_player_opening.gdshaderinc"
#include "res://materials/world_map_shell_mesh.gdshaderinc"
instance uniform vec4 building_sightline = vec4(0.0);
instance uniform vec4 interior_sightline = vec4(0.0);

// Only the orthographic camera uses these masks. Shadow passes retain
// the physical surface, including the original texture cutout.
float gaf_shell_view(vec3 point, vec3 axis) {
	float opening = building_opening;
	if (interior_sightline.w > 0.0) {
		// Leave a trace of a closed partition across the player's silhouette.
		float body = gaf_player_opening(point - interior_sightline.xyz, axis);
		opening = max(opening, 0.90 * interior_sightline.w * smoothstep(0.025, 0.75, body));
	}
	if (building_sightline.w > 0.0) {
		vec3 travel = point - building_sightline.xyz;
		float view = max(gaf_player_opening(travel, axis), gaf_exterior_view(travel, axis));
		opening = max(opening, smoothstep(0.03, 0.58, view) * building_sightline.w);
	}
	return opening;
}
