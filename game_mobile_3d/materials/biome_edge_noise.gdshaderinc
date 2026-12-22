float edge_hash(vec2 p) { return fract(sin(dot(p,vec2(43.71,117.19)))*17341.131); }
float edge_noise(vec2 p) {
	vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
	return mix(mix(edge_hash(i),edge_hash(i+vec2(1,0)),f.x),mix(edge_hash(i+vec2(0,1)),edge_hash(i+vec2(1,1)),f.x),f.y);
}
