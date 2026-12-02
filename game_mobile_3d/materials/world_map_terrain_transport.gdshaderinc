// Original baked GAF irradiance, terrain-only. No native source coefficients.
#include "res://materials/world_map_turf_ambient.gdshaderinc"
#include "res://materials/world_map_spruce_sky.gdshaderinc"
#include "res://materials/world_map_local_diffuse_field.gdshaderinc"
global uniform float gaf_stone_foot_fill;
global uniform vec4 gaf_path_shade_sky;
global uniform vec4 gaf_path_sky_chroma;
varying float terrain_stone_foot;
varying vec3 terrain_sky_light;

float gaf_stone_foot_mask(vec3 position, vec3 normal) {
	if (gaf_stone_foot_fill <= 0.0 || ground_grade != 3 || abs(normal.y) >= .1 ||
			!path_blending || !use_source_terrain) return 0.0;
	// Only the exposed floor at the riser's foot contributes. A freestanding
	// facade or a higher block behind this face cannot make a dark stripe.
	float floor_height = surface_height_at(position.xz + normal.xz * .028);
	float height = position.y - floor_height;
	return smoothstep(-.025, .015, height) * (1.0 - smoothstep(.03, .34, height));
}

varying float terrain_canopy_sky;
#ifdef GAF_TERRAIN_NIGHT_SKY
varying vec3 terrain_night_sky_light;
varying vec3 terrain_day_bounce;
varying float stone_diffuse_log;
uniform sampler2D stone_diffuse_field : filter_nearest, repeat_disable;
uniform float stone_diffuse_strength = 0.0;
uniform sampler2D stone_twilight_field : filter_nearest, repeat_disable;
uniform float stone_twilight_strength = 0.0;
uniform float stone_dusk_sky_chroma = 0.0;
varying float stone_twilight_factor;

float gaf_stone_twilight_sample(int receiver, float face_y) {
	if (stone_twilight_strength <= 0.0 || ground_grade != 3 || abs(face_y) >= .1) return 1.0;
	int width = textureSize(stone_twilight_field, 0).x;
	float ratio = .25 + texelFetch(stone_twilight_field, ivec2(receiver % width, receiver / width), 0).r;
	return mix(1.0, ratio, stone_twilight_strength);
}
uniform float night_stone_top_cool = 0.0;
uniform float night_stone_blue_softness = 0.0;
uniform float dawn_stone_sky_color = 0.0;
uniform float stone_day_sky = 0.0;
uniform vec2 stone_top_sky_gain = vec2(0.0);
uniform float stone_wall_sky = 0.0;
uniform float stone_wall_sky_balance = 0.0;
uniform float stone_bounce_focus = 0.0;
uniform float stone_bounce_limit = 0.0;

float gaf_stone_diffuse_sample(int receiver, vec3 world_normal) {
	if (stone_diffuse_strength <= 0.0 || ground_grade != 3 || abs(world_normal.y) >= 0.1) return 0.0;
	int width = textureSize(stone_diffuse_field, 0).x;
	ivec2 pixel = ivec2(receiver % width, receiver / width);
	// The map stores a bounded log2 ratio over connected coplanar terrain.
	return (texelFetch(stone_diffuse_field, pixel, 0).r * 255.0 - 128.0) * (0.45 / 127.0);
}
#endif
varying vec3 terrain_sun_bounce;
varying float terrain_direct_contact;
varying vec3 terrain_opening_incident;
global uniform vec4 gaf_stone_shade_fill;
global uniform float gaf_sheltered_stone_return;
uniform vec3 terrain_key_radiance=vec3(0);
uniform float terrain_ambient_scale=1.0;
uniform vec3 terrain_ambient_tint=vec3(1);
uniform bool terrain_colored_visibility=false;
// Independently expressed visibility fit, validated against the research oracle.
// Contact is our existing local geometry proxy, NOT a recovered bent-normal field.
vec3 terrain_contact_response(vec3 albedo,float contact){
	float open_fraction=clamp(contact,0.0,0.9990000128746033);
	float blocked=1.0-open_fraction;
	float single=open_fraction*(1.0+blocked/(2.0*sqrt(sqrt(blocked))));
	float returned=27.576936721801758*open_fraction*blocked*sqrt(blocked)
		*exp2(-4.813464164733887*sqrt(sqrt(open_fraction)));
	float return_ratio=returned/max(1.0-single,0.00001);
	vec3 reflectance=clamp(albedo,vec3(0.0),vec3(0.5));
	return vec3(single)+returned*reflectance/max(vec3(1.0)-(1.0-return_ratio)*reflectance,vec3(0.00001));
}
global uniform sampler2D gaf_directional_ground_sky : filter_linear, repeat_disable;
global uniform vec4 gaf_directional_ground_rect;
global uniform vec2 gaf_directional_ground_height;
global uniform float gaf_canopy_turf_diffuse_warmth;

vec3 gaf_canopy_turf_diffuse(vec3 diffuse_light, vec3 albedo, float face_y) {
	if (gaf_canopy_turf_diffuse_warmth <= 0.0 || !use_source_terrain || face_y <= .998 ||
			(ground_grade != 1 && ground_grade != 2) || terrain_canopy_sky >= .96) return diffuse_light;
	float canopy = 1.0 - smoothstep(.77, .96, terrain_canopy_sky);
	float turf = gaf_dawn_turf_coverage(albedo);
	// Keep the ground's local diffuse luminance and its blue/green ratio.
	return gaf_dawn_turf_chroma(diffuse_light, vec3(1.68, 1.0, 1.0), gaf_canopy_turf_diffuse_warmth * canopy * turf);
}

vec3 terrain_indirect(vec3 color,float metallic,float visibility,float cloud,vec3 receiver_visibility,float face_y,vec3 camera_position,vec3 world_position,float receiver_contact,out vec3 path_sky_excess,out vec2 path_sky_chroma_delta){
	vec3 sky = terrain_sky_light;
#ifdef GAF_TERRAIN_NIGHT_SKY
	float sky_balance = 0.0;
	if (stone_wall_sky_balance > 0.0 && use_source_terrain && ground_grade == 3 && abs(face_y) < .1) {
		// Taper the authored lifts where the baked wall already sees a lot of sky.
		float received_sky = dot(sky, vec3(.2126, .7152, .0722));
		sky_balance = stone_wall_sky_balance * smoothstep(.105, .145, received_sky);
	}
	if (night_sky_state.x > 0.0) sky = terrain_night_sky_light;
	else if (stone_twilight_strength > 0.0) sky *= stone_twilight_factor;
	if (ground_grade == 3 && stone_diffuse_strength > 0.0) {
		float face_gain = stone_diffuse_log;
		if (sky_balance > 0.0) face_gain -= sky_balance * max(face_gain, 0.0);
		sky *= exp2(face_gain * stone_diffuse_strength);
	}
#endif
	vec3 sky_fill = sky * terrain_ambient_scale * terrain_ambient_tint * visibility;
	vec3 sky_before_canopy_color = sky_fill;
	sky_fill = gaf_canopy_diffuse_color(sky_fill, terrain_canopy_sky, gaf_canopy_sky_color);
#ifdef GAF_TERRAIN_NIGHT_SKY
	if (ground_grade == 3 && stone_day_sky > 0.0) {
		// Soften excess blue in the diffuse sky term at fixed incident luminance.
		float excess_blue = smoothstep(1.30, 1.70, sky_fill.b / max(sky_fill.g, .000001));
		float energy = dot(sky_fill, vec3(.2126, .7152, .0722));
		sky_fill = mix(sky_fill, vec3(energy), stone_day_sky * excess_blue);
	}
#endif
	if (turf_ambient_color != vec3(1.0) && (ground_grade == 1 || ground_grade == 2) && face_y > 0.998) {
		// The authored path shares the terrain shader. Ease out the effect as the albedo crosses into soil.
		float turf = smoothstep(1.04, 1.18, color.g / max(color.r, 0.0001)) *
			smoothstep(1.13, 1.27, color.g / max(color.b, 0.0001));
		sky_fill = mix(sky_fill, gaf_turf_ambient(sky_fill), turf);
	}
	vec3 diffuse_sky = gaf_pre_twilight_diffuse(sky_fill, camera_position);
	if (gaf_stone_foot_fill > 0.0 && use_source_terrain && ground_grade == 3 && face_y > .998) {
		// Reuse the local contact estimate to reduce only the diffuse sky on stone floors.
		float floor_contact = smoothstep(.015, .19, 1.0 - receiver_contact);
		float strength = .40 * min(2.0 * gaf_stone_foot_fill, 1.0);
		diffuse_sky *= 1.0 - strength * floor_contact;
	}
	if (use_source_terrain && face_y > .998 && (ground_grade == 1 || ground_grade == 2)) {
		diffuse_sky *= gaf_local_diffuse_field_gain(world_position, camera_position, gaf_local_diffuse_field_strength.x);
	}
	if (gaf_directional_ground_rect.w > 0.0 && use_source_terrain && face_y > .998 &&
			distance(camera_position, gaf_spruce_sky_camera) <= .01 &&
			(ground_grade == 1 || ground_grade == 2)) {
		vec2 p = (world_position.xz - gaf_directional_ground_rect.xy) / gaf_directional_ground_rect.z;
		vec2 grid = vec2(textureSize(gaf_directional_ground_sky, 0));
		if (all(greaterThanEqual(p, vec2(0.0))) && all(lessThanEqual(p, grid - 1.0))) {
			vec2 response = textureLod(gaf_directional_ground_sky, (p + .5) / grid, 0.0).rg;
			float surface_y = gaf_directional_ground_height.x + response.g * gaf_directional_ground_height.y;
			float deck = 1.0 - smoothstep(.075, .22, abs(world_position.y - surface_y));
			float turf = smoothstep(1.04, 1.20, color.g/max(color.r,.0001)) *
				smoothstep(1.12, 1.35, color.g/max(color.b,.0001));
			float delta_ev = (response.r - (128.0 / 255.0)) * 1.10;
			diffuse_sky *= exp2(delta_ev * gaf_directional_ground_rect.w * deck * turf);
		}
	}
#ifdef GAF_TERRAIN_NIGHT_SKY
	if (ground_grade == 3 && stone_dusk_sky_chroma > 0.0) {
		// Calibrated on direct-free Forest receivers. Retain the diffuse sky's luminance.
		const vec3 luma = vec3(.2126, .7152, .0722);
		vec3 ratios = mix(vec3(1.30, 1.0, 1.32), vec3(1.26, 1.0, 1.29), clamp(face_y, 0.0, 1.0));
		vec3 target = diffuse_sky * ratios;
		target *= dot(diffuse_sky, luma) / max(dot(target, luma), .000001);
		diffuse_sky = mix(diffuse_sky, target, stone_dusk_sky_chroma);
	}
	if (stone_wall_sky > 0.0 && ground_grade == 3 && abs(face_y) < .85) {
		// Restore some diffuse light on dark sides from the receiver's own sky.
		float diffuse_y = dot(diffuse_sky, vec3(.2126, .7152, .0722));
		float weak_sky = 1.0 - smoothstep(.045, .14, diffuse_y);
		float side = 1.0 - smoothstep(.2, .85, abs(face_y));
		float wall_gain = stone_wall_sky * side * weak_sky;
		if (sky_balance > 0.0) wall_gain *= 1.0 - sky_balance;
		diffuse_sky += mix(vec3(diffuse_y), diffuse_sky, .37) * wall_gain;
	}
	if (stone_top_sky_gain.x > 0.0 && ground_grade == 3 && use_source_terrain && face_y > .998) {
		// Match sky luminance after the receiver's albedo and colored visibility.
		vec3 weights = color * receiver_visibility * vec3(.2126, .7152, .0722);
		vec3 shifted = diffuse_sky * vec3(stone_top_sky_gain.x, 1.0, stone_top_sky_gain.y);
		diffuse_sky = shifted * (dot(diffuse_sky, weights) / max(dot(shifted, weights), .000001));
	}
#endif
	path_sky_chroma_delta = vec2(0.0);
	if (gaf_path_sky_chroma.w > 0.0 && use_source_terrain && ground_grade == 2 && face_y > .998) {
		float soil = smoothstep(1.06, 1.15, color.r / max(color.g,.0001))
			* smoothstep(1.02, 1.11, color.g / max(color.b,.0001));
		if (soil > 0.0) {
			vec3 sky_uncolored = gaf_pre_twilight_diffuse(sky_before_canopy_color,camera_position) * receiver_visibility;
			vec3 skylight = diffuse_sky * receiver_visibility;
			// Preserve outgoing luminance after the albedo is applied.
			vec3 weights = color * vec3(.2126,.7152,.0722);
			float y = dot(skylight, weights);
			vec3 restored = sky_uncolored * (y / max(dot(sky_uncolored,weights),.00001));
			path_sky_chroma_delta = (restored - skylight).rb * ((1.0 - metallic) * soil);
		}
	}
	path_sky_excess = vec3(0.0);
	if (gaf_path_shade_sky.w > 0.0 && use_source_terrain && face_y > .998
			&& ground_grade == 2 && gaf_spruce_sky_region.w > .01) {
		float dirt = smoothstep(1.08, 1.17, color.r / max(color.g, .0001))
			* smoothstep(1.03, 1.13, color.g / max(color.b, .0001));
		// Undo the artistic sky fill only up to the existing baked canopy coverage.
		float baked_open = 1.0 - clamp((1.0 - terrain_canopy_sky) / gaf_spruce_sky_region.w, 0.0, .75);
		float shaded_open = gaf_ground_canopy_sky(terrain_canopy_sky);
		float excess = clamp(1.0 - baked_open / max(shaded_open, .01), 0.0, .32);
		path_sky_excess = diffuse_sky * receiver_visibility * ((1.0 - metallic) * dirt * excess);
	}
	vec3 irradiance = diffuse_sky + terrain_sun_bounce * terrain_key_radiance * cloud;
#ifdef GAF_TERRAIN_NIGHT_SKY
	if (ground_grade == 3 && night_sky_state.y > 0.0) {
		float luma = dot(irradiance, vec3(.2126, .7152, .0722));
		// Keep more of the incident sky chroma on upward-facing stone.
		float balance = night_sky_state.y * (1.0 - night_stone_top_cool * clamp(face_y, 0.0, 1.0));
		irradiance = mix(irradiance, vec3(luma), balance);
	}
	if (ground_grade == 3 && night_stone_blue_softness > 0.0) {
		float y = dot(irradiance, vec3(0.2126, 0.7152, 0.0722));
		float excess_blue = smoothstep(1.30, 2.05, irradiance.b / max(y, 0.000001));
		float amount = night_stone_blue_softness * excess_blue;
		irradiance = mix(irradiance, vec3(y), 0.46 * amount) * (1.0 - 0.1375 * amount);
	}
	if (ground_grade == 3 && dawn_stone_sky_color > 0.0) {
		// Retain the incident energy and warm light while the shaded stone changes hue.
		const vec3 luma = vec3(.2126,.7152,.0722);
		vec3 ratio = mix(vec3(1.75,1.0,.73), vec3(1.58,1.0,.77), clamp(face_y,0.0,1.0));
		vec3 target = irradiance * ratio;
		target *= dot(irradiance, luma) / max(dot(target, luma), .000001);
		irradiance = mix(irradiance, target, .70 * dawn_stone_sky_color);
	}
	vec3 day_return = terrain_day_bounce;
	if (stone_bounce_focus > 0.0 && ground_grade == 3 && abs(face_y) < .80) {
		const vec3 return_luma = vec3(.2126, .7152, .0722);
		float sky_y = dot(diffuse_sky, return_luma);
		float bounced_y = dot(day_return, return_luma);
		// Use the existing directional bake to emphasize side faces with real bounce.
		float side = 1.0 - smoothstep(.15, .80, abs(face_y));
		float readable_sky = smoothstep(.023, .057, sky_y) * (1.0 - smoothstep(.16, .27, sky_y));
		float return_share = smoothstep(.06, .25, bounced_y / max(sky_y, .04));
		float added_focus = stone_bounce_focus * side * readable_sky * return_share;
		if (stone_bounce_limit > 0.0) {
			// Limit the added lift to a tenth of the existing sky and baked return.
			float limit = .10 * (sky_y + bounced_y) / max(bounced_y, .00001);
			added_focus = mix(added_focus, min(added_focus, limit), stone_bounce_limit);
		}
		day_return *= 1.0 + added_focus;
	}
	irradiance += day_return;
#endif
	irradiance *= receiver_visibility;
	return color*(1.0-metallic)*irradiance;
}

vec3 terrain_opening_fill(vec3 receiver_visibility, float sole) {
	vec3 incident = terrain_sky_light * terrain_ambient_scale * terrain_ambient_tint * sole;
	return incident * receiver_visibility;
}
#ifdef GAF_WORLD_TERRAIN_PBR
// Recovered split-sum consumer form; independently integrated GGX LUT.
// Existing diffuse transport is only a low-frequency incident-radiance proxy.
#ifdef GAF_TERRAIN_NIGHT_SKY
global uniform float gaf_canopy_turf_reflection_color;

vec3 gaf_terrain_reflection_balance(vec3 reflected, vec3 diffuse, vec3 albedo, float face_y) {
	const vec3 luma = vec3(.2126, .7152, .0722);
	if (ground_grade == 3) {
		if (stone_twilight_strength <= 0.0) return reflected;
		// Cap the separate reflection estimate at 10% of diffuse plus reflection.
		float max_y = dot(diffuse, luma) / 9.0;
		float scale = min(1.0, max_y / max(dot(reflected, luma), 1.e-7));
		return reflected * mix(1.0, scale, stone_twilight_strength);
	}
	if (gaf_canopy_turf_reflection_color <= 0.0 || !use_source_terrain || face_y <= .998 ||
			(ground_grade != 1 && ground_grade != 2)) return reflected;
	float canopy = 1.0 - smoothstep(.76, .96, terrain_canopy_sky);
	float turf = smoothstep(1.04, 1.20, albedo.g / max(albedo.r, .0001)) *
		smoothstep(1.12, 1.35, albedo.g / max(albedo.b, .0001));
	float blend = gaf_canopy_turf_reflection_color * canopy * turf;
	float diffuse_y = dot(diffuse, luma);
	if (blend <= 0.0 || diffuse_y <= .00001) return reflected;
	// Bring broad reflection chroma toward the shaded surface lighting at fixed luminance.
	vec3 matched = diffuse * (dot(reflected, luma) / diffuse_y);
	return mix(reflected, matched, blend);
}
#endif
vec3 terrain_reflected(vec3 normal,vec3 view,float rough,float visibility,float cloud,float contact,float source_spec){
	vec3 incident=terrain_sky_light*terrain_ambient_scale*terrain_ambient_tint*visibility+terrain_sun_bounce*terrain_key_radiance*cloud;
	vec2 integrated=texture(terrain_env_brdf,vec2(clamp(dot(normal,view),0.,1.),clamp(rough,0.,1.))).rg;
	float f0=source_spec>0.? .16*source_spec*source_spec:.04;
	return incident*(vec3(f0)*integrated.x+vec3(integrated.y))*clamp(contact,0.,1.);
}
#endif
