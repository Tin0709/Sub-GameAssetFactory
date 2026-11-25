shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D arrow_texture : source_color, filter_nearest;
uniform float pivot_x;
uniform bool flying = false;
instance uniform vec4 flight_receiver_plane;
varying float receiver_distance;

void vertex() {
	if (flying) {
		vec3 world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		receiver_distance = dot(flight_receiver_plane.xyz, world_point) - flight_receiver_plane.w;
	} else {
		// The embedded arrow wobbles around its local contact pivot.
		vec3 relative = mat3(MODEL_MATRIX) * (VERTEX - vec3(pivot_x, 0.0, 0.0));
		receiver_distance = dot(INSTANCE_CUSTOM.xyz, relative);
	}
}

void fragment() {
	if (receiver_distance < -0.0005) {
		discard;
	}
	ALBEDO = texture(arrow_texture, UV).rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.5;
}
