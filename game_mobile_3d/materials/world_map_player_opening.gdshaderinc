// Shared orthographic cutaway for solid walls and foliage attached to them.
// travel is the surface position relative to the player's chest in world space.
float gaf_player_opening(vec3 travel, vec3 view_axis) {
	// Project a standing character's vertical span onto the camera plane.
	// A solid rim outside this capsule leaves the surrounding terrain intact.
	vec3 plane = travel - view_axis * dot(travel, view_axis);
	vec3 vertical = vec3(0.0, 1.0, 0.0) - view_axis * view_axis.y;
	float height = clamp(dot(plane, vertical) / max(dot(vertical, vertical), 0.001), -0.72, 0.88);
	float radius = length(plane - vertical * height);
	// Measure along the ray from the matching point on the body, in metres.
	// A fraction of camera distance leaves nearby walls opaque over the face.
	float front = dot(travel, view_axis) - height * view_axis.y;
	float opening = 1.0 - smoothstep(0.39, 0.94, radius);
	float above_floor = smoothstep(-0.60, -0.08, travel.y);
	return opening * above_floor * smoothstep(0.015, 0.41, front);
}

// Extra context for a marked house. Keep the street underfoot and the
// background solid. Near the actor the tighter body projection takes over.
float gaf_exterior_view(vec3 travel, vec3 axis) {
	float depth = dot(travel, axis);
	float r = length(travel - axis * depth);
	float span = smoothstep(0.35, 2.4, depth) * smoothstep(-0.35, 0.5, travel.y);
	return span * (1.0 - smoothstep(0.9, 3.25, r));
}

#ifdef GAF_CLIFF_FOLIAGE
uniform vec4 cliff_opening = vec4(0.0);

bool gaf_remove_cliff_fragment(vec3 point, vec3 view_axis, vec2 pixel) {
	float amount = gaf_player_opening(point - cliff_opening.xyz, view_axis) * cliff_opening.w;
	// Keep alpha-tested plants in their opaque pass. The same screen sample
	// clears together across overlapping strips, with no noise in the core.
	float rank = fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
	return amount > rank;
}
#endif
