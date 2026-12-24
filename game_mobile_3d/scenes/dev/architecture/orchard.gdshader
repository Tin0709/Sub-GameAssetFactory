shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
#include "../wilderness/joinery_tiles.gdshaderinc"
uniform sampler3D field : filter_linear, repeat_disable;
uniform vec3 low;
uniform vec3 inv_span;
uniform bool occlude=false;
uniform bool lamps_on=true;
uniform bool finish_on=true;
uniform float grain_size=1.;
varying flat vec2 tile;
varying vec3 pos;
varying vec3 normal_ws;

void vertex(){
	tile=UV2;
	pos=VERTEX;
	normal_ws=NORMAL;
}

// Average blockers along both tangents. Offset off the face to avoid
// self-occlusion and interpolate the field rather than the pixel atlas.
float ring(vec3 p,vec3 a,vec3 b,float r){
	return (texture(field,p+a*r).r + texture(field,p-a*r).r
		+ texture(field,p+b*r).r + texture(field,p-b*r).r)*.25;
}

void fragment(){
	// Leave the heart of the end grain centred on each sawn end.
	vec2 pivot=tile==vec2(32.,0.)?vec2(.5):vec2(0.);
	vec2 uv=grain_size==1.?UV:pivot+(UV-pivot)/grain_size;
	vec3 ink=joinery_tile(pow(COLOR.rgb,vec3(2.18)),uv,tile,0);
	vec3 n=normalize(normal_ws);
	float cavity=1.;
	if(finish_on && occlude){
		vec3 u=normalize(cross(n, abs(n.y)>.92?vec3(1.,0.,0.):vec3(0.,1.,0.)));
		vec3 v=cross(n,u);
		vec3 p=(pos-low+n*.074)*inv_span;
		float near_joint=ring(p,u*inv_span,v*inv_span,.071);
		float broad=ring(p+n*.049*inv_span,u*inv_span,v*inv_span,.188);
		float cover=texture(field,p).r;
		cavity=clamp(1.-.80*near_joint-.45*broad-.24*cover,.38,1.);
	}
	if(finish_on && COLOR.a>.001){
		vec3 cell=floor(pos*16.+.001);
		float grain=fract(dot(cell,vec3(.319,.713,.434)));
		float fleck=mix(.066,.36,step(.72,grain));
		float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
		ink+=(sqrt(ink)+.13)*vec3(1.,.91,.76)*fleck*COLOR.a*(.74+.40*rim+.4*max(0.,n.y));
	}
	ink*=mix(.60,1.,smoothstep(-.12,.88,pos.y));
	ALBEDO=ink*cavity;
	AO=mix(.71,1.,smoothstep(5.1,5.65,max(abs(pos.z),abs(pos.x)-1.4)));
	EMISSION=ALBEDO*vec3(.052,.027,.012)*(1.-abs(n.y));
	if(COLOR.r>.98 && COLOR.g>.7 && COLOR.b<.49){
		if(lamps_on)EMISSION+=vec3(3.5,1.6,.38);
		else ALBEDO=vec3(.64,.52,.31);
	}
	ROUGHNESS=.94;
}
