// Test the finite segment from the emitter to a pixel in a box's local XZ plane.
bool lab_box_occludes(vec2 centre, vec2 direction, vec2 extent) {
	vec2 inverse_direction = (step(vec2(0.0), direction) * 2.0 - 1.0) / max(abs(direction), vec2(0.000001));
	vec2 lower = (-extent - centre) * inverse_direction;
	vec2 upper = (extent - centre) * inverse_direction;
	vec2 entry = min(lower, upper);
	vec2 exit = max(lower, upper);
	return max(0.0, max(entry.x, entry.y)) <= min(1.0, min(exit.x, exit.y));
}

// Melee sweeps cut across upright cover at the height of the blade.
bool lab_box_occludes_melee(vec2 actor_xz, vec3 point, vec4 x, vec4 z, vec4 y) {
	if (abs(point.y * y.x + y.z) > y.w) {
		return false;
	}
	vec2 centre = vec2(dot(actor_xz, x.xy) + x.z, dot(actor_xz, z.xy) + z.z);
	vec2 offset = point.xz - actor_xz;
	vec2 path = vec2(dot(offset, x.xy), dot(offset, z.xy));
	return lab_box_occludes(centre, path, vec2(x.w, z.w));
}

// Test the finite segment from the effect origin to a sprite pixel in box space.
bool lab_box_occludes_segment(vec3 start, vec3 path, vec3 extent) {
	vec3 inverse_path = (step(vec3(0.0), path) * 2.0 - 1.0) / max(abs(path), vec3(0.000001));
	vec3 lower = (-extent - start) * inverse_path;
	vec3 upper = (extent - start) * inverse_path;
	vec3 entry = min(lower, upper);
	vec3 exit = max(lower, upper);
	return max(0.0, max(entry.x, max(entry.y, entry.z))) <= min(1.0, min(exit.x, min(exit.y, exit.z)));
}

bool lab_box_occludes_in_world(vec3 origin, vec3 point, vec4 x, vec4 z, vec4 y) {
	vec3 offset = point - origin;
	vec3 start = vec3(dot(origin.xz, x.xy) + x.z, dot(origin.xz, z.xy) + z.z, origin.y * y.x + y.z);
	vec3 path = vec3(dot(offset.xz, x.xy), dot(offset.xz, z.xy), offset.y * y.x);
	return lab_box_occludes_segment(start, path, vec3(x.w, z.w, y.w));
}
