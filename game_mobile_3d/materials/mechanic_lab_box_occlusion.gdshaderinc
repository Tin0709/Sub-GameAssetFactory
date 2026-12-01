// Test the finite segment from the effect origin to a sprite pixel in box space.
bool lab_box_occludes_segment(vec3 start, vec3 path, vec3 extent) {
	vec3 inverse_path = (step(vec3(0.0), path) * 2.0 - 1.0) / max(abs(path), vec3(0.000001));
	vec3 lower = (-extent - start) * inverse_path;
	vec3 upper = (extent - start) * inverse_path;
	vec3 entry = min(lower, upper);
	vec3 exit = max(lower, upper);
	return max(0.0, max(entry.x, max(entry.y, entry.z))) <= min(1.0, min(exit.x, min(exit.y, exit.z)));
}

bool lab_unit_box_occludes(vec3 origin, vec3 point, vec4 x, vec4 y, vec4 z) {
	vec3 offset = point - origin;
	vec3 start = vec3(dot(origin, x.xyz) + x.w, dot(origin, y.xyz) + y.w, dot(origin, z.xyz) + z.w);
	vec3 path = vec3(dot(offset, x.xyz), dot(offset, y.xyz), dot(offset, z.xyz));
	return lab_box_occludes_segment(start, path, vec3(1.0));
}

bool lab_unit_cylinder_occludes(vec3 origin, vec3 point, vec4 x, vec4 y, vec4 z) {
	vec3 start = vec3(dot(origin, x.xyz) + x.w, dot(origin, y.xyz) + y.w, dot(origin, z.xyz) + z.w);
	vec3 offset = point - origin;
	vec3 travel = vec3(dot(offset, x.xyz), dot(offset, y.xyz), dot(offset, z.xyz));
	float entry = 0.0;
	float exit = 1.0;
	// The segment must pass within the caps before its radial distance counts.
	if (abs(travel.y) > 0.000001) {
		vec2 caps = (vec2(-1.0, 1.0) - start.y) / travel.y;
		entry = max(entry, min(caps.x, caps.y));
		exit = min(exit, max(caps.x, caps.y));
		if (entry > exit) {
			return false;
		}
	} else if (abs(start.y) > 1.0) {
		return false;
	}
	float closest = clamp(-dot(start.xz, travel.xz) / max(dot(travel.xz, travel.xz), 0.00000001), entry, exit);
	vec2 radial = start.xz + closest * travel.xz;
	return dot(radial, radial) <= 1.0;
}

bool lab_unit_solid_occludes(vec3 origin, vec3 point, vec4 x, vec4 y, vec4 z, bool cylinder) {
	if (cylinder) {
		return lab_unit_cylinder_occludes(origin, point, x, y, z);
	}
	return lab_unit_box_occludes(origin, point, x, y, z);
}

// Melee sweeps test cover along a horizontal segment at the blade pixel's height.
bool lab_solid_occludes_melee(vec2 actor_xz, vec3 point, vec4 x, vec4 y, vec4 z, bool cylinder) {
	return lab_unit_solid_occludes(vec3(actor_xz.x, point.y, actor_xz.y), point, x, y, z, cylinder);
}
