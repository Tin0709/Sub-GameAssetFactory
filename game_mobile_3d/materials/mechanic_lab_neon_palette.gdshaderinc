// Weapon-family highlight and tail colors in linear HDR. Keep in sync with
// MechanicLab.NeonPalette. White flash cores are supplied by each effect.
vec3 lab_neon_hue(int palette, float edge) {
	if (palette == 1) {
		return mix(vec3(1.22, 0.16, 0.06), vec3(1.68, 0.92, 0.16), edge);
	}
	if (palette == 2) {
		return mix(vec3(0.98, 0.08, 0.48), vec3(1.62, 0.26, 0.58), edge);
	}
	if (palette == 3) {
		return mix(vec3(0.07, 0.49, 0.33), vec3(0.14, 1.58, 0.62), edge);
	}
	if (palette == 4) {
		return mix(vec3(0.40, 0.13, 1.48), vec3(1.02, 0.50, 1.61), edge);
	}
	return mix(vec3(0.51, 0.15, 1.38), vec3(0.06, 0.94, 1.58), edge);
}
