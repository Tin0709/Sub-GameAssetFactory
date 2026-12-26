shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D leaf:filter_nearest,repeat_disable;
uniform float breeze=1.;
uniform vec3 jade=vec3(-999.);
uniform bool follow=false;
uniform bool close_up=false;
uniform float reach=62.;
uniform bool fallow=false;
varying vec3 tone;
varying float top;
varying float ink;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	float h=UV.y;
	float t=TIME;
	float front=dot(root.xz,vec2(.316,.203))-t*.95;
	float gust=smoothstep(-.6,.98,sin(front)+.21*sin(dot(root.xz,vec2(.98,-.76))-t*2.48));
	float wave=(gust*1.49-.37)*breeze;
	vec2 delta=root.xz-jade.xz;
	float d=length(delta);
	vec2 push=delta/max(.04,d)*(1.-smoothstep(.06,1.24,d))*(1.-smoothstep(.4,1.6,abs(root.y-jade.y)));
	vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float view_dist=distance(root,CAMERA_POSITION_WORLD);
	float fade=1.-smoothstep(reach*.72,reach,view_dist);
	float cover=0.;
	if(follow){
		vec3 eye=INV_VIEW_MATRIX[2].xyz;
		vec3 dif=root-jade;
		float s=clamp(dot(dif.xz,eye.xz)/max(.01,dot(eye.xz,eye.xz)),0.,3.);
		cover=(1.-smoothstep(.13,.92,length(dif.xz-eye.xz*s)))*(1.-smoothstep(.9,2.9,s*eye.y));
	}
	float down=fallow?INSTANCE_CUSTOM.r:0.;
	pos.xz+=h*h*(vec2(.135,.085)*wave+push*.51+vec2(.54,.16)*down+cover*.31*sign(delta.x)*vec2(1.,.22));
	pos.y=root.y+(pos.y-root.y)*fade*(1.-.76*cover)*(1.-.77*down);
	VERTEX=(inverse(MODEL_MATRIX)*vec4(pos,1.)).xyz;
	tone=mix(COLOR.rgb,vec3(.327,.211,.043),down*.73);
	top=h;
	ink=INSTANCE_CUSTOM.g;
}
void fragment(){
	vec4 sprite=texture(leaf,vec2((clamp(UV.x,.005,.995)+ink)*.25,clamp(UV.y,.008,.992)));
	if(sprite.a<.5)discard;
	NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(.09,.96,.18));
	ALBEDO=tone*mix(.36,1.19,top)*sprite.rgb;
	EMISSION=tone*top*.041;
}
