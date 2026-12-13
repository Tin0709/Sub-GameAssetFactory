shader_type spatial;
varying float band;
void vertex() {
	band = VERTEX.y / 0.13 + 0.5;
}
void fragment() {
	// Three hard palette steps keep the tumbling voxel readable at small scale.
	vec3 brass = vec3(0.94, 0.45, 0.075);
	if (band < 0.15) {
		brass = vec3(1.0, 0.79, 0.32);
	} else if (band < 0.30 || band > 0.99) {
		brass = vec3(0.34, 0.105, 0.028);
	}
	ALBEDO = brass;
	EMISSION = brass * 0.55;
	METALLIC = 0.42;
	ROUGHNESS = 0.36;
}
