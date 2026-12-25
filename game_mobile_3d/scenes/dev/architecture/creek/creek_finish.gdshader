shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D patterns : filter_nearest_mipmap, repeat_enable;
uniform sampler3D joints : filter_linear, repeat_disable;
uniform mat4 to_store;
uniform float night;
uniform bool cutaway;
uniform float eye_distance;
uniform bool power = true;
varying vec3 p;
varying vec3 n;
varying vec2 plane;
varying flat vec4 spec;
varying flat float bevel;
varying vec3 local;
void vertex(){
	vec3 sides=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 keep=vec3(UV.x==0.?1.:0.,UV.x==1.?1.:0.,UV.x==2.?1.:0.);
	VERTEX-=sign(VERTEX)*(1.-keep)*INSTANCE_CUSTOM.x/sides;
	local=VERTEX*sides;
	vec3 face=abs(NORMAL);
	bool top=face.y>.75;
	plane=top?local.xz:face.x>.75?local.zy:local.xy;
	if(INSTANCE_CUSTOM.w>.5)plane=plane.yx;
	spec=INSTANCE_CUSTOM;
	vec3 dir=normalize(MODEL_MATRIX[0].xyz*NORMAL.x/sides.x+MODEL_MATRIX[1].xyz*NORMAL.y/sides.y+MODEL_MATRIX[2].xyz*NORMAL.z/sides.z);
	NORMAL=normalize(NORMAL*sides);
	n=mat3(to_store)*dir;
	p=(to_store*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	bevel=float(max(face.x,max(face.y,face.z))<.98);
}
float occ(vec3 a){
	return texture(joints,(a+vec3(24.,1.,20.))/vec3(48.,12.,48.)).r;
}
void fragment(){
	if(cutaway && !IN_SHADOW_PASS && p.y>.22 && VERTEX.z > -eye_distance+.65){
		// Dissolve only the player-facing occluder. Leave the floor and shadows intact.
		float r=length((VERTEX.xy-vec2(0.,.66))*vec2(.84,.72));
		float screen=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.00584))));
		if(r<.6 || (r<1.95 && screen>smoothstep(.6,1.95,r)))discard;
	}
	float id=spec.y;
	vec2 cell=plane*.25;
	if(id==3.)cell/=1.22;
	vec2 grid=vec2(mod(id,4.),floor(id/4.));
	vec2 uv=(grid+clamp(fract(cell),vec2(.008),vec2(.992)))*.25;
	float pat=textureGrad(patterns,uv,dFdx(cell)*.25,dFdy(cell)*.25).r;
	vec3 col=COLOR.rgb*mix(.5,1.5,pat);
	vec3 normal=normalize(n);
	vec3 u=normalize(cross(normal,abs(normal.y)>.92?vec3(1,0,0):vec3(0,1,0)));
	vec3 v=cross(normal,u);
	vec3 q=p+normal*.158;
	float ao=1.-clamp(.246*(occ(q+u*.19)+occ(q-u*.19)+occ(q+v*.19)+occ(q-v*.19)),0.,.58);
	if(id==6.)ao*=1.-.113*(occ(q+u*.315)+occ(q-u*.315)+occ(q+v*.315)+occ(q-v*.315));
	float grain=fract(dot(floor(p*16.),vec3(.319,.713,.434)));
	float rim=mix(.038,.24,step(.74,grain))*(id==4.?1.3:id==3.?.8:.53);
	col+=bevel*(sqrt(col)+.095)*vec3(1.,.95,.85)*rim;
	if(id==7.){
		vec2 t=abs(fract((p.xz+vec2(.46,.17))/vec2(2.86,8.))-.5);
		col*=.89+.13*pat+.10*grain-.13*(1.-smoothstep(.04,.16,abs(t.x-.31)))*smoothstep(17.,21.,p.z);
	}
	ALBEDO=col*ao;
	ROUGHNESS=id==4.?.46:.91;
	SPECULAR=id==4.?.34:.11;
	// Broad fluorescent bounce beneath the ceiling. Only shop surfaces receive it.
	vec2 margin=vec2(16.95,9.98)-abs(p.xz);
	float inside=smoothstep(-.4,.23,min(margin.x,margin.y))*(1.-smoothstep(4.6,5.,p.y));
	float spill=inside*(.30+.28*night)*(.72+.28*cos(1.48*p.x)*cos(1.36*p.z));
	float porch=smoothstep(9.9,10.3,p.z)*(1.-smoothstep(12.,15.,p.z))*(1.-smoothstep(15.,17.,abs(p.x)))*(1.-smoothstep(3.25,4.,p.y));
	float energy=spec.z*(.43+night*1.45)+spill+porch*(.16+.38*night);
	EMISSION=col*ao*(power?energy*vec3(1.,.944,.87):vec3(.04));
}
