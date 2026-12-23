shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled;

// Mobile, reverse Z. World-space drift stays attached to the street during camera turns.
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 focus;
uniform float strength = 1.;
uniform vec3 lamps[6];
uniform vec3 fixtures;

float hash(vec2 p) {
	vec3 p3 = fract(p.xyx * vec3(.1031,.103,.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float noise(vec2 v) {
	vec2 i=floor(v), f=fract(v);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}

void vertex() {
	POSITION = vec4(VERTEX.xy,1.,1.);
}
void fragment(){
	float z = texture(scene_depth, SCREEN_UV).r;
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.-1.,z,1.);
	vec3 w = (INV_VIEW_MATRIX * vec4(p.xyz / p.w,1.)).xyz;
	vec3 ray = INV_VIEW_MATRIX[2].xyz;
	float d = length(w.xz-focus.xz);
	float dist = -dot(w-focus,ray);
	float far_air = smoothstep(2.,35.,max(dist,d*.59));
	float veil = smoothstep(2.,18.,d);
	// Integrate a thin layer at ankle height and another near head height.
	float ground = 0.;
	for(int i=0;i<4;i++){
		float h = .39 + float(i)*.64;
		vec2 uv = w.xz + ray.xz*((h-w.y)/max(.15,ray.y));
		uv = uv*vec2(.118,.23) - TIME*vec2(.044,.024);
		float roll = noise(uv + .7*noise(uv*1.83+TIME*.048));
		float eddy = noise(uv*3.4-TIME*.035);
		ground += (1.-smoothstep(h-.45,h+.48,w.y))*smoothstep(.25,.98,roll*.72+eddy*.28)*.155;
	}
	float alpha = clamp(strength*(.013 + .084*veil + .86*far_air + ground*(.07+.82*veil)),0.,.985);
	vec3 col=mix(vec3(.139,.208,.235),vec3(.27,.358,.395),far_air);
	vec3 glow=vec3(0.);
	for(int i=0;i<6;i++){
		if((i==2 || i==5) && fixtures.x<.5 || i==3 && fixtures.y<.5 || i==4 && fixtures.z<.5) continue;
		vec3 v=lamps[i]-w;
		float along=dot(v,ray);
		vec3 r=v-ray*along;
		float rr=dot(r,r);
		float halo=.34*exp(-rr*2.35)+.074*exp(-rr*.23);
		glow+=vec3(1.,.49,.145)*halo*smoothstep(-.18,.17,along);
	}
	float edge=smoothstep(.26,.74,length(SCREEN_UV-.5))*.43;
	ALPHA=alpha+(1.-alpha)*edge;
	ALBEDO=(col*alpha+glow)*(1.-edge)/max(.001,ALPHA);
}
