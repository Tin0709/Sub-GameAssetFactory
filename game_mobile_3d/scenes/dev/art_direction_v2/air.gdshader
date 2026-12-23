shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 focus;
uniform float strength=1.;
uniform vec3 fixtures;
uniform float interior;
uniform vec3 lights[5];
uniform float lamp_power;
float hash(vec2 p) {
	vec3 k=fract(p.xyx*vec3(.1031,.103,.0973));
	k+=dot(k,k.yzx+33.33);
	return fract((k.x+k.y)*k.z);
}
float cloud(vec2 uv) {
	vec2 i=floor(uv), f=fract(uv);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex(){POSITION=vec4(VERTEX.xy,1.,1.);}
void fragment(){
	// Orthographic inverse projection. View-space contacts are evaluated in metres.
	float z=texture(depth_tex,SCREEN_UV).r;
	vec3 v=(INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.)).xyz;
	vec3 p=(INV_VIEW_MATRIX*vec4(v,1.)).xyz;
	vec3 ray=INV_VIEW_MATRIX[2].xyz;
	vec3 n=normalize(cross(dFdy(v),dFdx(v))+vec3(0.,0.,.00000001));
	n*=sign(n.z);
	float ao=0.;
	vec2 delta=vec2(1,0);
	for(int i=0;i<18;i++){
		float radius=.047+.48*float(i)/17.;
		vec2 offset=delta*radius;
		vec2 duv=offset*.5/vec2(INV_PROJECTION_MATRIX[0].x,INV_PROJECTION_MATRIX[1].y);
		float other=texture(depth_tex,SCREEN_UV+duv).r;
		vec3 diff=vec3(offset,(other-z)*INV_PROJECTION_MATRIX[2].z);
		float len=length(diff);
		ao+=max(0.,dot(n,diff)/len-.13)*(1.-smoothstep(.08,.86,len));
		delta=mat2(vec2(-.737,.676),vec2(-.676,-.737))*delta;
	}
	ao=min(.61,ao*.145);
	float d=length(p.xz-focus.xz);
	float foot=(1.-smoothstep(.22,.64,d))*(1.-smoothstep(.04,.19,abs(p.y-focus.y)));
	ao=max(ao,.59*foot);
	float air=smoothstep(6.,24.,max(-dot(p-focus,ray),d*.78));
	float cloudiness=0.;
	for(int i=0;i<3;i++){
		float h=.45+float(i)*.82;
		vec2 uv=(p.xz+ray.xz*((h-p.y)/max(.2,ray.y)))*vec2(.09,.17)-TIME*vec2(.047,.017);
		float flow=cloud(uv+cloud(uv*2.+TIME*.04)*.65);
		cloudiness+=smoothstep(.28,.9,flow)*(1.-smoothstep(h-.48,h+.4,p.y))*.16;
	}
	float haze=strength*(.96*air+smoothstep(4.,22.,d)*(.052+cloudiness));
	haze=clamp(haze*(1.-interior*(1.-smoothstep(5.,13.,d))),0.,.99);
	vec3 fog=mix(vec3(.041,.155,.18),vec3(.025,.102,.161),air);
	vec3 halo=vec3(0.);
	for(int i=0;i<5;i++){
		if((i==0 && fixtures.x<.5) || (i==2 && fixtures.z<.5))continue;
		vec3 to=lights[i]-p;
		float along=dot(ray,to);
		vec3 r=to-ray*along;
		float r2=dot(r,r);
		halo+=vec3(1.,.42,.068)*(.62*exp(-r2*3.6)+.061*exp(-r2*.48))*smoothstep(-.11,.15,along);
	}
	float edge=.33*smoothstep(.33,.74,length(SCREEN_UV-.5));
	float alpha=1.-(1.-ao)*(1.-haze)*(1.-edge);
	ALPHA=max(.018,alpha);
	ALBEDO=(fog*haze+halo*lamp_power)*(1.-edge)/ALPHA;
}
