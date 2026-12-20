// Keep the fade on the instance. Adjacent doors can share one material.
instance uniform float building_opening = 0.0;
instance uniform vec4 interior_sightline = vec4(0.0);

// Leave a trace of the physical obstacle across the silhouette. The
// exterior's wider view would erase both leaves of a closed interior door.
float gaf_interior_view(vec3 point, vec3 axis) {
	float body = gaf_player_opening(point - interior_sightline.xyz, axis);
	return 0.90 * interior_sightline.w * smoothstep(0.025, 0.75, body);
}

bool gaf_hide_exterior(float opening, vec2 pixel) {
	return opening >= 0.9999 || (opening > 0.0 &&
		fract(52.982 * fract(dot(floor(pixel), vec2(0.06711, 0.00584)))) < opening);
}
