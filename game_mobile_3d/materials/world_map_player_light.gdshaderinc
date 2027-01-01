#include "res://materials/world_map_far_terrain_shadow.gdshaderinc"
#include "res://materials/world_map_point_kernel.gdshaderinc"
#include "res://materials/world_map_soft_source.gdshaderinc"
#include "res://materials/world_map_sun_opening.gdshaderinc"
// Actor-only Burley/GGX direct response. Ambient/emission remain engine-owned.
// Unlike the older matte-terrain helper, specular lobes are not clipped to 1.
varying float player_cloud;
uniform float player_sun_shoulder = 0.0;
uniform float player_sun_specular_normalization = 0.0;
#ifdef GAF_ACTOR_SHADE_RETURN
uniform vec3 actor_shade_return = vec3(0.);
uniform float actor_cloud_return = 0.0;
uniform float cp16_jade_return = 0.0;
#endif
float player_fresnel(float c){float x=1.0-c;float s=x*x;return s*s*x;}
void light(){
	float shadow_attenuation = GAF_RESOLVE_TERRAIN_SHADOW;
	float transfer=gaf_point_transfer(LIGHT_IS_DIRECTIONAL,LIGHT,SCREEN_UV,FRAGCOORD.z,INV_PROJECTION_MATRIX,INV_VIEW_MATRIX,LIGHT_COLOR.b);
	float point_attenuation=shadow_attenuation*transfer;
	vec3 key_color = LIGHT_COLOR * gaf_opening_gain(LIGHT_IS_DIRECTIONAL, shadow_attenuation * player_cloud);
	float nl=max(dot(NORMAL,LIGHT),0.0);
#ifdef GAF_ACTOR_SHADE_RETURN
	// Use the live sun visibility of the fragment, including the head's
	// shadow on the torso. Local lights must not repeat the sky term.
	if (LIGHT_IS_DIRECTIONAL) {
		float cover = clamp(1.0 - shadow_attenuation, 0.0, 1.0);
		// Only exchange lost direct light for diffuse sky on sun-facing
		// surfaces. Fully occluded faces already receive the full wrap.
		cover += (1.0-cover) * (1.0-clamp(player_cloud,0.0,1.0)) * nl * actor_cloud_return;
		float wrap = 1.0 - smoothstep(.0, .42, nl);
		float reach = mix(.24 * wrap, .92 + .18 * player_skin_weight, cover);
		DIFFUSE_LIGHT += actor_shade_return * (reach * (1.0 - METALLIC));
		// Borrow an upward lobe only on shadowed planes. The key still owns
		// sunlit surfaces, and the ordinary lamp controls the night response.
		if (cp16_jade_return != 0.0 && cover > .05) {
			float edge = 1.0-clamp(dot(NORMAL,VIEW),0.0,1.0);
			float sky = smoothstep(-.54,.82,dot(NORMAL,transpose(mat3(INV_VIEW_MATRIX))[1]));
			float return_light = smoothstep(.10,.88,cover)*(1.0-METALLIC);
			float above = mix(.49,1.0,sky);
			vec3 source = mix(vec3(.82,.98,1.23),vec3(1.09,1.02,.87),sky);
			if (cp16_jade_return > 0.) {
				DIFFUSE_LIGHT += source*(.275*above*cp16_jade_return*return_light);
			} else {
				return_light *= -cp16_jade_return;
				float fill = .15*above+.36*edge*edge;
				DIFFUSE_LIGHT += source*(fill*return_light);
				SPECULAR_LIGHT += source*((.004+.031*edge*edge)*above*return_light);
			}
		}
	}
#endif
	if (LIGHT_IS_DIRECTIONAL && player_sun_shoulder > 0.0) {
		// Ease strong direct sun on Valorie at the edge of a shadow.
		// The local light, indirect light and surface material remain independent.
		float beam = shadow_attenuation * player_cloud * nl * dot(LIGHT_COLOR / PI, vec3(.2126,.7152,.0722));
		key_color *= 1.0 - player_sun_shoulder * smoothstep(.12,.62,beam);
	}
	// Original selective wrap, not native screen-space diffusion. Integral of
	// max(N.L+w,0)/(1+w)^2 over the sphere is PI: redistribute, do not add a lamp.
	if(player_skin_weight>0.){
		float wrapped=max(dot(NORMAL,LIGHT)+.15,0.)/(1.15*1.15);
		float delta=wrapped-nl;
		float visibility=point_attenuation*(LIGHT_IS_DIRECTIONAL?player_cloud:1.);
		DIFFUSE_LIGHT+=key_color*visibility*delta/PI*player_skin_weight;
	}
	if(nl>0.0){
		float nv=max(dot(NORMAL,VIEW),0.0001);
		vec3 h=normalize(LIGHT+VIEW);
		float lh=clamp(dot(LIGHT,h),0.0,1.0);
		float incident=point_attenuation*nl/PI;
		// Thin upward-facing trim can blink as its coverage changes. Roll off
		// only matched lantern light, before albedo, preserving the light hue.
		if (kai_gear_lamp > 0.0 && transfer < 1.0 && gaf_is_player_point(LIGHT_IS_DIRECTIONAL,LIGHT_COLOR.b)) {
			float energy=incident*dot(key_color,vec3(.2126,.7152,.0722));
			key_color*=1.0/(1.0+kai_gear_lamp*energy);
		}
		if(LIGHT_IS_DIRECTIONAL)incident*=player_cloud;
		if(METALLIC<1.0){
#ifndef GAF_WORLD_FORCE_LAMBERT
			float grazing=2.0*lh*lh*ROUGHNESS-0.5;
			DIFFUSE_LIGHT+=key_color*incident*(1.0+grazing*player_fresnel(nv))*(1.0+grazing*player_fresnel(nl));
#else
			DIFFUSE_LIGHT+=key_color*incident;
#endif
		}
		float source_angle=gaf_player_soft_angle(LIGHT_IS_DIRECTIONAL,LIGHT,actor_world,INV_VIEW_MATRIX,LIGHT_COLOR.b);
		if(ROUGHNESS>0.0||source_angle>0.){
			float a=ROUGHNESS*ROUGHNESS;
			if(source_angle>0.)a=gaf_soft_lobe_width(ROUGHNESS,lh,source_angle,gaf_point_soft.y);
			float nh=clamp(dot(NORMAL,h),0.0,1.0);
			float k=a/max(1.0-nh*nh+(nh*a)*(nh*a),0.0000001);
			float visibility=0.5/max(mix(2.0*nl*nv,nl+nv,a),0.0000001);
			vec3 f0=mix(vec3(0.16*surface_specular*surface_specular),ALBEDO,METALLIC);
			float f90=clamp(dot(f0,vec3(16.5)),METALLIC,1.0);
			// GGX distribution normalization for the scoped direct sun correction.
			float normalization = LIGHT_IS_DIRECTIONAL ? mix(1.0, 1.0 / PI, player_sun_specular_normalization) : 1.0;
			SPECULAR_LIGHT+=key_color*incident*k*k*visibility*(f0+(f90-f0)*player_fresnel(lh))*SPECULAR_AMOUNT*normalization;
		}
	}
}
