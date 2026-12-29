shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D stripes : source_color, filter_nearest_mipmap, repeat_disable;
uniform vec2 breeze = vec2(0.0);

// The hoist stays on the mast. The hem trails the head as each fold
// passes across the cloth. Keep a soft catenary even with motion disabled.
vec3 drape(vec2 st) {
	float u = st.x;
	float v = st.y;
	float t = breeze.x;
	float gust = breeze.y * (0.68 + 0.32*sin(t*1.38));
	float wave = sin(9.3*u - t*4.4 + v*.82) + .32*sin(15.4*u - t*6.6 - v*.6);
	float fold = .085*sin(u*10.2 + v*.62) + gust*.155*wave;
	float lift = gust*(.196 + .059*sin(6.0*u - t*3.7 + v*.5));
	return vec3(u*(2.22 + lift*.38 - fold*fold), -1.22*v + u*(lift-.24-.15*u), fold*u);
}

void vertex() {
	vec3 p = drape(UV);
	vec3 along = drape(UV + vec2(.005,0.0)) - p;
	vec3 up = p - drape(UV + vec2(0.0,.005));
	NORMAL = normalize(cross(along,up));
	VERTEX = p;
}

void fragment() {
	ALBEDO = texture(stripes,UV).rgb;
	ROUGHNESS = .98;
}
