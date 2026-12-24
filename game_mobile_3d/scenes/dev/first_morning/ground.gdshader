shader_type spatial;
render_mode specular_disabled;
uniform sampler2D data_map : filter_linear, repeat_disable;
uniform sampler2D turf : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 grid;
varying vec3 p;
varying vec3 n;
float hash(vec2 uv){
	vec3 v=fract(uv.xyx*vec3(.1031,.103,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
void vertex(){
	p=VERTEX/grid.w;
	n=NORMAL;
}
void fragment(){
	vec2 uv=(p.xz-grid.xy)/grid.z;
	vec4 data=texture(data_map,uv);
	vec2 face=n.y>.5?p.xz:vec2(p.x+p.z,p.y);
	float fine=hash(floor(face*12.));
	float patch=hash(floor(face*4.));
	float grit=.78+.26*patch+.18*fine;
	float trail=smoothstep(.27,.69,data.g+patch*.28+fine*.17-.22);
	vec3 soil=mix(vec3(.30,.127,.046),vec3(.49,.269,.105),data.g)*grit;
	vec3 grass=texture(turf,face).rgb*mix(vec3(.62,.89,.85),vec3(1.57,1.29,.67),data.b);
	grass*=.66+.65*data.a;
	float top=(texture(data_map,uv-n.xz*.5/grid.z).r*255.-80.)*.25;
	if(n.y<.5){
		top=(texelFetch(data_map,ivec2(floor(p.xz-grid.xy-n.xz*.48)),0).r*255.-80.)*.25;
		float lip=1.-smoothstep(.095,.18,top-p.y-.085*patch);
		grass=mix(vec3(.195,.088,.038)*grit,grass*.93,lip);
		soil*=.86;
	}
	float delta=(data.r*255.-80.)*.25-p.y;
	float contact=1.-.34*smoothstep(.0,.135,delta);
	float edge=smoothstep(.045,.125,-delta)*(.08+.19*step(.64,fine));
	vec2 seat=max(abs(p.xz*grid.w-vec2(-2.32,0.))-vec2(.24,1.68),vec2(0.));
	contact*=.56+.44*smoothstep(.0,.53,length(seat));
	contact*=.58+.42*smoothstep(.62,1.03,max(abs(p.x),abs(p.z))*grid.w);
	ALBEDO=mix(grass,soil,trail)*(contact+edge);
	ROUGHNESS=1.;
}
