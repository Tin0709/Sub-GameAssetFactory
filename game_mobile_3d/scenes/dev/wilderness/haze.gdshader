shader_type spatial;
render_mode unshaded,cull_front,depth_draw_never,fog_disabled;
varying vec3 dir;
uniform vec3 sun_ray;
void vertex(){dir=VERTEX;}
void fragment(){
	vec3 ray=normalize(dir);
	float h=clamp(ray.y,0.,1.);
	float s=max(0.,dot(ray,sun_ray));
	vec3 sky=mix(vec3(.86,.858,.793),vec3(.205,.432,.799),smoothstep(-.12,.76,h));
	ALBEDO=sky+vec3(1.,.79,.52)*(.56*pow(s,9.)+.88*pow(s,48.)+4.*smoothstep(.9996,.99992,s));
}
