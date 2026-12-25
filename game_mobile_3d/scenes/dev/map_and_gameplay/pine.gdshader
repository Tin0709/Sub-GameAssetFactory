shader_type spatial;
render_mode world_vertex_coords,cull_disabled,specular_disabled;
stencil_mode write, compare_always, 122;
#include "res://materials/world_map_mist.gdshaderinc"
uniform bool receive_mist=true;
#include "res://materials/world_map_clouds.gdshaderinc"
#include "res://materials/world_map_spruce_sky.gdshaderinc"
global uniform float gaf_grove_sky_strength;
varying float tree_sky;
uniform bool soft_cut=true;
uniform bool fill_gaps=true;
uniform float wind_gain=1.;
uniform float leaf_gain=1.;
uniform float bark_gain=1.;
uniform vec4 cue=vec4(0.);
uniform float crown_depth=1.;
uniform sampler2D leaves : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D gap_rank : filter_nearest, repeat_disable;
uniform bool filtered_atlas=false;
uniform vec3 leaf_filter;
uniform float lamp_softness=0.;
uniform vec3 pine_atmosphere;
varying float cloud_transmission;
varying float leaf_response;
varying vec3 world;
uniform sampler2D atlas : source_color, filter_nearest_mipmap, repeat_disable;
uniform vec3 focus;
uniform float cutaway;
uniform float rim_height;
uniform vec3 view_ray;
varying float lightness;
varying float block;

void vertex(){
	vec3 base=INSTANCE_CUSTOM.xyz;
	float height=INSTANCE_CUSTOM.w;
	float h=clamp((VERTEX.y-base.y)/max(1.,height),0.,1.);
	float drop=IN_SHADOW_PASS ? 0. : max(0.,base.y+.29-rim_height)*cutaway;
	base.y-=drop;
	VERTEX.y-=drop;
	float gust=sin(base.x*.39+base.z*1.71);
	lightness=(1.29-(1.-h)*.51*crown_depth)*(.99+.11*gust);
	VERTEX.x+=sin(TIME*1.47+gust*3.+VERTEX.y*.2)*.083*h*h*wind_gain;
	world=VERTEX;
	tree_sky=1.;
	if(!IN_SHADOW_PASS && gaf_grove_sky_strength>0.){
		float end_y=gaf_spruce_sky_region.y+gaf_spruce_sky_extent.y-1.;
		float fade=1.-smoothstep(end_y-2.,end_y,world.y);
		tree_sky=mix(1.,gaf_spruce_sky(world,INV_VIEW_MATRIX[3].xyz),fade);
	}
	// Project the trunk and crown against the sightline, independently of zoom.
	vec2 axis=view_ray.xz/max(length(view_ray.xz),.001);
	vec2 rel=base.xz-focus.xz;
	float along=dot(rel,axis);
	float side=abs(dot(rel,vec2(-axis.y,axis.x)));
	float y=focus.y+along*view_ray.y/max(length(view_ray.xz),.001)-base.y;
	float radius=height*.21*(1.-.75*smoothstep(.42,1.,y/max(1.,height)));
	block=(1.-smoothstep(radius+.30,radius+.84,side))*smoothstep(-1.3,.12,along)
		*(1.-smoothstep(height+.4,height+1.13,y))*smoothstep(-2.,.1,y)*step(.01,view_ray.y);
}
void fragment(){
	float leaf=1.-step(.5,UV.x);
	vec4 t=texture(atlas,UV);
	float cutoff=.3333;
	vec2 leaf_uv=UV*vec2(2.,1.);
	vec2 dx=dFdx(leaf_uv);
	vec2 dy=dFdy(leaf_uv);
	if(filtered_atlas && leaf>.5){
		vec2 leaf_size=vec2(textureSize(leaves,0));
		float span=max(length(dx*leaf_size),length(dy*leaf_size));
		vec4 average=textureGrad(leaves,leaf_uv,dx,dy);
		if(IN_SHADOW_PASS){
			float mix_alpha=leaf_filter.y*smoothstep(.70,1.55,span);
			t.a=mix(t.a,average.a,mix_alpha);
			cutoff+=.18*mix_alpha;
		}else{
			float weight=leaf_filter.x*smoothstep(.48,1.16,span);
			float outside=1.-smoothstep(.0,.25,block);
			float edge=smoothstep(.75,1.70,span)*outside;
			float alpha_mix=mix(weight*mix(.70,.46,smoothstep(1.15,2.,span)),.83*leaf_filter.x,edge);
			cutoff+=.13*weight*smoothstep(1.,2.,span)*outside;
			t.rgb=mix(t.a<.3333 ? average.rgb:t.rgb,average.rgb,mix(.65*weight,smoothstep(.41,1.12,span),leaf_filter.y*outside));
			t.a=mix(t.a,average.a,alpha_mix);
			if(fill_gaps && block==0. && t.a<cutoff){
				float rank=texture(gap_rank,leaf_uv).r;
				if(rank>0. && rank<=leaf_filter.z){
					t.rgb=textureLod(leaves,leaf_uv,0.).rgb;
					t.a=1.;
				}
			}
		}
	}
	if(!IN_SHADOW_PASS)cutoff-=.18*cue.z*block*leaf;
	if(t.a<cutoff)discard;
	// Revealing the player must not punch holes in the canopy's shadow.
	if(!IN_SHADOW_PASS && block>0.){
		float screen=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
		float fade=mix(.84+.16*cue.y,.89-.08*cue.z,leaf);
		if((soft_cut ? screen:.5)<block*mix(1.,fade,cue.x*(1.-cue.w)))discard;
	}
	vec3 c=mix(t.rgb*vec3(.98,.87,.77)*bark_gain,t.rgb*vec3(1.48,1.66,.97)*leaf_gain,leaf);
	float up=clamp((mat3(INV_VIEW_MATRIX)*NORMAL).y,0.,1.);
	AO=mix(1.,tree_sky,gaf_grove_sky_strength*mix(1.,.29412,leaf));
	AO*=1.-.32*crown_depth*leaf*mix(1.,.45,up);
	AO_LIGHT_AFFECT=0.;
	ALBEDO=c*lightness;
	cloud_transmission=world_cloud_shade(world);
	leaf_response=leaf;
	ROUGHNESS=1.;
	if(receive_mist){
		vec4 air=gaf_surface_mist(SCREEN_UV,-VERTEX.z,INV_VIEW_MATRIX[3].xyz,-INV_VIEW_MATRIX[2].xyz,vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]));
		air.a*=mix(.67,1.,pine_atmosphere.x);
		FOG=air;
	}
}

void light(){
	float key=max(dot(NORMAL,LIGHT),0.);
	if(LIGHT_IS_DIRECTIONAL)key=mix(key,(key+.14)/1.14,pine_atmosphere.y*leaf_response)*(1.-.32*pine_atmosphere.z);
	float gain=LIGHT_IS_DIRECTIONAL ? cloud_transmission : 1.-lamp_softness*leaf_response*smoothstep(.2,1.,ATTENUATION);
	DIFFUSE_LIGHT+=LIGHT_COLOR*(ATTENUATION*key*gain/PI);
}
