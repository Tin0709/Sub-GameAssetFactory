shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform int inspect = 0;
#include "joinery_tiles.gdshaderinc"
varying flat vec2 tile;
varying vec3 world;
varying float vertical;

void vertex(){
	tile=UV2;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	vertical=abs((MODEL_NORMAL_MATRIX*NORMAL).y);
}

void fragment(){
	vec3 paint=COLOR.rgb;
	vec3 c=pow(paint,vec3(2.18));
	vec3 light=vec3(0.);
	c=joinery_tile(c,UV,tile,inspect);
	if(inspect==0){
		c*=mix(.56,1.,smoothstep(-.1,.82,world.y));
		if(world.y<4.34 && abs(world.z)<4.23 && abs(world.x)<5.91)c*=1.-.46*smoothstep(3.32,4.39,world.y);
		light=c*vec3(.07,.045,.026)*(1.-vertical);
		if(paint.r>.98 && paint.g>.7 && paint.b<.49)light+=vec3(3.5,1.6,.38);
	}
	ALBEDO=inspect==1?vec3(0.):c;
	EMISSION=inspect==1?c:light;
	ROUGHNESS=.94;
}
