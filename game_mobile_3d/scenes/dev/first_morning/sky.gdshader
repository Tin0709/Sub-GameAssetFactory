shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled;
uniform vec3 sun_ray;
uniform vec3 haze : source_color;
uniform vec3 horizon : source_color;
uniform vec3 zenith : source_color;
uniform vec3 solar : source_color;
uniform float night;
uniform float disc;
varying vec3 dir;
void vertex(){dir=VERTEX;}
void fragment(){
	vec3 ray=normalize(dir);
	float h=clamp(ray.y,0.,1.);
	float s=max(0.,dot(ray,sun_ray));
	vec3 sky=mix(horizon,zenith,smoothstep(-.04,.64,h));
	// Two distant ridges. Integer harmonics wrap continuously at the seam.
	float a=atan(ray.x,ray.z+.00001);
	float rock=.009*sin(73.*a)+.005*cos(162.*a)+.002*cos(311.*a);
	float range=.149+.051*sin(a*6.)+.042*cos(a*11.)+.026*sin(29.*a)+rock;
	float foothill=.104+.037*cos(9.*a)+.021*sin(21.*a)+rock*.55;
	float layers=smoothstep(-.085,.23,h);
	vec3 rear=mix(haze,horizon,.42+.39*layers+.10*s);
	vec3 near_ridge=mix(haze,horizon,.14+.34*layers+.16*s);
	sky=mix(sky,rear,1.-smoothstep(range,range+.006,h));
	sky=mix(sky,near_ridge,1.-smoothstep(foothill,foothill+.005,h));
	float corona=pow(s,11.)*.39+pow(s,120.)*.66+pow(s,720.)*1.16;
	float disk=smoothstep(.99953,.99969,s);
	sky+=solar*disc*((1.-night*.92)*corona+disk*3.8);
	if(night>.0 && h>.04){
		vec2 uv=ray.xz/(1.+h)*295.;
		float id=fract(sin(dot(floor(uv),vec2(13.21,32.73)))*3619.);
		float spark=(1.-smoothstep(.0,.225,length(fract(uv)-.5)))*step(.994,id);
		sky+=spark*night*smoothstep(.04,.4,h)*vec3(.52,.65,.86);
	}
	ALBEDO=sky;
}
