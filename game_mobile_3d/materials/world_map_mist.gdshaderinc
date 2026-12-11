// One integrated medium for opaque, alpha-tested and cutaway surfaces.
#include "res://materials/world_map_mist_depth.gdshaderinc"
global uniform bool gaf_mist_enabled;
global uniform float gaf_mist_far;
global uniform vec3 gaf_mist_depth_schedule;
global uniform float gaf_mist_near_entry;
global uniform float gaf_mist_front_transfer;
global uniform float gaf_mist_front_scatter_advance;
global uniform sampler3D gaf_mist_volume : repeat_disable, filter_linear;
global uniform vec3 gaf_mist_camera_position;
global uniform vec3 gaf_mist_camera_direction;
global uniform vec2 gaf_mist_projection_scale;
global uniform vec4 gaf_local_mist_center;
global uniform vec3 gaf_local_mist_radii;
global uniform vec4 gaf_additional_mist_center;
global uniform vec3 gaf_additional_mist_radii;
global uniform vec4 gaf_overlap_mist_center;
global uniform vec3 gaf_overlap_mist_radii;
global uniform vec3 gaf_local_mist_origin;
global uniform vec3 gaf_local_mist_dx;
global uniform vec3 gaf_local_mist_dy;

float gaf_local_mist_entry(vec3 origin,vec3 direction,float base_entry,vec3 center,vec3 radii){
	vec3 start=(origin-center)/radii;
	vec3 ray=direction/radii;
	float curvature=dot(ray,ray);
	float midpoint=-dot(start,ray)/curvature;
	vec3 nearest=start+ray*midpoint;
	float ceiling=1.0-dot(nearest,nearest);
	if(ceiling<=0.0)return base_entry;
	float radius=sqrt(ceiling/curvature);
	return midpoint+radius>0.0?min(base_entry,max(0.0,midpoint-radius)):base_entry;
}

vec4 gaf_surface_mist(vec2 uv,float view_depth,vec3 camera_position,vec3 direction,vec2 projection_scale){
	if(!gaf_mist_enabled || view_depth<=0.0)return vec4(0.0);
	if(distance(camera_position,gaf_mist_camera_position)>.005 || dot(direction,gaf_mist_camera_direction)<.99999 || length(abs(projection_scale)-abs(gaf_mist_projection_scale))>.0001)return vec4(0.0);
	// Bring the existing fog forward within the transition and keep the rear bank fixed.
	float shift = gaf_mist_front_transfer;
	float weight = 0.0;
	if (max(shift, gaf_mist_front_scatter_advance) > 0.0 && gaf_mist_near_entry > 0.0) {
		float offset = view_depth - gaf_mist_near_entry;
		weight = smoothstep(-4.0, -0.8, offset) * (1.0 - smoothstep(-0.8, 5.0, offset));
		view_depth += shift * weight;
	}
	float slice=gaf_mist_slice_at_depth(view_depth,gaf_mist_far,gaf_mist_depth_schedule);
	float entry=gaf_mist_near_entry;
	float previous_slice = 0.0;
	float next_depth = 0.0;
	if (entry > 0.0) {
		previous_slice = floor(gaf_mist_slice_at_depth(entry,gaf_mist_far,gaf_mist_depth_schedule));
		next_depth = gaf_mist_depth_at_slice(previous_slice+1.0,gaf_mist_far,gaf_mist_depth_schedule);
		if (view_depth < next_depth && (gaf_local_mist_center.w > 0.0 || gaf_additional_mist_center.w > 0.0 || gaf_overlap_mist_center.w > 0.0)) {
			vec3 origin=gaf_local_mist_origin+gaf_local_mist_dx*uv.x+gaf_local_mist_dy*uv.y;
			if (gaf_local_mist_center.w > 0.0) {
				entry=gaf_local_mist_entry(origin,direction,entry,gaf_local_mist_center.xyz,gaf_local_mist_radii);
			}
			if (gaf_additional_mist_center.w > 0.0) {
				entry=gaf_local_mist_entry(origin,direction,entry,gaf_additional_mist_center.xyz,gaf_additional_mist_radii);
			}
			if (gaf_overlap_mist_center.w > 0.0) {
				entry=gaf_local_mist_entry(origin,direction,entry,gaf_overlap_mist_center.xyz,gaf_overlap_mist_radii);
			}
			previous_slice=floor(gaf_mist_slice_at_depth(entry,gaf_mist_far,gaf_mist_depth_schedule));
			next_depth=gaf_mist_depth_at_slice(previous_slice+1.0,gaf_mist_far,gaf_mist_depth_schedule);
		}
		if (view_depth <= entry) return vec4(0.0);
		// The first active interval starts at the layer entry, between grid slices.
		if (view_depth < next_depth) {
			slice = previous_slice + (view_depth-entry)/max(next_depth-entry, 0.00001);
		}
	}
	vec4 medium=textureLod(gaf_mist_volume,vec3(uv,(slice+0.5)/32.0),0.0);
	float opacity=clamp(1.0-medium.a,0.0,1.0);
	if (gaf_mist_front_scatter_advance > 0.0 && weight > 0.0 && opacity > 0.0002) {
		// Sample illumination farther along the same ray while preserving extinction.
		float light_depth = view_depth + gaf_mist_front_scatter_advance * weight;
		float light_slice = gaf_mist_slice_at_depth(light_depth,gaf_mist_far,gaf_mist_depth_schedule);
		if (light_depth < next_depth) {
			light_slice = previous_slice + (light_depth - entry) / max(next_depth - entry, 0.00001);
		}
		vec3 incoming = textureLod(gaf_mist_volume, vec3(uv, (light_slice + 0.5) / 32.0), 0.0).rgb;
		medium.rgb = mix(medium.rgb, incoming, smoothstep(0.0002, 0.0012, opacity));
	}
	return vec4(medium.rgb/max(opacity,0.000001),opacity);
}
