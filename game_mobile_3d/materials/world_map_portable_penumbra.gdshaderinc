uniform sampler2D penumbra_lookup : filter_nearest, repeat_disable;
uniform sampler2DArray penumbra_layers : filter_linear, repeat_disable;
uniform vec3 penumbra_cell_offset;
uniform ivec3 penumbra_cell_origin;
uniform ivec3 penumbra_span;
uniform vec3 penumbra_sun_direction;
uniform vec4 penumbra_profile; // strength, encoded range, samples per face, atlas stride
uniform vec3 penumbra_orbit; // first layer, interpolation weight, directional gain


float gaf_portable_penumbra_return(float visibility, vec3 world_position, vec3 world_normal, vec3 world_key) {
	if (penumbra_profile.x <= 0.0 || visibility <= .14 || visibility > .995) return 0.0;
	if (penumbra_orbit.z <= 0.0 || dot(world_key, penumbra_sun_direction) < .9998) return 0.0;
	int layer = int(penumbra_orbit.x);
	float blend = penumbra_orbit.y;
	float phase_gate = penumbra_orbit.z;
	vec3 local = world_position - penumbra_cell_offset;
	vec3 normal = normalize(world_normal);
	ivec3 cell = ivec3(floor(local - .026 * normal)) - penumbra_cell_origin;
	if (any(lessThan(cell, ivec3(0))) || any(greaterThanEqual(cell, penumbra_span))) return 0.0;
	int side = 0;
	vec2 uv = fract(local.xz);
	if (abs(normal.x) > .9) {
		side = normal.x > 0.0 ? 1 : 2;
		uv = fract(local.zy);
	} else if (abs(normal.z) > .9) {
		side = normal.z > 0.0 ? 3 : 4;
		uv = fract(local.xy);
	} else if (normal.y < .9) {
		return 0.0;
	}
	ivec2 cell_address = ivec2(cell.x, (cell.z * penumbra_span.y + cell.y) * 5 + side);
	int id = int(round(texelFetch(penumbra_lookup, cell_address, 0).r)) - 1;
	if (id < 0) return 0.0;
	int stride = int(penumbra_profile.w);
	float resolution = penumbra_profile.z;
	vec2 brick = vec2(float(id % stride), float(id / stride)) * (resolution + 2.0);
	vec2 atlas_uv = (brick + 1.0 + uv * resolution) / vec2(textureSize(penumbra_layers,0).xy);
	float lo = textureLod(penumbra_layers, vec3(atlas_uv, float(layer)), 0.0).r;
	float hi = textureLod(penumbra_layers, vec3(atlas_uv, float(layer+1)), 0.0).r;
	float amount = mix(lo, hi, blend) * phase_gate;
	return min(1.0 - visibility, amount * penumbra_profile.x * penumbra_profile.y * smoothstep(.14, .31, visibility));
}

#include "res://materials/world_map_mobile_direct.gdshaderinc"
