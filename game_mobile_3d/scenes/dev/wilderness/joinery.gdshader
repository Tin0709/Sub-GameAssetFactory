shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform int inspect = 0;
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
	if(tile.x>=0.){
		// Repeat inside the chosen tile only. No filtering into the next island.
		vec2 texel=floor(fract(UV)*16.);
		vec3 ink=texture(atlas,(tile+texel+.5)/128.).rgb;
		vec3 mean=vec3(.295,.168,.067);
		if(tile.x==0.) mean=vec3(.275,.315,.371);
		if(tile.x==16.) mean=tile.y==0.?vec3(.682,.497,.31):vec3(.395,.094,.083);
		if(tile.x==80.) mean=vec3(.544,.352,.123);
		if(tile.x==32. && tile.y==0.) mean=vec3(.47,.296,.116);
		// The cabin retains its existing walnut, limewash and dark slate palette.
		vec3 dye=mix(c,mean,tile.x==32.?.16:.035);
		if(tile.x==80.)dye=mix(c,mean,.38);
		vec3 detail=ink/mean;
		if(tile.x==0.)detail=mix(detail,vec3(dot(detail,vec3(.24,.65,.11))),.86);
		c=dye*detail;
		if(inspect==1)c=ink;
		if(inspect==2){
			c=mix(vec3(.055,.135,.17),vec3(.143,.46,.39),mod(floor(UV.x*4.)+floor(UV.y*4.),2.));
			if(texel.x==0.)c=vec3(.98,.46,.09);
			if(texel.y==0.)c=vec3(.1,.74,.94);
			if(tile==vec2(32.,0.))c=mix(c,vec3(1.,.33,.06),.48);
		}
	}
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
