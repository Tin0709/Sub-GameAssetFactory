// Both cottages use the same wrap and dye calculation for the joinery atlas.
vec3 joinery_tile(vec3 c, vec2 uv, vec2 origin, int mode){
	if(origin.x>=0.){
		// Repeat inside the chosen tile only. No filtering into the next island.
		vec2 texel=floor(fract(uv)*16.);
		vec3 ink=texture(atlas,(origin+texel+.5)/128.).rgb;
		vec3 mean=vec3(.295,.168,.067);
		if(origin.x==0.) mean=vec3(.275,.315,.371);
		if(origin.x==16.) mean=origin.y==0.?vec3(.682,.497,.31):vec3(.395,.094,.083);
		if(origin.x==80.) mean=vec3(.544,.352,.123);
		if(origin.x==32. && origin.y==0.) mean=vec3(.47,.296,.116);
		// The cabin retains its existing walnut, limewash and dark slate palette.
		vec3 dye=mix(c,mean,origin.x==32.?.16:.035);
		if(origin.x==80.)dye=mix(c,mean,.38);
		vec3 detail=ink/mean;
		if(origin.x==0.)detail=mix(detail,vec3(dot(detail,vec3(.24,.65,.11))),.86);
		c=dye*detail;
		if(mode==1)c=ink;
		if(mode==2){
			c=mix(vec3(.055,.135,.17),vec3(.143,.46,.39),mod(floor(uv.x*4.)+floor(uv.y*4.),2.));
			if(texel.x==0.)c=vec3(.98,.46,.09);
			if(texel.y==0.)c=vec3(.1,.74,.94);
			if(origin==vec2(32.,0.))c=mix(c,vec3(1.,.33,.06),.48);
		}
	}
	return c;
}
