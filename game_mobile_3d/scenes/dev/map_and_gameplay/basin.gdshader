shader_type spatial;
render_mode specular_disabled;
uniform sampler2D data_map : filter_linear, repeat_disable;
uniform sampler2D tree_cover : filter_linear, repeat_disable;
uniform sampler2D turf : source_color, filter_nearest_mipmap, repeat_enable;
uniform vec4 grid;
uniform vec3 walker;
uniform vec3 view_ray;
varying vec3 p;
varying vec3 face;

float grain(vec2 q) {
	vec3 r=fract(q.xyx*vec3(.1031,.103,.0973));
	r+=dot(r,r.yzx+33.33);
	return fract((r.x+r.y)*r.z);
}

void vertex(){
	p=VERTEX/grid.w;
	face=NORMAL;
}

void fragment(){
	if (p.y < -4.) discard;
	vec2 uv=(p.xz-grid.xy)/grid.z;
	vec4 cell=texture(data_map,uv);
	float cover=texture(tree_cover,uv).r;
	vec2 tex=face.y>.5?p.xz:vec2(p.x+p.z,p.y);
	float px=grain(floor(tex*14.));
	float group=grain(floor(tex*4.));
	float fine=.80+.19*group+.16*px;
	float scatter=grain(floor(tex*2.))-.5;
	float path=smoothstep(.14,.85,cell.g+.37*group+.23*px-.33+.23*scatter);
	path*=.85+.14*group;
	vec3 earth=mix(vec3(.22,.112,.04),vec3(.35,.184,.07),cell.g)*fine;
	vec3 grass=texture(turf,p.xz).rgb*mix(vec3(.57,.86,.83),vec3(1.20,1.04,.87),cell.b)*(.72+.55*cell.a);
	float height=p.y*grid.w;
	float fold=(cell.r*255.-80.)*.25-p.y;
	float contact=1.-.37*smoothstep(.0,.18,fold);
	float rim=smoothstep(.04,.18,-fold)*(.06+.14*step(.67,px));
	float highland=smoothstep(3.2,12.,height+6.*(cell.a-.6));
	vec3 stone=mix(vec3(.119,.153,.167),vec3(.33,.36,.351),.53*cell.a+.27*grain(floor(tex))+.2*group)*fine;
	vec3 surface=mix(grass,stone,highland);
	if(face.y<.5){
		float top=(texelFetch(data_map,ivec2(floor(p.xz-grid.xy-face.xz*.48)),0).r*255.-80.)*.25;
		float lip=1.-smoothstep(.09,.18,top-p.y-.1*group);
		vec3 bank=mix(vec3(.22,.113,.044)*fine,stone,smoothstep(.8,3.7,top));
		surface=mix(bank,surface*.84,lip);
	}
	surface=mix(surface,vec3(.78,.84,.88)*fine,smoothstep(17.,19.,height+cell.a*2.7+px*.5));
	vec3 delta=p*grid.w-walker;
	// Remove a foreground ridge when the camera looks through it at the foothills.
	float front=dot(delta,view_ray);
	if(height>2. && front>0. && length(delta-view_ray*front)<3.2) discard;
	float foot=1.-smoothstep(.04,.52,length(delta*vec3(1.,.84,1.15)));
	ALBEDO=mix(surface,earth,path)*(contact+rim)*(1.-.68*cover)*(1.-.48*foot);
	ROUGHNESS=1.;
}
