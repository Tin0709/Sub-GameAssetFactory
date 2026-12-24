shader_type spatial;
render_mode diffuse_lambert,specular_disabled;
varying vec3 p;
varying vec3 n;
uniform bool summer_house = false;
uniform bool has_mill = false;
uniform vec3 mill;
uniform vec2 bend;
float h(vec2 id){
	vec3 t=fract(id.xyx*vec3(.1132,.1731,.1031));
	t+=dot(t,t.yxz+31.32);
	return fract((t.x+t.y)*t.z);
}
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec2 q=floor(p.xz*16.)/16.;
	float a=h(q*16.), b=h(floor(q*3.)), c=h(floor(q*.77));
	float mix1=.5+.29*sin(q.x*.53+sin(q.y*.4))+.21*sin(q.y*.43+sin(q.x*.25));
	vec3 grass=mix(vec3(.085,.168,.036),vec3(.28,.356,.082),mix1);
	float stone=max(smoothstep(.48,.85,1.-n.y+.19*b),smoothstep(38.,59.,p.y));
	float snow=smoothstep(74.,80.,p.y+sin(q.x*.13)*5.+5.*c+8.*n.y);
	snow*=smoothstep(.3,.86,n.y+.19*b);
	vec3 base=mix(grass,vec3(.18,.16,.17),stone);
	base=mix(base,vec3(.65,.65,.69),snow);
	if(length(p.xz)<80.){
		float foot=q.x-(10.7-.83*q.y+2.26*sin(q.y*.29));
		float track=abs(foot)*.81+max(0.,-q.y);
		if(has_mill){
			float lane=abs(q.y-(4.+14.*smoothstep(-20.,-6.,q.x)))*.8+max(0.,max(-32.-q.x,q.x+5.));
			track=min(track,lane);
		}
		if(summer_house){
			float branch=abs(q.y-mix(6.,bend.y+7.,smoothstep(8.,29.,q.x))-1.2*sin((q.x-8.)*TAU/(bend.x-8.)))+max(0.,8.-q.x);
			if(q.x>bend.x) branch=abs(length(q-bend)-7.)+max(0.,bend.y-q.y);
			track=min(track,branch);
		}

		float apron=max(abs(q.x)-5.9,abs(q.y)-4.28);
		float edge=min(track-1.08,apron-.32);
		edge=min(edge,length(q-vec2(10.8,0.))-1.38);
		float yard=0.;
		if(has_mill){
			vec2 local=(q-mill.xy)/mill.z;
			edge=min(edge,max(abs(local.x)-3.6,abs(local.y-2.75)-1.9)*mill.z);
			yard=1.-smoothstep(4.5,10.,length(local-vec2(0.,3.)));
		}
		float dirt=1.-smoothstep(-.14,.19,edge+.48*(b-.5)+.25*(a-.5));
		base=mix(base,mix(vec3(.218,.116,.056),vec3(.469,.282,.137),c*.46+b*.48),dirt);
		base=mix(base,vec3(.5,.276,.093)*(.91+.13*b+.11*c),yard*dirt);
		base*=mix(.43,1.,smoothstep(.04,1.,apron+.18));
	}
	ALBEDO=base*(.71+.26*a+.21*b+.14*c);
	ROUGHNESS=1.;
}
