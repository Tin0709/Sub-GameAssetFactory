#include "res://materials/world_map_player_opening.gdshaderinc"
#include "res://materials/world_map_shell_mesh.gdshaderinc"
instance uniform vec4 building_sightline = vec4(0.0);
instance uniform vec4 interior_sightline = vec4(0.0);
#ifdef SHELL_FADE
// Mesh-local bottom and top of a moving door leaf. Equal ends opt out.
uniform vec2 interior_panel_y = vec2(0.0);
uniform float interior_panel_trace : hint_range(0.0, 1.0) = 0.52;
// Optional mesh-local fade range for tall fittings left without a wall.
// A positive span selects trim instead of a door's top rail.
uniform vec2 interior_trim_y = vec2(0.0);
varying float interior_height;
#endif

// Only the orthographic camera uses these masks. Shadow passes retain
// the physical surface, including the original texture cutout.
float gaf_shell_view(vec3 point, vec3 axis) {
	float opening = building_opening;
	if (interior_sightline.w > 0.0) {
		// Leave a trace of a closed partition across the player's silhouette.
		float body = gaf_player_opening(point - interior_sightline.xyz, axis);
		float local_opening = 0.90 * interior_sightline.w * smoothstep(0.025, 0.75, body);
#ifdef SHELL_FADE
		if (interior_trim_y.y > interior_trim_y.x) {
			// The same mesh can be exterior upstairs and interior below.
			// Sum the two floor weights to avoid flashing during handoff.
			float trim = smoothstep(0.0, 1.0, interior_height);
			opening = min(1.0, opening + trim * interior_sightline.w);
		} else if (interior_panel_y.y > interior_panel_y.x) {
			// Keep the top rail legible across the opening, with a lighter
			// trace over the torso. Never reduce another storey's full fade.
			float rail = smoothstep(0.915, 0.98, interior_height);
			// Close to the hinge, the rail can line up with the eyes.
			vec3 head = point - interior_sightline.xyz - vec3(0.0, 0.69, 0.0);
			vec3 gap = head - axis * dot(head, axis);
			float trace = smoothstep(0.0625, 0.2304, dot(gap, gap));
			local_opening *= 1.0 - interior_panel_trace * trace * mix(0.2, 1.0, rail);
		}
#endif
		opening = max(opening, local_opening);
	}
	if (building_sightline.w > 0.0) {
		vec3 travel = point - building_sightline.xyz;
		float view = max(gaf_player_opening(travel, axis), gaf_exterior_view(travel, axis));
		opening = max(opening, smoothstep(0.03, 0.58, view) * building_sightline.w);
	}
	return opening;
}
