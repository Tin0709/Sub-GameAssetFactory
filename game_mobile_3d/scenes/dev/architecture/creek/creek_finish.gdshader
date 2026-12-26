shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D patterns : filter_nearest_mipmap, repeat_enable;
uniform sampler3D joints : filter_linear, repeat_disable;
uniform mat4 to_store;
uniform float night;
uniform bool residence=false;
uniform bool flat_lod=false;
uniform bool loft=false;
uniform float upper_fade=0.;
uniform bool cutaway;
#include "res://scenes/dev/architecture/creek/sightline.gdshaderinc"
uniform sampler2D irradiance : filter_linear, repeat_disable;
uniform bool use_zones=false;
uniform bool use_spill=false;
uniform int finish_mode=2;
uniform float edge_gain[9];
uniform bool fuel_apron=false;
uniform float spill_start=9.7;
uniform float canopy_reveal=0.;
uniform bool power = true;
varying vec3 p;
varying flat vec3 n;
varying flat vec3 tangent_u;
varying flat vec3 tangent_v;
varying vec2 plane;
varying flat vec4 spec;
varying flat float bevel;
varying vec3 local;
void vertex(){
	vec3 sides=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 keep=vec3(UV.x==0.?1.:0.,UV.x==1.?1.:0.,UV.x==2.?1.:0.);
	if(!flat_lod)VERTEX-=sign(VERTEX)*(1.-keep)*INSTANCE_CUSTOM.x/sides;
	local=VERTEX*sides;
	vec3 face=abs(NORMAL);
	bool top=face.y>.75;
	plane=top?local.xz:face.x>.75?local.zy:local.xy;
	if(mod(INSTANCE_CUSTOM.w,2.)>.5)plane=plane.yx;
	spec=INSTANCE_CUSTOM;
	vec3 dir=normalize(MODEL_MATRIX[0].xyz*NORMAL.x/sides.x+MODEL_MATRIX[1].xyz*NORMAL.y/sides.y+MODEL_MATRIX[2].xyz*NORMAL.z/sides.z);
	NORMAL=normalize(NORMAL*sides);
	n=normalize(mat3(to_store)*dir);
	tangent_u=normalize(cross(n,abs(n.y)>.92?vec3(1,0,0):vec3(0,1,0)));
	tangent_v=cross(n,tangent_u);
	p=(to_store*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	bevel=float(max(face.x,max(face.y,face.z))<.98);
}
float occ(vec3 a){
	vec3 uv=residence?(a+vec3(12.,1.,12.))/vec3(24.,12.,24.):(a+vec3(24.,1.,20.))/vec3(48.,12.,48.);
	return texture(joints,uv).r;
}
void fragment(){
	if(!IN_SHADOW_PASS){
		if(loft && upper_fade>0. && (upper_fade>=1. || length(VERTEX.xy)<mix(-.5,27.,upper_fade)+.28*threshold(FRAGCOORD.xy)))discard;
		if(spec.w>=6. && threshold(FRAGCOORD.xy)<canopy_reveal)discard;
		if(spec.w>=4. && spec.w<6. && threshold(FRAGCOORD.xy)<smoothstep(.02,.69,reveal))discard;
		if(spec.w>=2. && spec.w<4. && uncover(VERTEX,FRAGCOORD.xy))discard;
		if(cutaway && p.y>.14 && obstructs(VERTEX,FRAGCOORD.xy))discard;
	}
	float id=spec.y;
	vec2 cell=plane*.25;
	if(id==3.)cell/=1.22;
	vec2 grid=id==16.?vec2(0.):vec2(mod(id,4.),floor(id/4.));
	vec2 dx=dFdx(cell)*64.,dy=dFdy(cell)*64.;
	float lod=clamp(.5*log2(max(1.,max(dot(dx,dx),dot(dy,dy)))),0.,5.);
	float inset=.501*exp2(ceil(lod))/64.;
	vec2 uv=(grid+clamp(fract(cell),vec2(inset),vec2(1.-inset)))*.25;
	float pat=mix(textureLod(patterns,uv,floor(lod)).r,textureLod(patterns,uv,ceil(lod)).r,fract(lod));
	vec3 col=COLOR.rgb*mix(.5,1.5,pat);
	vec3 normal=n,u=tangent_u,v=tangent_v;
	if(residence && abs(normal.y)<.6 && id==11. && abs(normal.z)+abs(normal.x)>.999){
		// Woven wallpaper, viewed at room distance. Ease out before aliasing.
		vec2 pattern=mod(floor(plane*16.),vec2(8.,12.));
		float flower=step(abs(pattern.x-4.)+abs(pattern.y-6.),1.1);
		col*=1.+(.036*step(pattern.x,1.)-.09*flower)*(1.-smoothstep(.22,1.54,lod));
	}
	vec3 q=p+normal*.158;
	float ao=1.-clamp(.246*(occ(q+u*.19)+occ(q-u*.19)+occ(q+v*.19)+occ(q-v*.19)),0.,.58);
	// Extra contact spread only at the foot of a fixture.
	if(id==6. && ao<.999)ao*=1.-.113*(occ(q+u*.315)+occ(q-u*.315)+occ(q+v*.315)+occ(q-v*.315));
	float grain=fract(dot(floor(p*16.),vec3(.319,.713,.434)));
	float rim=mix(.038,.24,step(.74,grain))*(id==4.?1.3:id==3.?.8:.53);
	if(bevel>.5 && finish_mode!=3){
		int family=id==3.||id==12.?0:id==4.||id==9.?1:id==2.||id==6.||id==8.||id==7.?2:id==1.?3:id==13.?4:id==15.?6:id==11.?7:id==16.?8:5;
		float gain=edge_gain[family];
		if(finish_mode<2)col+=(sqrt(col)+.095)*vec3(1.,.95,.85)*rim*(finish_mode==0?1.:.5);
		else {
			// Continuous sunward edge, attenuated on undersides and in joints.
			float facing=smoothstep(-.55,.8,dot(normal,vec3(-.36,.84,.39)));
			vec3 glint=family==1?vec3(.045,.052,.054):vec3(.004);
			// Small paired chips on exposed end grain, longer reflections on metal.
			vec3 grid3=floor(p*vec3(8.,9.,8.));
			float accent=step(.73,fract(dot(grid3,vec3(.219,.685,.348))));
			float exposed=smoothstep(.66,.98,ao)*(1.-smoothstep(.2,1.6,lod));
			float strength=family==1?.39:family==0?.29:family==5?.105:.045;
			vec3 tint=family==1?vec3(.92,.976,1.):family==0?vec3(1.,.89,.73):vec3(1.,.965,.91);
			col+=(col*tint+glint)*gain*(.17+.83*facing)*ao*(1.+strength*exposed*(accent-.23));
		}
	}
	if(id==7.){
		vec2 t=abs(fract((p.xz+vec2(.46,.17))/vec2(2.86,8.))-.5);
		col*=.89+.13*pat+.10*mix(grain,.5,smoothstep(.1,1.5,lod))-.13*(1.-smoothstep(.04,.16,abs(t.x-.31)))*smoothstep(17.,21.,p.z);
	}
	if(fuel_apron && id==8. && p.y<.08 && p.z>11.7 && p.z<22.3){
		float lane=abs(mod(p.x,6.6)-3.3);
		float tire=abs(lane-.88+.06*sin(p.z*1.43));
		col*=1.-.14*(1.-smoothstep(.04,.253,tire))*smoothstep(11.8,14.,p.z)*(1.-smoothstep(19.8,22.23,p.z))*(.5+pat);
	}
	ALBEDO=col*ao;
	ROUGHNESS=id==4.?.46:.91;
	SPECULAR=id==4.?.34:.11;
	// Local irradiance on the building only. Exterior sky and exposure stay untouched.
	vec4 field=vec4(0.);
	if(use_zones || (use_spill && night>.0))field=texture(irradiance,(p.xz+vec2(24.,20.))/vec2(48.,46.));
	float inside=use_zones?field.a*(1.-smoothstep(4.6,5.,p.y-(loft?3.2:0.))):0.;
	AO=mix(1.,.13+.69*field.r,inside);
	AO_LIGHT_AFFECT=0.;
	float upward=clamp(normal.y*.45+.85,.45,1.27);
	vec3 lamp=mix(vec3(1.,.947,.82),vec3(1.,.71,.41),night);
	vec3 bounce=inside*field.r*(1.-night)*vec3(.21,.226,.245);
	if(power){
		bounce+=lamp*(spec.z*(.53+night*1.82)+inside*field.g*upward*(.208+night*.177));
		if(use_spill && night>.0 && p.z>spill_start){
			float projection=field.b*night*(1.-smoothstep(1.1,3.8,p.y));
			bounce+=vec3(1.,.58,.24)*projection*(1.24+.65*max(0.,-normal.z));
		}
	}
	EMISSION=col*ao*bounce;
}
