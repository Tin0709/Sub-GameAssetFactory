shader_type spatial;
#ifdef GAF_SHARED_MIST
#include "res://materials/world_map_mist.gdshaderinc"
#endif
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://materials/world_map_clouds.gdshaderinc"
#include "res://materials/world_map_player_transport.gdshaderinc"
#include "res://materials/world_map_spruce_sky.gdshaderinc"
#include "res://materials/world_map_local_diffuse.gdshaderinc"
#ifdef GAF_PLAYER_SKY
#include "res://materials/world_map_actor_sky.gdshaderinc"
#endif
uniform sampler2D atlas : source_color, hint_default_white, filter_nearest, repeat_disable;
uniform sampler2D metal_map : hint_default_white, filter_nearest, repeat_disable;
uniform sampler2D rough_map : hint_default_white, filter_nearest, repeat_disable;
uniform sampler2D glow_map : source_color, hint_default_black, filter_nearest, repeat_disable;
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform vec4 glow_tint : source_color = vec4(1.0);
uniform vec4 metal_channel = vec4(0.0,0.0,1.0,0.0);
uniform vec4 rough_channel = vec4(0.0,1.0,0.0,0.0);
uniform float native_metallic = 0.0;
uniform float native_roughness = 1.0;
uniform bool survivor_response = false;
varying float surface_specular;
uniform float native_specular = 0.5;
uniform float cutout = 0.5;
uniform vec4 sabre_sun = vec4(0.0);
uniform bool glow_enabled = false;
uniform bool glow_add = false;
uniform float glow_energy = 1.0;
uniform bool recovered_roughness = false;
uniform bool recovered_self_light = false;
uniform bool gaf_matte_opening = false;
uniform vec4 kai_ground_bounce = vec4(0.0);
#ifdef GAF_PORTABLE_PLAYER
#include "res://materials/world_map_actor_night.gdshaderinc"
uniform vec4 survivor_face_sky = vec4(0.0);
uniform vec3 survivor_hair_sky = vec3(0.0);
#endif
uniform float cp16_jade_night = 0.0;
uniform vec3 survivor_lamp_return = vec3(0.0);
uniform vec3 actor_return_sky_delta = vec3(0.0);
uniform vec3 actor_prop_fill = vec3(0.0);
#define GAF_MOVING_RECEIVER
#include "res://materials/world_map_replay_bounce.gdshaderinc"
#undef GAF_MOVING_RECEIVER
uniform float kai_view_fill = 0.0;
uniform float kai_gear_lamp = 0.0;
// Values supplied only by the validated external reference profile.
uniform vec3 roughness_transform = vec3(1.0,0.0,1.0);
uniform float self_light_scale = 0.0;
uniform float actor_view_fill_chroma = 0.0;
uniform float actor_twilight_view_fill = 0.0;
uniform float actor_shade_sky = 0.0;
uniform float actor_side_sky = 0.0;
global uniform float gaf_actor_diffuse_field_delta;
varying vec3 actor_world;
varying float actor_canopy_sky;
#ifdef GAF_PLAYER_DIRECT
#include "res://materials/world_map_player_light.gdshaderinc"
#endif
void vertex(){
	actor_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	actor_canopy_sky = gaf_spruce_sky(actor_world, INV_VIEW_MATRIX[3].xyz);
}
void fragment(){
	vec4 base=texture(atlas,UV);
	ALBEDO=albedo_tint.rgb*base.rgb;
	vec4 response=texture(rough_map,UV);
	float rough=dot(response,rough_channel);
	ROUGHNESS=rough*native_roughness;
	if (survivor_response) {
		surface_specular=response.r;
		METALLIC=response.b;
		player_skin_weight=skin_wrap_enabled ? max(response.a - 128.0/255.0, 0.0) * 2.0 : 0.0;
	} else {
		surface_specular=native_specular;
		METALLIC=dot(texture(metal_map,UV),metal_channel)*native_metallic;
		player_skin_weight=skin_wrap_enabled?step(.10000000149,texture(skin_profile_mask,UV).r):0.;
	}
	SPECULAR=surface_specular;
	if(recovered_roughness){
		float decoded=rough<=0.04045?rough/12.92:pow((rough+0.055)/1.055,2.4);
		ROUGHNESS=clamp(decoded*roughness_transform.x,roughness_transform.y,roughness_transform.z);
	}
	// Broaden the microfacet lobe only near the sun reflection on metal.
	if (sabre_sun.w > 0.0 && METALLIC > 0.0) {
		float nh = max(0.0, dot(mat3(INV_VIEW_MATRIX) * NORMAL, sabre_sun.xyz));
		float variance = sabre_sun.w * METALLIC * smoothstep(0.76, 0.98, nh * nh);
		if (variance > 0.0) {
			float a = ROUGHNESS * ROUGHNESS;
			ROUGHNESS = min(1.0, sqrt(sqrt(a * a + variance)));
		}
	}
	if(glow_enabled){
		vec3 glow=texture(glow_map,UV).rgb;
		EMISSION=(glow_add?glow_tint.rgb+glow:glow_tint.rgb*glow)*glow_energy;
	}
	if(recovered_self_light){
		float facing=max(dot(normalize(NORMAL),normalize(VIEW))*self_light_scale,0.0);
		vec3 view_fill = ALBEDO*facing*facing*facing;
		if (player_local_light && max(actor_view_fill_chroma, actor_twilight_view_fill) > 0.0 && METALLIC < 1.0) {
			vec3 normal_world = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
			vec3 sky = player_cube_sky(normal_world, actor_world.y - player_probe_base, actor_canopy_sky);
			const vec3 luma = vec3(.2126, .7152, .0722);
			float sky_luma = dot(sky, luma);
			float sky_shade = 1.0 - smoothstep(.018, .075, sky_luma);
			float top = smoothstep(.15, .95, normal_world.y);
			view_fill *= 1.0 - .48 * actor_twilight_view_fill * (1.0 - .65 * top) * sky_shade;
			if (sky_luma > .0001) {
				// Adapt the view-facing fill to the local sky without adding a light.
				vec3 tint = clamp(sky / sky_luma, vec3(.60), vec3(1.55));
				tint /= dot(tint, luma);
				float weight = actor_view_fill_chroma * (1.0 - METALLIC) * (.40 + .45 * max(normal_world.y, 0.0));
				view_fill *= mix(vec3(1.0), tint, weight);
			}
		}
		EMISSION += view_fill;
	}
#ifdef GAF_PLAYER_CUTOUT
	ALPHA*=albedo_tint.a*base.a;
	ALPHA_SCISSOR_THRESHOLD=cutout;
#endif
#ifdef GAF_PLAYER_SKY
	AO=actor_sky_visibility(actor_world,normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz));
	AO_LIGHT_AFFECT=0.0;
#endif
#ifdef GAF_PORTABLE_PLAYER
	// The layout's diffuse lights already illuminate the entire rig. Only
	// return the missing warm skin component, using those same floor samples.
	vec3 terrain_normal = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	EMISSION += gaf_local_environment_delta(ALBEDO, METALLIC, actor_world, terrain_normal);
	if (any(greaterThan(portable_night_return, vec3(0.0)))) {
		EMISSION += gaf_actor_night_return(ALBEDO, METALLIC, terrain_normal.y);
	}
	// Imported layouts lack Forest's reflection probe. Use the covered
	// daylight sample only on the hair lobe of the packed outfit map.
	if (survivor_response && response.a > .1 && response.a < .4 && survivor_face_sky.w > 0.0) {
		float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float sky_view = smoothstep(-.55, .35, terrain_normal.y);
		EMISSION += survivor_hair_sky * (surface_specular * sky_view * (.18 + .75 * edge * edge));
	}
	if (response.a > .4 && survivor_face_sky.w > 0.0) {
		float back = 1.0 - smoothstep(-.48, .16, dot(terrain_normal, survivor_face_sky.xyz));
		float side = 1.0 - smoothstep(.08, .72, abs(terrain_normal.y));
		EMISSION += ALBEDO * (survivor_face_sky.w * side * back);
	}
	if (response.a > .4 && survivor_lamp_return.r > 0.0) {
		float h = max(0., actor_world.y - player_probe_base);
		float side = 1.0 - smoothstep(.08, .72, abs(terrain_normal.y));
		float wrap = side * smoothstep(.25, 1.8, h) / (1.0 + .13*h*h);
		EMISSION += ALBEDO * (1.0 - METALLIC) * survivor_lamp_return * wrap;
	}
#else
	if (max(kai_ground_bounce.r, max(kai_ground_bounce.g, kai_ground_bounce.b)) > 0.0) {
		// Give the vertical faces a broader view of the lit ground so the return
		// reaches the torso and face. Upward faces still receive very little.
		vec3 ground_normal = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
		float hemisphere = .06 + .74 * (1.0 - smoothstep(-.76, .78, ground_normal.y));
		float side = 1.0 - smoothstep(.08, .72, abs(ground_normal.y));
		float height = max(actor_world.y - kai_ground_bounce.w, 0.0);
		float falloff = 1.0 / (1.0 + mix(.32, .13, side) * height * height);
		// Keep the strongest local ground color on boots and downward-facing surfaces.
		float upper_weight = smoothstep(.25, 1.8, height);
		vec3 incident = kai_ground_bounce.rgb + actor_return_sky_delta * side * (.26 + .74 * upper_weight);
		// Packed skin and eye lobes, or the separate untextured lip surface.
		// The per-outfit delta is zero for all other materials.
		if (response.a > .4) incident += survivor_lamp_return * (side * upper_weight);
		EMISSION += ALBEDO * (1.0 - METALLIC) * incident * ((hemisphere + .42 * side) * falloff);
	}
#endif
	if(player_local_light || player_rough_reflection){
		vec3 wn=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
		if (gaf_replay_bounce.w > 0.0 && any(greaterThan(actor_prop_fill, vec3(0.0)))) {
			vec3 toward = gaf_replay_bounce.xyz - actor_world;
			float d2 = dot(toward, toward);
			float h = actor_world.y - player_probe_base;
			float fill = mix(actor_prop_fill.x, actor_prop_fill.y, smoothstep(.25, 1.0, h));
			fill = mix(fill, actor_prop_fill.z, smoothstep(1.0, 1.75, h));
			EMISSION += ALBEDO * (1.0 - METALLIC) * GAF_PROP_TINT * (gaf_prop_lobe(toward, d2, wn) * fill);
		}
		vec3 wv=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
		float cloud=world_cloud_shade(actor_world);
		float height=actor_world.y-player_probe_base;
		float visible_sky=1.;
#ifdef GAF_PLAYER_SKY
		visible_sky=AO;
#endif
		if(player_local_light){
			vec3 incident = player_cube_light(wn,height,cloud,actor_canopy_sky);
			bool color_sky = (actor_canopy_color_mix > 0.0 && actor_canopy_sky < 0.96) || gaf_pre_twilight_receiver > 0.0;
			float shade_weight = 0.0;
			if (actor_shade_sky > 0.0 && (recovered_roughness || gaf_matte_opening) && actor_canopy_sky < .955) {
				float covered = smoothstep(.045, .36, 1.0 - actor_canopy_sky);
				float side = 1.0 - .82 * smoothstep(.13, .87, wn.y);
				shade_weight = actor_shade_sky * covered * side;
			}
			float side_weight = 0.0;
			if (actor_side_sky > 0.0 && recovered_roughness && actor_canopy_sky < .97) {
				float sides = 1.0 - smoothstep(.05, .60, abs(wn.y));
				float covered = smoothstep(.03, .24, 1.0 - actor_canopy_sky);
				side_weight = actor_side_sky * sides * covered;
			}
			if (color_sky || shade_weight > 0.0 || side_weight > 0.0) {
				vec3 uncovered_sky = player_cube_sky(wn, height, 1.0);
				// Retint only the diffuse sky contribution. The probe's sun bounce and reflection are separate.
				if (color_sky) {
					vec3 sky = uncovered_sky * actor_canopy_sky;
					vec3 diffuse_sky = gaf_canopy_diffuse_color(sky, actor_canopy_sky, actor_canopy_color_mix);
					incident += gaf_pre_twilight_diffuse(diffuse_sky, CAMERA_POSITION_WORLD) - sky;
				}
				if (shade_weight > 0.0) {
					// Return soft sky to covered sides using the local directional probes.
					float sky_y = dot(uncovered_sky, vec3(.2126, .7152, .0722));
					incident += mix(vec3(sky_y), uncovered_sky, .59) * shade_weight;
				}
				if (side_weight > 0.0) {
					const vec3 luma = vec3(.2126, .7152, .0722);
					vec3 upper = player_cube_sky(vec3(0.0, 1.0, 0.0), height, actor_canopy_sky);
					float ceiling = dot(upper, luma);
					float gap = clamp(.72 * ceiling - dot(uncovered_sky * actor_canopy_sky, luma), 0.0, .035);
					vec3 hue = mix(vec3(1.0), upper / max(ceiling, .000001), .40);
					incident += hue * (side_weight * gap);
				}
			}
			if (recovered_roughness || gaf_matte_opening) incident = gaf_local_diffuse(incident, actor_world, wn);
			if (gaf_actor_diffuse_field_delta != 0.0 && (recovered_roughness || gaf_matte_opening)
					&& distance(CAMERA_POSITION_WORLD, gaf_spruce_sky_camera) <= .01) {
				// Only the local diffuse light changes. The ground-facing side receives most of the return.
				float lower = .08 + .78 * (1. - smoothstep(-.43, .85, wn.y));
				vec3 ground_sky = player_cube_sky(vec3(0., -1., 0.), height, actor_canopy_sky);
				vec3 local_sky = player_cube_sky(wn, height, actor_canopy_sky);
				incident += mix(ground_sky, local_sky, .72) * (lower * gaf_actor_diffuse_field_delta);
			}
			// On vertical facial planes, borrow some upward irradiance under the
			// fringe. Desaturate only the indirect spill, preserving the albedo.
			if (survivor_response && response.a > .4) {
				vec3 upper=player_axis_light(2,height,cloud,actor_canopy_sky);
				float side=1.0-smoothstep(.05,.80,abs(wn.y));
				const vec3 weights=vec3(.2126,.7152,.0722);
				float sky=dot(upper,weights);
				float local=dot(incident,weights);
				float lift=min(.075, .35*max(sky-local,0.0));
				incident=mix(incident,vec3(local),.32*side);
				incident+=mix(vec3(sky),upper,.46)*(side*lift/max(sky,.001));
			}
			// Use the local probe hue on dim, camera-facing cloth and skin.
			// The top of the head stays under the direct sky and lantern.
			if (kai_view_fill > 0.0) {
				float facing = max(dot(wn, wv), 0.0);
				float energy = dot(incident, vec3(.2126, .7152, .0722));
				float shade = 1.0 - smoothstep(.025, .11, energy);
				float side = 1.0 - smoothstep(.20, .92, wn.y);
				vec3 hue = mix(vec3(1.0), clamp(incident / max(energy, .001), vec3(.55), vec3(1.55)), .4);
				incident += hue * (kai_view_fill * shade * facing * facing * side);
			}
			EMISSION+=ALBEDO*(1.-METALLIC)*incident*visible_sky;
			AO=0.; // Replace engine diffuse sky instead of stacking two ambient terms.
			AO_LIGHT_AFFECT=0.;
		}
		if(player_rough_reflection){
			vec3 reflected=reflect(-wv,wn);
			vec3 radiance=player_cube_light(reflected,height,cloud,actor_canopy_sky);
			vec3 average=(player_axis_light(0,height,cloud,actor_canopy_sky)+player_axis_light(1,height,cloud,actor_canopy_sky)
				+player_axis_light(2,height,cloud,actor_canopy_sky)+player_axis_light(3,height,cloud,actor_canopy_sky)
				+player_axis_light(4,height,cloud,actor_canopy_sky)+player_axis_light(5,height,cloud,actor_canopy_sky))/6.;
			radiance=mix(radiance,average,ROUGHNESS*ROUGHNESS);
			vec3 f0=mix(vec3(.16*surface_specular*surface_specular),ALBEDO,METALLIC);
			// A broad grazing highlight follows the local probe, including in shade.
			if (survivor_response && response.a > .1 && response.a < .4) {
				float edge=1.0-clamp(dot(wn,wv),0.0,1.0);
				f0+=vec3(.065*edge*edge);
			}
			EMISSION+=radiance*f0*visible_sky;
		}
	}
#ifdef GAF_PORTABLE_PLAYER
	if (survivor_response && cp16_jade_night > 0. && survivor_lamp_return.r > .012) {
		float strength=cp16_jade_night*smoothstep(.012,.063,survivor_lamp_return.r);
		float top_face=smoothstep(.14,.89,terrain_normal.y);
		float shoulder=smoothstep(.60,1.24,actor_world.y-player_probe_base);
		float edge=1.-clamp(dot(NORMAL,VIEW),0.,1.);
		bool hair=response.a>.1 && response.a<.4;
		float gain=strength*shoulder*(1.-METALLIC);
		if (hair) {
			ALBEDO*=mix(vec3(1.),vec3(.8,.51,.37),strength);
			EMISSION*=mix(vec3(1.),vec3(1.08,.47,.24),strength);
		}
		vec3 gleam=hair ? vec3(.435,.145,.054) : vec3(.32,.275,.19);
		EMISSION+=ALBEDO*gleam*gain*(top_face+.59*edge*edge);
	}
#endif
#ifdef GAF_PLAYER_DIRECT
	player_cloud=world_cloud_shade(actor_world);
#endif
#ifdef GAF_SHARED_MIST
	FOG=gaf_surface_mist(SCREEN_UV,-VERTEX.z,INV_VIEW_MATRIX[3].xyz,-INV_VIEW_MATRIX[2].xyz,vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]));
#endif
}
