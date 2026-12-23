shader_type spatial;
render_mode diffuse_lambert;
uniform float fade=1.;
varying vec3 pos;
varying vec3 axis;
float hash(vec3 p){
	p = fract(p * vec3(.1031, .11369, .13787));
	p += dot(p,p.yzx + 19.19);
	return fract((p.x+p.y)*p.z);
}
float field(vec2 uv){
	vec2 i=floor(uv), f=fract(uv);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(vec3(i,0.)),hash(vec3(i+vec2(1,0),0.)),f.x),
		mix(hash(vec3(i+vec2(0,1),0.)),hash(vec3(i+1.,0.)),f.x),f.y);
}
void vertex(){
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	axis = MODEL_NORMAL_MATRIX * NORMAL;
}
void fragment(){
	if (!IN_SHADOW_PASS && fade < 1. && fract(52.9829189*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715)))) >= fade) { discard; }
	vec3 p=(pos-axis*.001)*19.;
	vec3 cell=floor(p);
	float detail=1.-smoothstep(.6,2.1,length(fwidth(p)));
	float grit=(hash(cell)-.5)*detail+.84*(hash(floor(cell*.31))-.5)+.62*(hash(floor(cell*.1))-.5);
	vec3 base=pow(COLOR.rgb,vec3(2.2));
	float top=max(axis.y,0.);
	float wall=1.-abs(axis.y);
	float rain=field((pos.xz+vec2(pos.z,pos.x)*.1)*3.7+pos.y*.18);
	float stains=field(pos.xz*.45+pos.y*.25)+grit*.21;
	float dirt=(1.-smoothstep(.1,1.3,pos.y+stains*.6))*.47*wall+stains*.27+wall*rain*.27;
	base=mix(base,vec3(dot(base,vec3(.26,.66,.08))),.24);
	base*=vec3(.93,.985,1.)*(1.+.25*grit)*(1.-dirt);
	float wet=0.;
	if(top>.8 && pos.y<.04) {
		float pooling=field(pos.xz*vec2(.38,.65))+field(pos.xz*1.5)*.26+.07*grit;
		wet=smoothstep(.79,.85,pooling)*step(.001,pos.y+.19)*step(.001,abs(pos.y+.008)-.001);
		float moss=smoothstep(.74,1.03,stains+rain*.1);
		base=mix(base,vec3(.058,.084,.036),moss*.84);
		base*=1.-wet*.46;
		if(pos.y<-.05){
			base*=.68+.36*stains;
			if(COLOR.r>.62) base*=smoothstep(.04,.48,rain+grit*.4)*.74+.21;
		}
		// Overcast sky broken by ripples in shallow standing water.
		EMISSION=vec3(.068,.097,.12)*wet*(.39+.4*rain+.26*grit);
	}
	ALBEDO=base;
	ROUGHNESS=mix(.85,.29,wet);
	SPECULAR=.23;
	if(COLOR.r>.998 && COLOR.g>.79 && COLOR.b<.77 && COLOR.b>.29) EMISSION=pow(COLOR.rgb,vec3(2.2))*1.68;
}
