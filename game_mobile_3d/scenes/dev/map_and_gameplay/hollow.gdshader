shader_type spatial;
render_mode diffuse_burley, specular_disabled;
#include "res://materials/world_map_mist.gdshaderinc"
#include "res://materials/world_map_clouds.gdshaderinc"
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
#include "../wilderness/joinery_tiles.gdshaderinc"
varying flat vec2 tile;
varying vec3 p;
void vertex(){
	tile=UV2;
	p=VERTEX;
}
float grain(vec2 pos){
	vec3 q=fract(pos.xyx*vec3(.117,.143,.197));
	q+=dot(q,q.zyx+17.7);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec3 tint=pow(COLOR.rgb,vec3(2.18));
	vec2 pivot=tile==vec2(32.,0.)?vec2(.5):vec2(0.);
	vec3 c=joinery_tile(tint,pivot+(UV-pivot)/1.22,tile,0);
	float noise=grain(floor(p.xz*13.+p.y*9.));
	if(tile.x<0.) c*=.96+.08*noise;
	if(p.y<.07 && tint.r<.63){
		c*=.85+.18*grain(floor(p.xz*2.3))+.12*noise;
		if(tint.b>.16 && tint.r<.48){
			vec2 f=fract(p.xz/1.8);
			c*=mix(.74,1.,step(.014,min(f.x,f.y)));
		}
	}
	if(COLOR.a>.01)c+=(.055+sqrt(c))*COLOR.a*(.055+.18*step(.76,noise));
	c*=mix(.67,1.,smoothstep(.06,.72,p.y)+1.-step(.065,p.y));
	ALBEDO=c*world_cloud_shade((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz);
	ROUGHNESS=.93;
	if(COLOR.r>.98 && COLOR.g>.69 && COLOR.b<.49)EMISSION=vec3(2.4,1.35,.31);
	else EMISSION=c*.047;
	FOG=gaf_surface_mist(SCREEN_UV,-VERTEX.z,INV_VIEW_MATRIX[3].xyz,-INV_VIEW_MATRIX[2].xyz,vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1]));
}
