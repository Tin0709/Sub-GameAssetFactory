// Keep the fade on the instance. Adjacent doors can share one material.
instance uniform float building_opening = 0.0;

bool gaf_hide_exterior(float opening, vec2 pixel) {
	return opening >= 0.9999 || (opening > 0.0 &&
		fract(52.982 * fract(dot(floor(pixel), vec2(0.06711, 0.00584)))) < opening);
}
