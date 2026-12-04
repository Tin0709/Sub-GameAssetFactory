shader_type spatial;

uniform sampler2D base_color : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform bool vertex_tint = false;
uniform float roughness = 0.88;
uniform float metalness = 0.0;
uniform float header_world_y;

varying float world_y;
varying vec3 pigment;

void vertex() {
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	pigment = vertex_tint ? COLOR.rgb : vec3(1.0);
}

void fragment() {
	if (world_y > header_world_y) {
		discard;
	}
	ALBEDO = texture(base_color, UV).rgb * tint.rgb * pigment;
	ROUGHNESS = roughness;
	METALLIC = metalness;
}
