shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

#include "res://materials/world_map_clouds.gdshaderinc"
#include "res://materials/world_map_direct_cloud.gdshaderinc"
#ifdef GAF_SHARED_MIST
#include "res://materials/world_map_mist.gdshaderinc"
#endif

#ifdef GAF_PORTABLE_FOOTHILLS
uniform sampler2D portable_stone : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 portable_stone_tint : source_color = vec4(1.0);
#ifdef GAF_PORTABLE_MIST_EDGE
uniform vec4 portable_mist_edge_xz;
uniform float portable_mist_edge_height;
uniform float portable_mist_edge_weight = 0.0;
#endif
#else
uniform sampler2DArray source_terrain_tiles : source_color, filter_linear_mipmap, repeat_enable;
#endif
varying vec3 foothill_world;
varying vec3 foothill_normal;
uniform sampler2D foothill_tread_field : filter_nearest, repeat_disable;
uniform vec2 foothill_cell_origin;
uniform float foothill_cell_pitch = 1.0;
uniform float foothill_tread_weight = 0.0;

float foothill_tread_contact(vec2 world_xz) {
	vec2 cell_position = world_xz / foothill_cell_pitch;
	vec2 field_uv = (floor(cell_position) - foothill_cell_origin + 0.5) / vec2(textureSize(foothill_tread_field, 0));
	int encoded = int(round(textureLod(foothill_tread_field, field_uv, 0.0).r * 255.0));
	vec4 rise = vec4(float(encoded & 3), float((encoded >> 2) & 3), float((encoded >> 4) & 3), float((encoded >> 6) & 3));
	vec2 metres = fract(cell_position) * foothill_cell_pitch;
	vec4 gap = vec4(metres.x, foothill_cell_pitch - metres.x, metres.y, foothill_cell_pitch - metres.y);
	vec4 influence = smoothstep(vec4(0.0), vec4(3.0), rise) *
		(vec4(1.0) - smoothstep(vec4(0.0), vec4(0.75), gap));
	return max(max(influence.x, influence.y), max(influence.z, influence.w));
}

void vertex() {
	foothill_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	foothill_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec2 stone_uv = abs(foothill_normal.y) > .9 ? vec2(foothill_world.x, -foothill_world.z) :
		vec2(abs(foothill_normal.x) > .9 ? -foothill_world.z * sign(foothill_normal.x) :
			foothill_world.x * sign(foothill_normal.z), foothill_world.y);
#ifdef GAF_PORTABLE_FOOTHILLS
	ALBEDO = texture(portable_stone, stone_uv).rgb * portable_stone_tint.rgb;
#else
	ALBEDO = texture(source_terrain_tiles, vec3(stone_uv, 4.0)).rgb;
#endif
	cloud_transmission = world_cloud_shade(foothill_world);
	// The ledges sit below the authored irradiance cache. Use the live biome sky here.
	AO = mix(0.66, 0.90, max(0.0, foothill_normal.y));
	if (foothill_tread_weight > 0.0 && foothill_normal.y > 0.9) {
		AO *= 1.0 - foothill_tread_weight * foothill_tread_contact(foothill_world.xz);
	}
	AO_LIGHT_AFFECT = 0.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
#ifdef GAF_SHARED_MIST
	float mist_depth = -VERTEX.z;
#ifdef GAF_PORTABLE_MIST_EDGE
	if (portable_mist_edge_weight > 0.0) {
		// Meet the level imported surface at the join, then return to the real depth of the skirt.
		vec2 edge = clamp(foothill_world.xz, portable_mist_edge_xz.xy, portable_mist_edge_xz.zw);
		float blend = 1.0 - smoothstep(2.5, 15.0, length(foothill_world.xz - edge));
		float drop = clamp(portable_mist_edge_height - foothill_world.y, 0.0, 8.0);
		float ray_rise = max(INV_VIEW_MATRIX[2].y, 0.38);
		mist_depth = max(0.01, mist_depth - blend * portable_mist_edge_weight * drop / ray_rise);
	}
#endif
	FOG = gaf_surface_mist(SCREEN_UV, mist_depth, INV_VIEW_MATRIX[3].xyz, -INV_VIEW_MATRIX[2].xyz,
		vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]));
#endif
}
