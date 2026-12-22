#include "res://materials/world_map_far_terrain_shadow.gdshaderinc"
#include "res://materials/world_map_point_kernel.gdshaderinc"
#include "res://materials/world_map_sun_opening.gdshaderinc"
// Original WorldMap direct-light response. Godot still resolves ambient, fog and shadows.
varying float cloud_transmission;
#ifdef GAF_WORLD_CANOPY_DIRECT_SOFTNESS
uniform vec4 canopy_direct = vec4(0.0);
varying float canopy_direct_coverage;
#endif
#ifdef GAF_WORLD_SPATIAL_TERRAIN
global uniform float gaf_stone_shade_reach;
global uniform vec2 gaf_stone_top_shadow_fill;
global uniform float gaf_stone_tread_overcast_mix;
global uniform float gaf_stone_tread_sky_headroom;
global uniform float gaf_stone_tread_local_sky_scale;
#include "res://materials/world_map_stone_shelf.gdshaderinc"
global uniform float gaf_projected_shadow_fill;
global uniform float gaf_stone_wall_shadow_fill;
global uniform float gaf_stone_wall_return;
global uniform vec4 gaf_stone_sunset_region;
global uniform vec4 gaf_stone_sunset_beam;
global uniform vec4 gaf_stone_sun_warmth;
global uniform vec4 gaf_stone_sun_spectrum;
global uniform vec2 gaf_path_sun_response;
global uniform vec2 gaf_path_sun_core;
global uniform vec4 gaf_path_sun_core_direction;
global uniform vec4 gaf_path_projector_lift;
global uniform vec4 gaf_stone_projector_lift;
global uniform float gaf_stone_top_sun_gain;
varying vec2 stone_sunset_position;
varying float terrain_canopy_ground_ev;
global uniform float gaf_canopy_terrain_contrast;
global uniform float gaf_canopy_opening_trim;
global uniform float gaf_canopy_shadow_fill_redistribution;
// Turf uses the fourth component for near-wall coverage.
// Warm paths set it to -1 minus the red chroma delta and store blue in terrain_canopy_ground_ev.
// Their RGB incident light remains the excess used by the cast-shadow correction.
varying vec4 terrain_canopy_incident;

#endif
#ifdef GAF_WORLD_OPAQUE_FOLIAGE
#define GAF_WORLD_FOLIAGE_LOBE_ONLY
#include "res://materials/world_map_foliage_light.gdshaderinc"
uniform float foliage_transmission = 0.185;
#endif

#ifdef GAF_WORLD_BURLEY
float world_cloud_fresnel(float cosine) {
	float complement = 1.0 - cosine;
	float square = complement * complement;
	return square * square * complement;
}
#endif

void light() {
	float shadow_attenuation = GAF_RESOLVE_TERRAIN_SHADOW;
	float point_transfer=gaf_point_transfer(LIGHT_IS_DIRECTIONAL,LIGHT,SCREEN_UV,FRAGCOORD.z,INV_PROJECTION_MATRIX,INV_VIEW_MATRIX,LIGHT_COLOR.b);
	float point_attenuation=shadow_attenuation*point_transfer;
	float direct_opening_gain = gaf_opening_gain(LIGHT_IS_DIRECTIONAL, shadow_attenuation * cloud_transmission);
	vec3 key_color = LIGHT_COLOR * direct_opening_gain;
#ifdef GAF_WORLD_CANOPY_DIRECT_SOFTNESS
	if (LIGHT_IS_DIRECTIONAL && canopy_direct_coverage > 0.0 &&
			dot(mat3(INV_VIEW_MATRIX) * LIGHT, canopy_direct.xyz) > 0.9999) {
		key_color *= 1.0 - canopy_direct.w * canopy_direct_coverage;
	}
#endif
#ifdef GAF_WORLD_GROUND_BOUNCE
	vec3 source_direction = normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz);
	if (LIGHT_IS_DIRECTIONAL && dot(source_direction, ground_bounce_direction) > 0.9999) {
		// Source radiance was baked with unit white sun. Current light color,
		// energy and shared local cloud modulation apply exactly once here.
		DIFFUSE_LIGHT += LIGHT_COLOR * (ground_reflection * cloud_transmission / PI);
	}
#endif
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
#ifdef GAF_WORLD_SPATIAL_TERRAIN
	float ground_fill = 1.0;
	if (LIGHT_IS_DIRECTIONAL && surface_top > .998
			&& max(gaf_ground_shadow_fill_reduction.x, gaf_ground_shadow_fill_reduction.y) > 0.0) {
		if (ground_grade == 3) {
			ground_fill = gaf_ground_shadow_fill_multiplier(gaf_ground_shadow_fill_reduction.y, shadow_attenuation);
		} else if ((ground_grade == 1 || ground_grade == 2)
				&& ALBEDO.g > ALBEDO.r * 1.22 && ALBEDO.g > ALBEDO.b * 1.35) {
			ground_fill = gaf_ground_shadow_fill_multiplier(gaf_ground_shadow_fill_reduction.x, shadow_attenuation);
		}
	}
	if (gaf_path_shade_sky.w > 0.0 && terrain_canopy_incident.w < 0.0
			&& LIGHT_IS_DIRECTIONAL && shadow_attenuation < .52
			&& dot(mat3(INV_VIEW_MATRIX) * LIGHT, gaf_path_shade_sky.xyz) > .9999
			&& distance(INV_VIEW_MATRIX[3].xyz, gaf_point_kernel_camera) <= .005) {
		float cast_shade = 1.0 - smoothstep(.04, .52, shadow_attenuation);
		DIFFUSE_LIGHT -= terrain_canopy_incident.rgb * (cast_shade * gaf_path_shade_sky.w);
	}
	if (gaf_path_sky_chroma.w > 0.0 && terrain_canopy_incident.w < -1.0 && LIGHT_IS_DIRECTIONAL &&
			dot(mat3(INV_VIEW_MATRIX) * LIGHT, gaf_path_sky_chroma.xyz) > .9999 &&
			distance(INV_VIEW_MATRIX[3].xyz, gaf_point_kernel_camera) <= .005) {
		float red = -1.0 - terrain_canopy_incident.w;
		float blue = terrain_canopy_ground_ev;
		vec3 weights = ALBEDO * vec3(.2126,.7152,.0722);
		float green = -(red * weights.r + blue * weights.b) / max(weights.g,.00001);
		float passage = smoothstep(.57, .89, shadow_attenuation * cloud_transmission);
		DIFFUSE_LIGHT += vec3(red, green, blue) * (passage * gaf_path_sky_chroma.w);
	}
	float path_weight = 0.0;
	float path_core_weight = 0.0;
	float path_transmission_gain = 1.0;
	if (LIGHT_IS_DIRECTIONAL && ground_grade == 2 && surface_top > .998 && use_source_terrain
			&& (dot(gaf_path_sun_response + gaf_path_sun_core, vec2(1.0)) > 0.0 || gaf_path_projector_lift.w > 0.0)
			&& distance(INV_VIEW_MATRIX[3].xyz, gaf_point_kernel_camera) <= .005) {
		// Match the dirt part of the blended shoulder and keep the neighboring grass.
		float dirt = smoothstep(1.02, 1.22, ALBEDO.r / max(ALBEDO.g, .0001));
		vec3 world_key = mat3(INV_VIEW_MATRIX) * LIGHT;
		if (dot(world_key, gaf_shadow_diffuse_sun.xyz) > .9999) {
			path_weight = dirt;
			ground_fill *= gaf_ground_shadow_fill_multiplier(path_weight * gaf_path_sun_response.x, shadow_attenuation);
		}
		if (dot(world_key, gaf_path_sun_core_direction.xyz) > .9999) {
			path_core_weight = dirt;
		}
		if (gaf_path_projector_lift.w > 0.0 && dot(world_key, gaf_path_projector_lift.xyz) > .9999) {
			float opening = smoothstep(.72, .97, shadow_attenuation);
			float projected_margin = smoothstep(.36, .60, cloud_transmission);
			path_transmission_gain += gaf_path_projector_lift.w * dirt * opening * projected_margin * (1.0 - cloud_transmission);
		}
	}
	float fill_transmission = cloud_transmission;
	if (gaf_projected_shadow_fill > 0.0 && gaf_projected_sun_strength > 0.0 &&
			LIGHT_IS_DIRECTIONAL && use_source_terrain && surface_top > .998 &&
			(ground_grade == 1 || ground_grade == 2) && shadow_attenuation > .64) {
		// The projection reduces the beam. Fill in geometric shade keeps the existing response.
		float turf = smoothstep(1.04, 1.20, ALBEDO.g / max(ALBEDO.r, .0001)) *
			smoothstep(1.12, 1.35, ALBEDO.g / max(ALBEDO.b, .0001));
		float opening = smoothstep(.64, .90, shadow_attenuation);
		float projected = smoothstep(0.0, .15, gaf_projected_sun_strength);
		fill_transmission = mix(cloud_transmission, 1.0, gaf_projected_shadow_fill * opening * turf * projected);
	}
	vec3 shadow_diffuse = gaf_shadow_diffuse(LIGHT_IS_DIRECTIONAL, LIGHT, INV_VIEW_MATRIX,
		shadow_attenuation, fill_transmission, nl, terrain_direct_contact);
	if (terrain_stone_foot > 0.0 && shadow_diffuse.g > 0.0) {
		float shade = 1.0 - smoothstep(.03, .30, shadow_attenuation * nl);
		shadow_diffuse *= 1.0 - gaf_stone_foot_fill * terrain_stone_foot * shade;
	}
	if (ground_grade == 3 && use_source_terrain && surface_top > .998 && shadow_diffuse.g > 0.0 &&
			gaf_stone_top_shadow_fill.x > 0.0) {
		// Follow the existing sky field so sheltered shelves receive less supplemental fill.
		float sky = dot(terrain_sky_light * terrain_ambient_tint * terrain_ambient_scale, vec3(.2126, .7152, .0722));
		float pivot = gaf_stone_top_shadow_fill.y;
		float openness = smoothstep(pivot * .72, pivot * 1.16, sky);
		float shadow = 1.0 - smoothstep(.06, .45, shadow_attenuation);
		shadow_diffuse *= 1.0 + mix(-.62, .36, openness) * gaf_stone_top_shadow_fill.x * shadow;
	}
	if (gaf_stone_wall_shadow_fill > 0.0 && ground_grade == 3 &&
			abs(surface_top) < .1 && shadow_diffuse.g > 0.0) {
		// The common Sun fill can otherwise be stronger in cast shade than on an adjacent open wall.
		float inner_shadow = 1.0 - smoothstep(.025, .50, shadow_attenuation);
		shadow_diffuse *= 1.0 - gaf_stone_wall_shadow_fill * inner_shadow;
	}
	if (gaf_grass_terrace_shadow_state.z > 0.0 && shadow_diffuse.g > 0.0 &&
			shadow_attenuation < .58 && use_source_terrain && (ground_grade == 1 || ground_grade == 2) && surface_top > .998) {
		float green = smoothstep(1.04, 1.20, ALBEDO.g / max(ALBEDO.r, .0001)) *
			smoothstep(1.12, 1.35, ALBEDO.g / max(ALBEDO.b, .0001));
		float weight = gaf_terrace_shadow_weight(shadow_attenuation) * green;
		shadow_diffuse *= mix(1.0, gaf_terrace_shadow_fill(stone_sunset_position), weight);
	}
	vec2 canopy_delta = vec2(0.0);
	if (terrain_canopy_incident.w >= 0.0 && gaf_canopy_ground_fill.x > 0.0 && terrain_canopy_ground_ev != 0.0) {
		// Positive diffuse return at a canopy opening fades across the penumbra.
		// Preserve the existing response in the canopy interior.
		const float return_end = .75;
		bool opening = terrain_canopy_ground_ev > 0.0;
		bool shadow_fill = shadow_diffuse.g > 0.0;
		bool key = LIGHT_IS_DIRECTIONAL && gaf_shadow_diffuse_sun.w > 0.0 &&
			dot(mat3(INV_VIEW_MATRIX) * LIGHT, gaf_shadow_diffuse_sun.xyz) > .9999 &&
			distance(INV_VIEW_MATRIX[3].xyz, gaf_point_kernel_camera) <= .005;
		if ((opening && shadow_attenuation < return_end && (shadow_fill || key)) ||
				(!opening && shadow_attenuation < .58 && shadow_fill)) {
			float visibility = opening ? 0.0 : shadow_attenuation;
			canopy_delta = gaf_canopy_ground_delta(terrain_canopy_ground_ev, visibility);
			if (gaf_canopy_terrain_contrast > 1.0) {
				// Bound the added contrast where the moving key shadow changes coverage.
				vec2 boosted = gaf_canopy_ground_delta(terrain_canopy_ground_ev * gaf_canopy_terrain_contrast, visibility);
				canopy_delta += clamp(boosted - canopy_delta, vec2(-.13), vec2(.13));
			}
			if (opening) {
				canopy_delta *= 1.0 - shadow_attenuation / return_end;
			}
			if (shadow_fill && shadow_attenuation < .47) {
				// Shaded turf receives more diffuse fill than the blades above it.
				float coverage = 1.0 - smoothstep(.74, .94, terrain_canopy_sky);
				float cast_shade = 1.0 - smoothstep(.065, .47, shadow_attenuation);
				float phase = min(gaf_canopy_ground_fill.x / .75, 1.0);
				canopy_delta.x -= .12 * coverage * cast_shade * phase;
			}
			if (opening && canopy_delta.x > 0.0 && gaf_canopy_opening_trim > 0.0) {
				// Limit the extra edge return in cast shade while keeping the canopy's dark interior.
				float cast_shade = 1.0 - smoothstep(.045, .42, shadow_attenuation);
				canopy_delta.x *= 1.0 - gaf_canopy_opening_trim * cast_shade;
			}
		}
	}
	if (gaf_canopy_shadow_fill_redistribution > 0.0 && shadow_diffuse.g > 0.0 &&
			use_source_terrain && surface_top > .998 && (ground_grade == 1 || ground_grade == 2)) {
		// The shared shadow fill follows local sky access inside the canopy.
		float turf = smoothstep(1.04, 1.20, ALBEDO.g / max(ALBEDO.r, .0001)) *
			smoothstep(1.12, 1.35, ALBEDO.g / max(ALBEDO.b, .0001));
		float canopy = 1.0 - smoothstep(.94, 1.0, terrain_canopy_sky);
		float balance = smoothstep(.62, .94, terrain_canopy_sky) - .50;
		canopy_delta.y += gaf_canopy_shadow_fill_redistribution * balance * canopy * turf;
	}
	float shade_fill_scale = 1.0;
	if (gaf_turf_cast_shade_fill.x > 0.0 && shadow_diffuse.g > 0.0 &&
			shadow_attenuation < .47 && use_source_terrain && surface_top > .998 &&
			(ground_grade == 1 || ground_grade == 2) && terrain_canopy_incident.w >= 0.0) {
		float turf = smoothstep(1.04, 1.20, ALBEDO.g / max(ALBEDO.r, .0001)) *
			smoothstep(1.12, 1.35, ALBEDO.g / max(ALBEDO.b, .0001));
		shade_fill_scale -= turf * gaf_turf_cast_shade_fill.x *
			gaf_turf_open_cast_shade(shadow_attenuation, terrain_canopy_sky, terrain_canopy_incident.w);
	}
	DIFFUSE_LIGHT += shadow_diffuse * (ground_fill * (1.0 + canopy_delta.y) * shade_fill_scale);
	DIFFUSE_LIGHT += terrain_canopy_incident.rgb * canopy_delta.x;
	if (terrain_canopy_incident.w > 0.0 && shadow_diffuse.g > 0.0 && shadow_attenuation < .58) {
		float coverage = terrain_canopy_incident.w * gaf_terrace_shadow_weight(shadow_attenuation);
		vec3 reduction = gaf_near_wall_fill.w * shadow_diffuse * ground_fill + gaf_near_wall_fill.z * terrain_canopy_incident.rgb;
		DIFFUSE_LIGHT -= reduction * coverage;
	}
	// The same directional light and shadow term shape both the original key and the warmth.
	if (ground_grade == 3 && LIGHT_IS_DIRECTIONAL && gaf_stone_sun_warmth.w > 0.0
			&& dot(mat3(INV_VIEW_MATRIX) * LIGHT, gaf_stone_sun_warmth.xyz) > 0.9999
			&& distance(INV_VIEW_MATRIX[3].xyz, gaf_point_kernel_camera) <= 0.005) {
		float open_sun = smoothstep(.38, .91, shadow_attenuation * cloud_transmission);
		float facing = smoothstep(.08, .43, nl);
		vec3 warm_key = key_color * (1.0 + gaf_stone_sun_warmth.w * open_sun * facing * gaf_stone_sun_spectrum.rgb);
		if (gaf_stone_sun_spectrum.a > 0.0) {
			const vec3 luma = vec3(.2126, .7152, .0722);
			float relative_luma = dot(key_color, luma) / max(dot(warm_key, luma), 0.00001);
			warm_key *= mix(1.0, relative_luma, gaf_stone_sun_spectrum.a);
		}
		key_color = warm_key;
	}
	if (ground_grade == 3 && LIGHT_IS_DIRECTIONAL && gaf_stone_sunset_beam.w > 0.0
			&& dot(mat3(INV_VIEW_MATRIX) * LIGHT, gaf_stone_sunset_beam.xyz) > 0.9999
			&& distance(INV_VIEW_MATRIX[3].xyz, gaf_point_kernel_camera) <= 0.005) {
		vec2 offset = (stone_sunset_position - gaf_stone_sunset_region.xy) / gaf_stone_sunset_region.zw;
		float region = 1.0 - smoothstep(0.08, 1.0, dot(offset, offset));
		float direct = smoothstep(0.16, 0.80, shadow_attenuation) * smoothstep(0.09, 0.45, nl);
		key_color *= 1.0 - gaf_stone_sunset_beam.w * region * direct;
	}
	if (ground_grade == 3 && LIGHT_IS_DIRECTIONAL &&
		max(gaf_stone_shade_fill.w, max(gaf_stone_wall_return, gaf_sheltered_stone_return)) > 0.0 &&
		max(LIGHT_COLOR.r, max(LIGHT_COLOR.g, LIGHT_COLOR.b)) > 0.0 &&
		dot(mat3(INV_VIEW_MATRIX) * LIGHT, gaf_stone_shade_fill.xyz) > 0.9999 &&
		distance(INV_VIEW_MATRIX[3].xyz, gaf_point_kernel_camera) <= 0.005) {
		float shade = 1.0 - smoothstep(.04, .68, shadow_attenuation);
		if (use_source_terrain && surface_top > .998 && gaf_stone_top_shadow_fill.x > 0.0) {
			// Open treads retain more diffuse sky than their neighboring risers.
			// Cap the return against the direct beam so it fades smoothly out of cast shade.
			vec3 sky_return = terrain_opening_incident * (.46 * min(gaf_stone_top_shadow_fill.x, 1.0));
			vec3 direct_room = key_color * (.27 * nl * cloud_transmission * terrain_direct_contact / PI);
			float cast_shade = 1.0 - smoothstep(.08, .66, shadow_attenuation);
			if (cast_shade > 0.0) {
				float shelf = gaf_stone_shelf_multiplier(stone_sunset_position);
				float sky_scale = mix(gaf_stone_tread_local_sky_scale, 1.0, smoothstep(1.0, 1.04, shelf));
				sky_return *= shelf * sky_scale;
				if (gaf_stone_tread_sky_headroom > 0.0) {
					// Exposed treads retain some diffuse sky when the direct beam is weak.
					float opening = smoothstep(1.005, 1.032, shelf);
					float weight = gaf_stone_tread_sky_headroom * opening;
					direct_room = max(direct_room, weight * sky_return);
				}
			}
			vec3 tread_return = min(sky_return, direct_room);
			if (gaf_stone_tread_overcast_mix > 0.0) {
				// Preserve more contrast between open and sheltered treads under heavy clouds.
				// Use the same beam limit so the return cannot overpower the clearing shadow.
				vec3 overcast_return = min(sky_return * .58, direct_room);
				tread_return = mix(tread_return, overcast_return, gaf_stone_tread_overcast_mix);
			}
			DIFFUSE_LIGHT += tread_return * cast_shade;
		}
		if (gaf_stone_shade_fill.w > 0.0) {
			// Use the receiver's existing sky and contact terms on sun-facing rock in shadow.
			float facing = smoothstep(.03, .38, nl);
			if (gaf_stone_shade_reach > 0.0) {
				// Indirect fill can reach a face even when it points away from the sun.
				float open_sky = smoothstep(.45, .97, terrain_canopy_sky);
				facing = mix(facing, max(facing, .48 + .22 * open_sky), gaf_stone_shade_reach);
			}
			vec3 sky = terrain_opening_incident;
			vec3 fill = mix(sky, vec3(dot(sky, vec3(.2126, .7152, .0722))), .40);
			DIFFUSE_LIGHT += fill * (facing * shade * gaf_stone_shade_fill.w * ground_fill);
		}
#ifdef GAF_TERRAIN_NIGHT_SKY
		if (max(gaf_stone_wall_return, gaf_sheltered_stone_return) > 0.0 && shade > 0.0) {
			// Use the map's directional diffuse cache while protecting flat tops and direct light.
			const vec3 luma = vec3(.2126, .7152, .0722);
			float wall = 1.0 - smoothstep(.06, .25, abs((mat3(INV_VIEW_MATRIX) * NORMAL).y));
			vec3 source = terrain_day_bounce * cloud_transmission;
			float source_y = dot(source, luma);
			if (gaf_stone_wall_return > 0.0) {
				vec3 returned = mix(source, vec3(source_y), .30);
				DIFFUSE_LIGHT += returned * terrain_direct_contact * (wall * shade * gaf_stone_wall_return);
			}
			if (gaf_sheltered_stone_return > 0.0 && wall > 0.0 && shadow_attenuation < .36) {
				// Fill the part of the shaded receiver's sky contribution that lacks a
				// directional return. Preserve contrast where the baked return is already strong.
				vec3 sky = terrain_opening_incident;
				float sky_y = dot(sky, luma);
				float existing_return = source_y * (1.0 + gaf_stone_wall_return * shade);
				float gap = max(.72 * sky_y - existing_return, 0.0);
				vec3 tint = mix(vec3(1.0), sky / max(sky_y, .00001), .45);
				float inner_shade = 1.0 - smoothstep(.035, .36, shadow_attenuation);
				float recovery = min(gap * gaf_sheltered_stone_return, .085);
				DIFFUSE_LIGHT += tint * (recovery * wall * inner_shade * terrain_direct_contact);
			}
		}
#endif
	}
	float opening_fill = gaf_diffuse_opening_weight(LIGHT_IS_DIRECTIONAL, LIGHT, LIGHT_COLOR, INV_VIEW_MATRIX, shadow_attenuation * cloud_transmission);
	if (opening_fill > 0.0) {
		DIFFUSE_LIGHT += terrain_opening_incident * (opening_fill * smoothstep(0.0, 0.22, nl));
	}
#endif
#ifdef GAF_WORLD_OPAQUE_FOLIAGE
	if (LIGHT_IS_DIRECTIONAL) {
		vec3 response = world_foliage_lobe(NORMAL, LIGHT, VIEW, nl, 1.0, foliage_transmission);
		DIFFUSE_LIGHT += response * key_color * (point_attenuation * cloud_transmission / PI);
	}
#endif
#ifdef GAF_WORLD_SPATIAL_TERRAIN
	// Indirect fill above still applies when the direct beam is fully blocked.
	if (nl > 0.0 && point_attenuation != 0.0 && (!LIGHT_IS_DIRECTIONAL || cloud_transmission != 0.0)) {
#else
	if (nl > 0.0) {
#endif
		vec3 incident = key_color * (point_attenuation * nl / PI);
#ifdef GAF_WORLD_SPATIAL_TERRAIN
		incident*=terrain_direct_contact;
#endif
		if (LIGHT_IS_DIRECTIONAL) incident *= cloud_transmission;
#ifdef GAF_WORLD_TREE_IRRADIANCE
		if (twilight_leaf_lamp_shoulder > 0.0 && crown_local_lamp_receiver > 0.5
				&& point_transfer < 1.0 && gaf_is_player_point(LIGHT_IS_DIRECTIONAL, LIGHT_COLOR.b)) {
			incident *= gaf_leaf_lamp_gain(incident, twilight_leaf_lamp_shoulder);
		}
#endif
#ifdef GAF_WORLD_LEAF_BLOCK
		if (!LIGHT_IS_DIRECTIONAL && leaf_player_lamp.w > 0.0) {
			incident *= leaf_block_lamp_gain(incident, LIGHT, leaf_to_lamp);
		}
#endif
		vec3 diffuse_incident = incident;
#ifdef GAF_WORLD_SPATIAL_TERRAIN
		if (gaf_stone_top_sun_gain > 0.0 && LIGHT_IS_DIRECTIONAL && ground_grade == 3 &&
				surface_top > .998 && use_source_terrain &&
				dot(mat3(INV_VIEW_MATRIX) * LIGHT, gaf_stone_projector_lift.xyz) > .9999 &&
				distance(INV_VIEW_MATRIX[3].xyz, gaf_point_kernel_camera) <= .005) {
			// Ramp in after the dim shoulder so the shaded stone keeps its existing response.
			float beam = shadow_attenuation * cloud_transmission;
			diffuse_incident *= 1.0 + gaf_stone_top_sun_gain * smoothstep(.48, .88, beam);
		}
		if (gaf_stone_projector_lift.w > 0.0 && LIGHT_IS_DIRECTIONAL && ground_grade == 3 &&
				use_source_terrain && surface_top > .998 && shadow_attenuation > 0.0 &&
				gaf_projected_sun_strength > .05 &&
				dot(mat3(INV_VIEW_MATRIX) * LIGHT, gaf_stone_projector_lift.xyz) > .9999 &&
				distance(INV_VIEW_MATRIX[3].xyz, gaf_point_kernel_camera) <= .005) {
			// Geometry already attenuates the incident Sun. Let part of the projected
			// daylight response reach the penumbra without raising the open-light peak.
			if (cloud_transmission > .24 && cloud_transmission < .94) {
				float t = (cloud_transmission - .24) / .70;
				float shoulder = 4.0 * t * (1.0 - t);
				float penumbra_opening = mix(smoothstep(.80, .985, shadow_attenuation), 1.0, .55);
				float lift = .70 * gaf_stone_projector_lift.w * penumbra_opening * shoulder * shoulder;
				diffuse_incident *= 1.0 + lift / cloud_transmission;
			}
			if (shadow_attenuation < 1.0 && cloud_transmission > .60 && gaf_sun_opening_gain > 0.0) {
				float full_gain = gaf_opening_gain(true, cloud_transmission);
				float amount = min(gaf_stone_projector_lift.w * (.55 / .15), .55);
				diffuse_incident *= mix(1.0, full_gain / direct_opening_gain, amount);
			}
		}
		if (max(path_weight, path_core_weight) > 0.0 || path_transmission_gain > 1.0) {
			// Geometric visibility already attenuates the source. Carry some of the
			// path response into the penumbra, leaving deep shadow and open sun intact.
			float path_visibility = shadow_attenuation;
			if (gaf_path_sun_core_direction.w > 0.0 && path_core_weight > 0.0 &&
					shadow_attenuation > .06 && shadow_attenuation < 1.0 && cloud_transmission > .40) {
				float edge_response = gaf_path_sun_core_direction.w * smoothstep(.06, .40, shadow_attenuation)
					* smoothstep(.40, .60, cloud_transmission);
				path_visibility = mix(shadow_attenuation, 1.0, edge_response);
				float full_gain = gaf_opening_gain(true, cloud_transmission);
				diffuse_incident *= mix(1.0, full_gain / direct_opening_gain, edge_response * path_core_weight);
				if (gaf_path_projector_lift.w > 0.0 &&
						dot(mat3(INV_VIEW_MATRIX) * LIGHT, gaf_path_projector_lift.xyz) > .9999) {
					float opening_delta = smoothstep(.72, .97, path_visibility) - smoothstep(.72, .97, shadow_attenuation);
					float margin = smoothstep(.36, .60, cloud_transmission);
					path_transmission_gain += gaf_path_projector_lift.w * path_core_weight * margin
						* (1.0 - cloud_transmission) * opening_delta;
				}
			}
			float beam = path_visibility * cloud_transmission * path_transmission_gain;
			diffuse_incident *= path_transmission_gain;
			if (path_weight > 0.0) {
				// Redistribute the existing Sun response in the midrange.
				float edge = smoothstep(.12, .47, beam) * (1.0 - smoothstep(.62, .93, beam));
				diffuse_incident *= 1.0 + gaf_path_sun_response.y * (path_weight * edge);
			}
			if (path_core_weight > 0.0 && beam > .46) {
				// The warm key requires both an opening in the shadow and projected transmission.
				float core = path_core_weight * smoothstep(.46, .90, beam);
				vec3 warmth = gaf_diffuse_chroma_scale(ALBEDO, incident, vec3(1.38, 1.04, .72), gaf_path_sun_core.y * core);
				diffuse_incident *= warmth * (1.0 + gaf_path_sun_core.x * core);
			}
		}
#endif
#if defined(GAF_WORLD_SPATIAL_TERRAIN) || defined(GAF_WORLD_FLAT_TURF)
		if ((gaf_turf_sun_chroma.w > 0.0 || gaf_turf_shade_key.w > 0.0) && use_source_terrain && surface_top > 0.998 &&
				(ground_grade == 1 || ground_grade == 2) &&
				ALBEDO.g > ALBEDO.r * 1.22 && ALBEDO.g > ALBEDO.b * 1.35) {
			diffuse_incident *= gaf_turf_shade_scale(LIGHT_IS_DIRECTIONAL, LIGHT, INV_VIEW_MATRIX,
				shadow_attenuation, ALBEDO, incident);
			float tint = gaf_turf_sun_weight(LIGHT_IS_DIRECTIONAL, LIGHT, INV_VIEW_MATRIX, shadow_attenuation * cloud_transmission);
			if (tint > 0.0) {
				diffuse_incident *= gaf_diffuse_chroma_scale(ALBEDO, incident,
					vec3(gaf_turf_sun_lobe.x, 1.0, gaf_turf_sun_blue.x), tint) * (1.0 + gaf_turf_sun_lobe.z * tint);
			}
		}
		if (gaf_lantern_grass_tone > 0.0 && point_transfer < 1.0 && surface_top > 0.998 && ground_grade == 1
			&& gaf_is_player_point(LIGHT_IS_DIRECTIONAL,LIGHT_COLOR.b)) {
			// Only the green side of the grass/soil blend receives the turf correction.
			float turf = min(smoothstep(1.04,1.10,ALBEDO.g/max(ALBEDO.r,0.0001)),
				smoothstep(1.1,1.2,ALBEDO.g/max(ALBEDO.b,0.0001)));
			if (turf > 0.0) diffuse_incident *= gaf_diffuse_chroma_scale(ALBEDO,LIGHT_COLOR,
				vec3(1.489,1.0,1.479),turf*gaf_lantern_grass_tone);
		}
#endif
#ifdef GAF_WORLD_SPATIAL_TERRAIN
		if (gaf_projected_sun_contrast.w > 0.0 && surface_top > .998 && use_source_terrain) {
			float warm_ground = smoothstep(1.02, 1.22, ALBEDO.r / max(ALBEDO.g, .0001));
			float pivot = ground_grade == 3 ? .62 : mix(.58, .74, warm_ground);
			diffuse_incident *= gaf_projected_patch_scale(LIGHT_IS_DIRECTIONAL, LIGHT, INV_VIEW_MATRIX,
				cloud_transmission, shadow_attenuation, pivot);
		}
#endif
#ifdef GAF_WORLD_BURLEY
		float nv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
#ifdef GAF_WORLD_TERRAIN_PBR
		if(terrain_pbr_enabled)nv=max(nv,0.0001);
#endif
		vec3 half_vector = normalize(LIGHT + VIEW);
		float lh = clamp(dot(LIGHT, half_vector), 0.0, 1.0);
		if (METALLIC < 1.0) {
#ifndef GAF_WORLD_FORCE_LAMBERT
			float grazing = 2.0 * ROUGHNESS * lh * lh - 0.5;
			DIFFUSE_LIGHT += diffuse_incident * (1.0 + grazing * world_cloud_fresnel(nv))
				* (1.0 + grazing * world_cloud_fresnel(nl));
#else
			DIFFUSE_LIGHT += diffuse_incident;
#endif
		}
		// Isotropic GGX for the current opaque actor and matte terrain.
		if (ROUGHNESS > 0.0) {
			float alpha = ROUGHNESS * ROUGHNESS;
			float nh = clamp(dot(NORMAL, half_vector), 0.0, 1.0);
			float alpha_nh = nh * alpha;
			float distribution = alpha / max(1.0 - nh * nh + alpha_nh * alpha_nh, 0.000001);
			float visibility = min(0.5 / max(mix(2.0 * nl * nv, nl + nv, alpha), 0.000001), 1.0);
#ifdef GAF_WORLD_TERRAIN_PBR
			if(terrain_pbr_enabled)visibility=0.5/max(mix(2.0*nl*nv,nl+nv,alpha),0.000001);
#endif
			vec3 f0 = mix(vec3(0.16 * native_specular * native_specular), ALBEDO, METALLIC);
#ifdef GAF_WORLD_TERRAIN_PBR
			// Explicit source-motivated fit for canonical matte GAF blocks. The
			// authored material and its parameters are retained for comparison.
			if(terrain_dielectric_response && native_specular<=0.)f0=mix(vec3(.04),ALBEDO,METALLIC);
#endif
			float f90 = clamp(16.5 * (f0.r + f0.g + f0.b), METALLIC, 1.0);
			vec3 fresnel = mix(f0, vec3(f90), world_cloud_fresnel(lh));
			float distribution_squared=min(distribution*distribution,PI);
#ifdef GAF_WORLD_TERRAIN_PBR
			if(terrain_pbr_enabled)distribution_squared=distribution*distribution;
#endif
			SPECULAR_LIGHT += incident * fresnel * (distribution_squared * visibility * SPECULAR_AMOUNT);
		}
#else
		DIFFUSE_LIGHT += diffuse_incident;
#endif
	}
}
