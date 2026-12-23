shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float fade=1.;
uniform float power=1.;
uniform sampler2D contact : filter_linear,repeat_disable;
uniform vec3 contact_field;
uniform vec2 paving_origin;
uniform float street_power=1.;
varying vec3 p;
varying vec3 axis;

float patch(vec2 xy){
	vec3 a=fract(xy.xyx*vec3(.1031,.11369,.13787));
	a+=dot(a,a.yzx+19.19);
	return fract((a.x+a.y)*a.z);
}
// Opaque surface tags match FinishType in fixtures.gd. Material coordinates
// follow the block axes. The noise stays attached while rotating the camera.
const int WALL=1;
const int ROOF=2;
const int GLASS=3;
const int CLOTH=4;
const int WOOD=5;
const int METAL=6;
const int STONE=7;
const int ARCADE=8;
const int WALK=9;
const int ASPHALT=10;
const int PAINT=11;
const int KERB=12;
const int LEAF=13;
const int AWNING=14;
varying flat int finish;

float cracks(vec2 q, float scuff){
	// A broken diagonal joint with one short branch, confined to its own tile.
	vec2 local=mod(q,vec2(6.,4.))-vec2(3.,2.);
	float seed=patch(floor(q/vec2(6.,4.)));
	float path=local.x-(seed-.5)*2.-local.y*(.84-seed*1.65);
	float width=abs(path-.16*sin(4.*local.y+seed*8.)-.13*scuff);
	float branch=abs(local.y-.53*(path-.14)-.16*scuff-.42*(seed-.5));
	if(path>.06 && path<1.12)width=min(width,branch);
	return (1.-smoothstep(.02,.066,width))*(1.-smoothstep(1.31,1.89,abs(local.y)));
}

vec3 age_surface(vec3 base, vec2 uv, float contact_shadow){
	vec2 q=floor(uv*15.)/15.;
	float chip=patch(floor(uv*15.));
	float scuff=patch(floor(q*vec2(6.,8.)));
	float island=patch(floor(q*2.7));
	float tone=chip*.35+scuff*.30+island*.35;
	float speckle=.146*(chip-.5)+.16*(scuff-.5)+.135*(island-.5);

	if(finish==ASPHALT || finish==PAINT){
		vec3 road=vec3(.09,.089,.102);
		float crack=cracks(q,scuff);
		if(finish==PAINT){
			float flake=smoothstep(.60,.76,tone+.15*crack);
			base=mix(base*.61,road,flake);
		}
		return base*(1.29+speckle*1.92+.46*(patch(floor(q*1.18))-.5)+.52*(patch(floor(q*.71))-.5))*(1.-.63*crack);
	}
	if(finish==KERB){
		float joint=min(abs(fract(p.x*1.5)-.5),abs(fract(p.z*1.5)-.5));
		return base*(.64+.43*axis.y+speckle)*(1.-.4*float(joint<.022));
	}
	if(finish==WALK || finish==ARCADE){
		vec2 cell=finish==ARCADE?vec2(1.6,1.55):vec2(1.,1.);
		vec2 course=p.xz;
		if(finish==ARCADE)course=vec2(p.x-paving_origin.x,abs(p.z-paving_origin.y)-4.);
		vec2 grid=course/cell;
		vec2 d=abs(fract(grid+.5)-.5)*cell;
		float seam=min(d.x,d.y);
		float erode=1.-smoothstep(.007,.024,seam-.075*max(tone-.57,0.));
		float plate=patch(floor(grid));
		float fiss=cracks(q,scuff)*smoothstep(.54,.72,plate);
		base*=vec3(.994,.95,.99)*(1.+speckle+.23*(plate-.5)+.15*(island-.5));
		base*=1.-.42*erode-.39*fiss;
		float joint=1.-smoothstep(.0,.18,seam);
		float moss=smoothstep(.759,.85,tone+.112*joint+.29*contact_shadow+.08*fiss);
		return mix(base,vec3(.112,.113,.024)*(.64+scuff),moss*.79);
	}
	if(finish==WALL){
		float cloud=patch(floor(q*vec2(1.65,1.86)));
		float streak=patch(floor(q*vec2(8.,1.4)));
		float stain=patch(floor(q*vec2(2.,.62)))*.26+streak*.27+tone*.47;
		float edge=1.-smoothstep(.0,.8,p.y);
		float drip=1.-smoothstep(.0,1.05,mod(3.96-p.y,3.16));
		float seam=abs(fract(p.y*3.25+.5)-.5);
		float run=abs(fract(uv.x*1.52+.5*mod(floor(p.y*3.25),2.)+.5)-.5);
		float exposed=smoothstep(.59,.68,tone*.36+stain*.26+cloud*.38+.14*edge);
		vec3 clay=mix(vec3(.29,.155,.083),vec3(.47,.238,.123),smoothstep(.04,.31,base.r-base.b));
		base=mix(base,clay*(.75+scuff),exposed*.8);
		base*=1.12+.36*(tone-.5)+.27*(island-.5)+.4*(stain-.5)+.34*(cloud-.5);
		base*=1.-.31*float(min(seam,run*2.)<.033)*(.32+exposed*.65);
		float patina=smoothstep(.645,.741,stain+.18*edge+.143*drip);
		return mix(base,vec3(.087,.095,.019)*(.45+chip),patina*.66)*(1.-edge*.32-drip*.21);
	}
	if(finish==ROOF){
		base*=1.10+1.11*(tone-.5)+.32*(patch(floor(q*.95))-.5);
		return mix(base,vec3(.154,.142,.027),smoothstep(.676,.788,tone)*.83);
	}
	if(finish==GLASS){
		// Broken profiles are real mesh edges. Keep the reflected band in the glass.
		return base*(.93+.47*(tone-.5)+.24*sin(uv.x*3.6+p.y*4.2));
	}
	if(finish==CLOTH || finish==AWNING){
		base=mix(base,vec3(.266,.192,.129),finish==CLOTH?.23:.103);
		base*=.77+.25*scuff+.11*(chip-.5);
		if(finish==AWNING){
			float join=abs(fract(p.x*2.69)-.5);
			base*=1.22+.21*(patch(vec2(floor(p.x*2.69+.5),0.))-.5)-.36*float(join<.032);
		}
		return mix(base,vec3(.35,.25,.157),smoothstep(.653,.754,tone)*.59);
	}
	if(finish==WOOD){
		float grain=patch(floor(uv*vec2(2.,21.)));
		return base*(.77+.43*(grain-.5)+.45*(tone-.5)+.21*axis.y);
	}
	if(finish==METAL){
		return mix(base,vec3(.27,.083,.028),smoothstep(.619,.73,tone)*.76);
	}
	if(finish==LEAF)return mix(base*vec3(.84,.72,.5),vec3(.22,.16,.035),.19)*(.93+speckle);
	return base*(.87+.48*(tone-.5)+.12*axis.y);
}

void vertex(){
	finish=int(round((1.-COLOR.a)*15.));
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(NORMAL);
}
void fragment(){
	if(!IN_SHADOW_PASS && fade<1. && fract(52.9829*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.00584))))>=fade) discard;
	vec2 uv=axis.y>.65?p.xz:(axis.x>axis.z?p.zy:p.xy);
	vec3 c=COLOR.rgb;
	bool timber=c.r>1.25*c.g && c.g>c.b*1.2;
	bool turf=c.g>c.r && c.g>c.b && p.y<=.012;
	vec2 id=floor(uv*(turf?5.:14.));
	float grain=patch(id);
	float mass=patch(floor(id/(timber?vec2(4,1):vec2(2.))));
	float tint=(mass-.5)*.19+(grain-.5)*.115;
	if(turf)tint+=.25*(patch(floor(id/5.))-.5);
	if(timber){
		tint+=.11*(patch(floor(id/vec2(6.,1.)))-.5);
		if(c.r<.53) tint+=.36*(patch(floor(id/vec2(1.45,4.)))-.5);
	}
	if(axis.y>.98 && p.y>=0. && p.y<.04){
		float root=length(p.xz-vec2(-21.,0.));
		tint-=.27*(1.-smoothstep(.67,2.66,root));
	}
	vec3 base=pow(c,vec3(2.16))*(1.+tint);
	float mask=0.;
	if(p.y<.51 && contact_field.z!=0.){
		vec2 uv_foot=(p.xz-contact_field.xy)*contact_field.z+.5;
		if(max(abs(uv_foot.x-.5),abs(uv_foot.y-.5))<.5)
			mask=texture(contact,uv_foot).r*(1.-smoothstep(.035,.51,p.y));
	}
	if(finish!=0)base=age_surface(base,uv,mask);
	if(mask>0.){
		base*=1.-mask*mix(.44,1.,axis.y);
	}
	if(finish==METAL && c.r>.993 && c.g>.81 && c.b<.48)base=mix(vec3(.22,.158,.085),base,power*street_power);
	ALBEDO=base;
	float metal=(1.-smoothstep(.58,.76,c.r))*(1.0-smoothstep(.025,.118,abs(c.r-c.b)+abs(c.g-c.b)));
	if(finish!=0)metal=finish==METAL?1.:0.;
	ROUGHNESS=turf?.97:mix(timber?.64:.81,.43,metal);
	SPECULAR=turf?.08:mix(.23,.51,metal);
	// Small warm return on vertical faces. Keep indirect light below the sun.
	EMISSION=base*vec3(.077,.053,.038)*(1.-axis.y);
	if(finish==GLASS){
		ROUGHNESS=.54;
		SPECULAR=.15;
		EMISSION+=base*.15;
	}
	if(c.r>.993 && c.g>.81 && c.b<.48) EMISSION+=vec3(2.8,1.36,.34)*power*(finish==METAL?street_power:1.);
}
