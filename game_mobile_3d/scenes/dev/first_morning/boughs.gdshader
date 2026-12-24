shader_type spatial;
render_mode specular_disabled;
uniform vec3 overlook;
uniform float gold;
varying vec3 local;
varying vec3 axis;
varying float leaf;
varying float age;
varying float sky;
varying float crown;

float noise_cell(vec2 uv){
	vec3 v=fract(vec3(uv.xyx)*vec3(.1031,.103,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}

void vertex(){
	vec3 base=MODEL_MATRIX[3].xyz;
	if (overlook.y < -1.) {
		vec3 target=CAMERA_POSITION_WORLD+overlook;
		float amt=clamp((base.y+6.-target.y)/(-overlook.y),0.,1.);
		vec2 sightline=target.xz-overlook.xz*amt;
		// Preserve the opening past the fire in the high camp composition.
		vec2 across=vec2(10.,-8.)*(1.-amt);
		float u=clamp(dot(base.xz-sightline,across)/max(.001,dot(across,across)),0.,1.);
		float camp=1.-smoothstep(6.,18.,length(target));
		if(distance(base.xz,sightline+across*u*camp)<6.6) VERTEX=vec3(0.);
	}
	// Keep enough headroom below even the smaller trees beside the track.
	float size=length(MODEL_MATRIX[1].xyz);
	VERTEX.y+=max(0.,3.72/size-4.45)*smoothstep(0.,3.8,VERTEX.y);
	local=VERTEX;
	axis=NORMAL;
	leaf=1.-step(.5,COLOR.g);
	crown=clamp(local.y/17.,0.,1.);
	float phase=sin(base.x*.39+base.z*1.71);
	age=COLOR.r*(1.+.12*phase);
	sky=clamp(.5+.5*NORMAL.y,0.,1.);
	VERTEX.x+=sin(TIME*1.47+phase*3.+VERTEX.y*.2)*.099*crown*crown;
}
void fragment(){
	vec2 face=abs(axis.y)>.5 ? local.xz : vec2(local.x+local.z,local.y);
	vec2 texel=face*mix(vec2(7.,1.8),vec2(3.5),leaf);
	float fine=noise_cell(floor(texel));
	float wide=noise_cell(floor(texel*.5));
	float patch=.48+.56*wide+.41*fine;
	float rim=smoothstep(.91,.998,UV.y)*(1.-abs(axis.y))*step(.53,fine);
	vec3 c;
	if(leaf>.5){
		float open=smoothstep(.18,1.,crown);
		float tip=min(1.,length(local.xz)*(.25+.34*crown));
		float ao=.41+.36*UV.y+.33*tip;
		c=mix(vec3(.045,.245,.197),vec3(.148,.35,.157),open*.72+tip*.22);
		c*=ao*(.58+.59*sky);
		c+=vec3(.065,.096,.055)*rim;
	}else{
		c=vec3(.35,.141,.078)*(.5+.59*smoothstep(.0,1.95,local.y));
		c+=vec3(.09,.05,.015)*rim;
	}
	ALBEDO=c*age*patch;
	ROUGHNESS=1.;
}
void light(){
	float incident=max(0.,dot(NORMAL,LIGHT));
	vec3 lift=vec3(1.);
	if(LIGHT_IS_DIRECTIONAL){
		float lit=leaf*gold*(.4+.6*crown);
		lift=mix(lift,vec3(2.44,1.49,.96),lit);
		incident+=lit*.16*sky;
	}
	DIFFUSE_LIGHT+=LIGHT_COLOR*lift*(ATTENUATION*incident/PI);
}
