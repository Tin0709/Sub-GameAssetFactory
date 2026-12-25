shader_type spatial;
render_mode specular_disabled;
#include "res://materials/world_map_mist.gdshaderinc"
#include "res://materials/world_map_clouds.gdshaderinc"
#include "res://materials/world_map_spruce_sky.gdshaderinc"
uniform bool atlas_enabled=true;
uniform bool corner_response=true;
uniform bool surface_response=true;
uniform float path_gain=1.;
uniform float stone_gain=1.;
uniform float direct_gain=1.;
uniform float moss=1.;
uniform float vines=1.;
uniform float legacy_sky=0.;
uniform bool ridge_enabled=true;
uniform bool exterior_enabled=true;
uniform sampler2D data_map : filter_linear, repeat_disable;
uniform sampler2D tree_cover : filter_linear, repeat_disable;
uniform bool trees_visible = true;
uniform sampler2D turf : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 grid;
uniform vec3 walker;
uniform float cutaway;
uniform float rim_height;
varying vec3 p;
varying vec3 face;

float grain(vec2 q) {
	vec3 r=fract(q.xyx*vec3(.1031,.103,.0973));
	r+=dot(r,r.yzx+33.33);
	return fract((r.x+r.y)*r.z);
}

void vertex(){
	p=VERTEX/grid.w;
	face=NORMAL;
	if(!IN_SHADOW_PASS) VERTEX.y-=max(0.,VERTEX.y-rim_height)*cutaway;
}

void fragment(){
	if (p.y < -4.) discard;
	vec2 uv=(p.xz-grid.xy)/grid.z;
	vec4 cell=texture(data_map,uv);
	float cover=trees_visible ? texture(tree_cover,uv).r : 0.;
	vec2 tex=face.y>.5?p.xz:vec2(p.x+p.z,p.y);
	float px=grain(floor(tex*14.));
	float group=grain(floor(tex*4.));
	float fine=.80+.19*group+.16*px;
	float scatter=grain(floor(tex*2.))-.5;
	float path=smoothstep(.14,.85,cell.g+.37*group+.23*px-.33+.23*scatter);
	path*=.85+.14*group;
	vec3 earth=mix(vec3(.22,.112,.04),vec3(.35,.184,.07),cell.g)*fine;
	vec3 grass=texture(turf,p.xz).rgb*mix(vec3(.57,.86,.83),vec3(1.20,1.04,.87),cell.b)*(.72+.55*cell.a);
	float height=p.y*grid.w;
	if(!ridge_enabled && height>3.0 && p.z<0.)discard;
	if(!exterior_enabled && height>3.0 && p.z>=0.)discard;
	float fold=(cell.r*255.-80.)*.25-p.y;
	if(!atlas_enabled) grass=vec3(.19,.38,.072)*fine;
	float contact=corner_response ? 1.-.37*smoothstep(.0,.18,fold) : 1.;
	float rim=smoothstep(.04,.18,-fold)*(.06+.14*step(.67,px));
	float highland=smoothstep(3.2,12.,height+6.*(cell.a-.6));
	vec3 stone=mix(vec3(.119,.153,.167),vec3(.33,.36,.351),.53*cell.a+.27*grain(floor(tex))+.2*group)*fine;
	stone*=stone_gain;
	vec3 surface=mix(grass,stone,highland);
	float growth=smoothstep(.42,.74,cell.b+.25*group)*smoothstep(1.,4.,height)*(1.-smoothstep(8.,12.,height));
	surface=mix(surface,grass*.64,growth*moss*.85);
	if(face.y<.5){
		float top=(texelFetch(data_map,ivec2(floor(p.xz-grid.xy-face.xz*.48)),0).r*255.-80.)*.25;
		float lip=1.-smoothstep(.09,.18,top-p.y-.1*group);
		vec3 bank=mix(vec3(.22,.113,.044)*fine,stone,smoothstep(.8,3.7,top));
		surface=mix(bank,surface*.84,lip);
		surface=mix(surface,grass*.54,growth*vines*step(.36,grain(floor(tex*vec2(4.,.65)))));
	}
	surface=mix(surface,vec3(.78,.84,.88)*fine,smoothstep(17.,19.,height+cell.a*2.7+px*.5));
	vec3 delta=p*grid.w-walker;
	float foot=1.-smoothstep(.04,.52,length(delta*vec3(1.,.84,1.15)));
	vec3 world=p*grid.w;
	float cloud=world_cloud_shade(world);
	float sky=gaf_ground_canopy_sky(gaf_spruce_sky(world,CAMERA_POSITION_WORLD));
	ALBEDO=mix(surface,earth*path_gain,path)*(contact+rim)*(1.-.43*cover)*(1.-.48*foot);
	ALBEDO*=mix(1.,cloud,direct_gain);
	AO=sky*mix(1.,.6+.4*cell.a,legacy_sky);
	if(surface_response)EMISSION=ALBEDO*.025*sky;
	ROUGHNESS=1.;
	FOG=gaf_surface_mist(SCREEN_UV,-VERTEX.z,INV_VIEW_MATRIX[3].xyz,-INV_VIEW_MATRIX[2].xyz,vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]));
}
