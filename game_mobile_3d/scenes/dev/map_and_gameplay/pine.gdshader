shader_type spatial;
render_mode world_vertex_coords,cull_disabled,specular_disabled;
stencil_mode write, compare_always, 122;
#include "res://materials/world_map_mist.gdshaderinc"
uniform bool receive_mist=true;
#include "res://materials/world_map_clouds.gdshaderinc"
uniform bool soft_cut=true;
uniform bool fill_gaps=true;
uniform float wind_gain=1.;
uniform float leaf_gain=1.;
uniform float bark_gain=1.;
uniform vec4 cue=vec4(0.);
uniform float crown_depth=1.;
uniform float filter_strength=0.;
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
	vec4 t=texture(atlas,UV,leaf*filter_strength);
	if(t.a<(fill_gaps?.345:.60)-.18*cue.z*block*leaf)discard;
	// Revealing the player must not punch holes in the canopy's shadow.
	if(!IN_SHADOW_PASS && block>0.){
		float screen=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
		float fade=mix(.84+.16*cue.y,.89-.08*cue.z,leaf);
		if((soft_cut ? screen:.5)<block*mix(1.,fade,cue.x*(1.-cue.w)))discard;
	}
	vec3 c=mix(t.rgb*vec3(.98,.87,.77)*bark_gain,t.rgb*vec3(1.57,1.82,.87)*leaf_gain,leaf);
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
