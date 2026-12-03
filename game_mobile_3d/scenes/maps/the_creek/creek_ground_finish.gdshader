shader_type spatial;

uniform sampler2D source_tile : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D soil_tile : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D shoreline : filter_linear, repeat_disable;
uniform vec2 grid_origin;
uniform vec2 grid_size;
uniform int surface_kind = 0;
varying vec3 world_point;
varying float upward;

float grain(vec2 cell) {
	vec3 seed = fract(vec3(cell.xyx) * vec3(0.1031,0.11369,0.13787));
	seed += dot(seed,seed.yzx+19.19);
	return fract((seed.x+seed.y)*seed.z);
}

float patches(vec2 point) {
	vec2 cell = floor(point);
	vec2 t = smoothstep(vec2(0.0),vec2(1.0),fract(point));
	return mix(mix(grain(cell),grain(cell+vec2(1.0,0.0)),t.x),
		mix(grain(cell+vec2(0.0,1.0)),grain(cell+vec2(1.0,1.0)),t.x),t.y);
}

void vertex() {
	world_point = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	upward = abs((MODEL_NORMAL_MATRIX*NORMAL).y);
}

void fragment() {
	vec2 local = world_point.xz - grid_origin;
	vec2 water_data = texture(shoreline,local/grid_size).rg;
	float water_level = water_data.y/max(water_data.x,0.001)*16.0-8.0;
	vec2 outside = max(-local,max(local-grid_size,vec2(0.0)));
	float edge_fade = 1.0-smoothstep(0.0,3.0,max(outside.x,outside.y));

	vec2 pixel = floor(world_point.xz*16.0)/16.0;
	float silt = patches(pixel*0.75);
	float broken_edges = grain(floor(pixel*16.0));
	float height_above_water = world_point.y-water_level;
	float wet = water_data.x*edge_fade*(1.0-smoothstep(0.25,1.07,height_above_water+(broken_edges-0.5)*0.14));

	vec3 base = texture(source_tile,UV).rgb;
	vec3 soil = texture(soil_tile,UV*vec2(1.20,1.35)+vec2(0.17,0.31)).rgb;
	vec3 color;
	if (surface_kind == 0) {
		float worn = smoothstep(0.38,0.69,silt+0.13*(broken_edges-0.5));
		color = mix(base*vec3(0.90,0.88,0.86),soil*vec3(1.16,1.07,0.95),0.14+worn*0.51);
		color += smoothstep(0.90,0.99,broken_edges)*upward*0.013;
	} else if (surface_kind == 1) {
		float packed = smoothstep(0.29,0.67,silt + 0.18*(broken_edges-0.5));
		color = mix(base*vec3(0.63,0.58,0.48),soil*0.83,packed*0.62);
	} else if (surface_kind == 2) {
		color = base*vec3(0.61,0.56,0.49);
		float in_grout = 1.0-smoothstep(0.22,0.42,base.g);
		color = mix(color,soil*vec3(0.66,0.71,0.66),wet*(0.17+in_grout*0.20));
	} else {
		color = mix(base*vec3(0.42,0.43,0.40),soil*vec3(0.65,0.70,0.69),silt*0.55);
	}
	ALBEDO = color*mix(vec3(1.0),vec3(0.57,0.64,0.60),wet);
	ROUGHNESS = mix(0.95,0.72,wet);
	SPECULAR = mix(0.16,0.28,wet);
}
