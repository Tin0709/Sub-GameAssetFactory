shader_type spatial;
render_mode specular_disabled;
uniform sampler2D data_map : filter_linear, repeat_disable;
uniform sampler2D turf : source_color, filter_nearest_mipmap, repeat_enable;
uniform sampler2D tree_cover : filter_linear, repeat_disable;
uniform vec4 grid;
uniform float gold;
uniform float night;
uniform vec3 walker;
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
	float glade=1.-smoothstep(6.,15.,length(p.xz-vec2(24.,-16.)));
	data.b=max(data.b,.8*glade);
	vec2 face=n.y>.5?p.xz:vec2(p.x+p.z,p.y);
	float fine=hash(floor(face*12.));
	float patch=hash(floor(face*4.));
	float grit=.78+.26*patch+.18*fine;
	float trail=smoothstep(.27,.69,data.g+patch*.28+fine*.17-.22);
	vec3 soil=mix(vec3(.30,.127,.046),vec3(.49,.269,.105),data.g)*grit;
	vec3 grass=texture(turf,face).rgb*mix(vec3(.62,.89,.85),vec3(1.27,1.11,.77),data.b);
	grass*=.66+.65*data.a;
	grass*=mix(vec3(1.),mix(vec3(.82,.93,1.27),vec3(1.24,1.07,.74),data.b),gold);
	soil*=vec3(.92,.86,.72);
	float top;
	if(n.y<.5){
		top=(texelFetch(data_map,ivec2(floor(p.xz-grid.xy-n.xz*.48)),0).r*255.-80.)*.25;
		float lip=1.-smoothstep(.068,.124,top-p.y-.065*patch);
		grass=mix(vec3(.302,.141,.054)*grit,grass*.77,lip);
		soil*=.86;
	}
	float delta=(data.r*255.-80.)*.25-p.y;
	float contact=1.-.34*smoothstep(.0,.135,delta);
	float edge=smoothstep(.045,.125,-delta)*(.08+.19*step(.64,fine));
	vec2 seat=max(abs(p.xz*grid.w-vec2(-3.35,0.))-vec2(.24,1.68),vec2(0.));
	contact*=.56+.44*smoothstep(.0,.53,length(seat));
	contact*=.58+.42*smoothstep(.62,1.03,max(abs(p.x),abs(p.z))*grid.w);
	// Carry the palette of the streamed meadow cards across far slopes.
	float distant=smoothstep(24.,39.,length(p.xz*grid.w-walker.xz))*data.b;
	vec2 q=floor(p.xz*grid.w*3.)/3.;
	float wave=sin(.37*q.x+.7*sin(q.y*.4))+cos(q.y*.76+sin(q.x*.45));
	float spray=sin(.42*q.x+.19*q.y+.97*cos(q.y*.46))+cos(q.y*.38-.22*q.x+.41*sin(q.x*.81));
	vec3 field=mix(vec3(.33,.46,.094),vec3(.68,.55,.147),1.-smoothstep(-1.,-.35,spray));
	field=mix(field,vec3(.95,.78,.56),smoothstep(.55,1.45,wave)*step(.66,patch)*.69);
	grass=mix(grass,field*grit,distant*.63);
	float root=texture(tree_cover,uv).r;
	contact*=1.-.76*root;
	// Sky bounce from the open strip above the path keeps the tread readable.
	vec3 step_delta=p*grid.w-walker;
	float feet=1.-smoothstep(.035,.47,length(step_delta*vec3(1.,.84,1.22)));
	contact*=1.-.5*feet;
	float open_path=trail*smoothstep(2.2,6.,length(p.xz));
	ALBEDO=mix(grass,soil,trail)*(contact+edge);
	float break_light=.68+.25*sin(.67*p.z+.37*p.x)+.12*wave;
	EMISSION=grass*glade*gold*vec3(.35,.27,.084)*contact+contact*open_path*(soil*vec3(.61,.49,.26)*gold*break_light+vec3(.003,.006,.009)*night);
	ROUGHNESS=1.;
}
