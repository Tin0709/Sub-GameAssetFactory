shader_type spatial;
#define GAF_WORLD_TERRAIN_PBR
#ifdef GAF_SHARED_MIST
#include "res://materials/world_map_mist.gdshaderinc"
#endif
render_mode diffuse_burley, depth_draw_always, cull_disabled;
#include "res://materials/gameplay_cliff_cutaway.gdshaderinc"
#include "res://materials/world_map_surface_v5.gdshaderinc"
#include "res://materials/world_map_meadow.gdshaderinc"
#include "res://materials/world_map_terrain_outline.gdshaderinc"
#include "res://materials/world_map_source_terrain.gdshaderinc"
#include "res://materials/world_map_clouds.gdshaderinc"
#include "res://materials/world_map_terrain_pbr.gdshaderinc"
#ifdef GAF_WORLD_SPATIAL_TERRAIN
#include "res://materials/world_map_regional_sky.gdshaderinc"
#define GAF_TERRAIN_NIGHT_SKY
#include "res://materials/world_map_terrain_transport.gdshaderinc"
#include "res://materials/world_map_replay_bounce.gdshaderinc"
#endif
#if defined(GAF_WORLD_SPATIAL_TERRAIN) || defined(GAF_PORTABLE_SOLES)
#include "res://materials/world_map_player_contact.gdshaderinc"
#endif
#ifndef GAF_WORLD_SPATIAL_TERRAIN
#include "res://materials/world_map_ledge_occlusion.gdshaderinc"
#endif
#include "res://materials/world_map_local_diffuse.gdshaderinc"
#ifdef GAF_WORLD_PORTABLE_IRRADIANCE
#include "res://materials/world_map_portable_irradiance.gdshaderinc"
#endif
#ifdef GAF_WORLD_GROUND_BOUNCE
#include "res://materials/world_map_ground_bounce.gdshaderinc"
#endif
#ifdef GAF_WORLD_CANOPY
#include "res://materials/world_map_canopy.gdshaderinc"
#endif
varying float surface_top;
varying vec3 surface_normal;
#ifdef GAF_WORLD_TERRAIN_SKY
varying float terrain_sky_factor;
#endif

// Only occluding chunks use this material. All other chunks use their imports.
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform sampler2D smooth_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform bool smooth_sampling = false;
uniform bool use_albedo_texture = false;
uniform bool use_vertex_color = false;
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform float native_roughness = 1.0;
uniform float native_metallic = 0.0;
// Match the opaque shader: unset ShaderMaterial parameters are null when copied.
uniform float native_specular = 0.0;

void vertex() {
#ifdef GAF_WORLD_PORTABLE_IRRADIANCE
	gaf_portable_sky_transfer = CUSTOM1.rgb;
#endif
#ifdef GAF_WORLD_SPATIAL_TERRAIN
	vec3 world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	int receiver = int(CUSTOM1.a);
	vec3 sky = gaf_regional_sky(CUSTOM1.rgb, terrain_ambient_tint, world_point.xz, receiver);
	terrain_canopy_sky = gaf_spruce_sky(world_point, INV_VIEW_MATRIX[3].xyz);
	float canopy = gaf_ground_canopy_sky(terrain_canopy_sky);
	terrain_sky_light = sky * canopy;
	terrain_night_sky_light = gaf_night_sky(sky, receiver) * canopy;
	terrain_day_bounce = gaf_day_bounce(receiver);
	stone_diffuse_log = gaf_stone_diffuse_sample(receiver, MODEL_NORMAL_MATRIX * NORMAL);
	stone_twilight_factor = gaf_stone_twilight_sample(receiver, (MODEL_NORMAL_MATRIX * NORMAL).y);
	terrain_sun_bounce = CUSTOM2.rgb;
#endif
#ifdef GAF_WORLD_TERRAIN_SKY
	terrain_sky_factor = CUSTOM0.x;
#endif
	cutaway_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	surface_top=(MODEL_NORMAL_MATRIX*NORMAL).y;
	surface_normal=MODEL_NORMAL_MATRIX*NORMAL;
}

#ifdef GAF_WORLD_DIRECT_CLOUD
#define GAF_WORLD_BURLEY
#include "res://materials/world_map_direct_cloud.gdshaderinc"
#endif

#include "res://materials/world_map_player_opening.gdshaderinc"

// Pairs of lower / upper bounds. A zero strength terminates the list.
uniform vec4 sightline_boxes[16];

float exterior_strength(vec3 owner, vec4 low, vec4 high) {
	return all(greaterThanEqual(owner, low.xyz)) && all(lessThan(owner, high.xyz)) ? low.w : 0.0;
}

float terrain_view(vec3 travel, vec3 axis, vec3 point, vec3 normal) {
	float body = gaf_player_opening(travel, axis);
	if (sightline_boxes[0].w > 0.0) {
		// Select the block owning this face, including the outermost wall.
		vec3 owner = point - normal * 0.08;
		float strength = 0.0;
		for (int i = 0; i < 16; i += 2) {
			vec4 low = sightline_boxes[i];
			if (low.w <= 0.0) break;
			strength = max(strength, exterior_strength(owner, low, sightline_boxes[i + 1]));
			if (strength >= 1.0) break;
		}
		if (strength > 0.0) return max(body, strength * gaf_exterior_view(travel, axis));
	}
	return body;
}

// Surfaces sharing a draw with the wall can contain the floor behind it.
// Resolve only solid receivers in the projected opening before translucent
// walls write depth. Keep identical lighting and UVs in both passes.
uniform bool cutaway_backing = false;
#include "res://materials/world_map_roof_opening.gdshaderinc"

void fragment() {
	float roof = 0.0;
	if (roof_min.w > 0.0 && PROJECTION_MATRIX[3][3] > 0.5) {
		vec3 d = cutaway_world - cutaway_start;
		vec3 axis = INV_VIEW_MATRIX[2].xyz;
		float depth = dot(d, axis);
		roof = roof_opening(cutaway_world, surface_normal, UV, depth, length(d - axis * depth));
		// Viewed from above, the underside of a closed voxel roof would
		// attenuate the opening twice if submitted before its top face.
		bool underside = axis.y > 0.0 && surface_normal.y < -0.99;
		if (roof >= 0.9999 || (roof > 0.0 && (cutaway_backing || underside))) {
			discard;
		}
	}
	if (cutaway_backing) {
		vec3 d = cutaway_world - cutaway_start;
		vec3 axis = INV_VIEW_MATRIX[2].xyz;
		vec3 plane = d - axis * dot(d, axis);
		if (PROJECTION_MATRIX[3][3] < 0.5 || dot(plane, plane) > (roof_min.w > 0.0 || sightline_boxes[0].w > 0.0 ? 11.0 : 3.35) || (cutaway_weight > 0.0 && terrain_view(d, axis, cutaway_world, surface_normal) > 0.0)) {
			discard;
		}
	}
#ifdef GAF_WORLD_GROUND_BOUNCE
	ground_reflection = ground_bounce(cutaway_world, normalize(surface_normal));
#endif
#ifdef GAF_WORLD_CANOPY
	vec2 contact = surface_top > 0.9 ? canopy_ao(cutaway_world) : vec2(1.0, CANOPY_DIRECT_AFFECT);
	AO = contact.x;
	AO_LIGHT_AFFECT = contact.y;
#endif
#ifdef GAF_WORLD_TERRAIN_SKY
	if (ground_grade == 3 && abs(surface_normal.y) < 0.1) {
		AO = clamp(terrain_sky_factor, 0.0, 1.0);
		AO_LIGHT_AFFECT = 0.0;
	}
#endif
	float path_edge_distance = 1.0;
	vec4 color = albedo_tint;
	if (use_source_terrain) {
		ALBEDO = source_terrain_color(cutaway_world, surface_normal, path_edge_distance);
	} else {
		if (use_albedo_texture) color *= smooth_sampling ? texture(smooth_atlas, UV) : texture(atlas, UV);
		if (use_vertex_color) color *= COLOR;
		ALBEDO = shade_world_surface(color.rgb, cutaway_world, surface_top);
#ifdef GAF_WORLD_MEADOW
		if (!IN_SHADOW_PASS) ALBEDO = meadow_surface(ALBEDO, cutaway_world, surface_normal,
			meadow_step_height(PROJECTION_MATRIX,VIEW_MATRIX[1].xyz));
#endif
		ALBEDO = grade_stone_twilight(grade_night_path(ALBEDO, surface_top));
	}
#ifdef GAF_WORLD_SPATIAL_TERRAIN
	float dawn_turf = 0.0;
	if (gaf_dawn_turf_color > 0.0 && use_source_terrain && (ground_grade == 1 || ground_grade == 2) && surface_top > .998) {
		dawn_turf = gaf_dawn_turf_weight(cutaway_world, CAMERA_POSITION_WORLD) * gaf_dawn_turf_coverage(ALBEDO);
		ALBEDO = gaf_dawn_turf_chroma(ALBEDO, vec3(1.68, 1.0, 2.37), 0.68 * dawn_turf);
	}
#endif
	vec3 outline_ray = PROJECTION_MATRIX[3][3] > 0.5 ? -INV_VIEW_MATRIX[2].xyz : normalize(cutaway_world - CAMERA_POSITION_WORLD);
	ALBEDO *= terrain_outline(cutaway_world, surface_normal, outline_ray);
#ifdef GAF_WORLD_DIRECT_CLOUD
	cloud_transmission=world_cloud_shade(cutaway_world);
#else
	ALBEDO*=world_cloud_shade(cutaway_world);
#endif
	float receiver_contact=terrain_contact_shade(cutaway_world,surface_normal);
#ifdef GAF_WORLD_SPATIAL_TERRAIN
	terrain_direct_contact=terrain_colored_visibility ? 1.0 : receiver_contact;
	terrain_stone_foot = gaf_stone_foot_mask(cutaway_world, surface_normal);
#else
	vec2 tread = portable_tread_contact(surface_normal, receiver_contact);
	ALBEDO *= tread.x;
#endif
	// Chunk bounds include low ground beside high walls. Fade only above the
	// player's lower body; otherwise transparent floor exposes buried faces and
	// draws a rectangular seam where the neighbouring chunk stays opaque.
	if (cutaway_enabled && PROJECTION_MATRIX[3][3] > 0.5) {
		float coverage = terrain_view(cutaway_world - cutaway_start, INV_VIEW_MATRIX[2].xyz, cutaway_world, surface_normal);
		ALPHA = color.a * (1.0 - max(roof, 0.965 * coverage * cutaway_weight));
	} else {
		float wall_height = smoothstep(cutaway_start.y - 0.3, cutaway_start.y + 0.3, cutaway_world.y);
		ALPHA = color.a * mix(1.0, cliff_visibility(), wall_height);
	}
	vec2 packed_pbr=terrain_pbr(UV);
	ROUGHNESS = native_roughness*packed_pbr.y;
	METALLIC = native_metallic*packed_pbr.x;
	SPECULAR = native_specular;
	EMISSION=terrain_emission(UV);
#ifdef GAF_WORLD_SPATIAL_TERRAIN
	float sole = surface_normal.y > 0.9 ? gaf_player_contact(cutaway_world, CAMERA_POSITION_WORLD) : 1.0;
#ifdef GAF_WORLD_DIRECT_CLOUD
	stone_sunset_position = cutaway_world.xz;
#endif
	vec3 receiver_visibility = terrain_colored_visibility ? terrain_contact_response(ALBEDO, receiver_contact) : vec3(1.0);
	if (gaf_diffuse_opening.w > 0.0 || (ground_grade == 3 && max(gaf_stone_shade_fill.w, gaf_sheltered_stone_return) > 0.0)) {
		terrain_opening_incident = terrain_opening_fill(receiver_visibility, sole);
	}
	vec3 path_sky_excess;
	vec2 path_sky_chroma_delta;
	vec3 diffuse_fill = terrain_indirect(ALBEDO,METALLIC,AO,cloud_transmission,receiver_visibility,surface_top,CAMERA_POSITION_WORLD,cutaway_world,receiver_contact,path_sky_excess,path_sky_chroma_delta)*sole;
	vec3 local_diffuse = gaf_local_diffuse(diffuse_fill, cutaway_world, surface_normal);
#ifdef GAF_WORLD_DIRECT_CLOUD
	terrain_canopy_ground_ev = 0.0;
	terrain_canopy_incident = vec4(0.0);
	if (path_sky_excess.g > 0.0 || path_sky_chroma_delta.x > 0.0) {
		terrain_canopy_incident = vec4(path_sky_excess * (sole * source_path_shade_weight(path_edge_distance)), -1.0 - max(path_sky_chroma_delta.x,0.0)*sole);
		terrain_canopy_ground_ev = path_sky_chroma_delta.y * sole;
	} else if (use_source_terrain && (ground_grade == 1 || ground_grade == 2) && surface_top > .998) {
		terrain_canopy_incident.w = gaf_near_wall_turf(stone_sunset_position, ALBEDO);
		if (gaf_canopy_ground_fill.x > 0.0 && terrain_canopy_sky < 1.0) {
			float turf = smoothstep(1.04, 1.20, ALBEDO.g / max(ALBEDO.r, .0001)) *
				smoothstep(1.12, 1.35, ALBEDO.g / max(ALBEDO.b, .0001));
			terrain_canopy_ground_ev = turf * gaf_canopy_ground_ev(gaf_ground_canopy_sky(terrain_canopy_sky));
		}
		if (terrain_canopy_ground_ev != 0.0 || (terrain_canopy_incident.w > 0.0 && gaf_near_wall_fill.z > 0.0)) {
			terrain_canopy_incident.rgb = local_diffuse / max(ALBEDO, vec3(.001));
		}
	}
#endif
	vec3 turf_diffuse = gaf_canopy_turf_diffuse(local_diffuse, ALBEDO, surface_top);
	EMISSION += gaf_dawn_turf_chroma(turf_diffuse, vec3(1.42, 1.0, .65), .55 * dawn_turf);
	EMISSION+=ALBEDO*(1.0-METALLIC)*gaf_replay_incident(cutaway_world,surface_normal)*receiver_contact*sole;
	if (terrain_rough_reflection) {
		vec3 reflected = terrain_reflected(normalize(NORMAL), normalize(VIEW), ROUGHNESS, AO, cloud_transmission, receiver_contact, native_specular);
		EMISSION += gaf_terrain_reflection_balance(reflected, diffuse_fill, ALBEDO, surface_top);
	}
#else
	float ledge_visibility = portable_ledge_visibility(cutaway_world, surface_normal) * tread.y;
	if (ledge_visibility != 1.0) AO_LIGHT_AFFECT = 0.0;
	AO *= ledge_visibility;
#ifdef GAF_PORTABLE_SOLES
	// Apply before diffuse bounce. Keep unlit emission and fog independent.
	if (surface_normal.y > 0.9) {
		ALBEDO *= gaf_player_contact(cutaway_world, CAMERA_POSITION_WORLD);
	}
#endif
#ifdef GAF_WORLD_PORTABLE_IRRADIANCE
	float local_visibility = gaf_apply_portable_sky(ALBEDO, METALLIC, surface_normal, AO, AO_LIGHT_AFFECT, EMISSION);
#else
	float local_visibility = AO;
#endif
	EMISSION += gaf_local_environment_delta(ALBEDO, METALLIC, cutaway_world, surface_normal) * local_visibility;
#endif
#ifdef GAF_SHARED_MIST
	FOG=gaf_surface_mist(SCREEN_UV,-VERTEX.z,INV_VIEW_MATRIX[3].xyz,-INV_VIEW_MATRIX[2].xyz,vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]));
#endif
}
