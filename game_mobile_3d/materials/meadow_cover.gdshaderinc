// The same lateral scale controls a fan and the shadow at its foot.
// A zero uniform keeps the source geometry and contact radius intact.
uniform float meadow_opening : hint_range(0.,1.) = 0.;
uniform float meadow_contrast : hint_range(0.,1.) = 0.;
uniform bool block_planting = false;
// The two-bit contact atlas and the moving fan must make the same decision.
// Integer cell coordinates keep the threshold stable as the camera moves.
float meadow_keep(float gap,vec2 cell){
	vec2 q=mod(cell,127.);
	float seed=mod(q.x*73.+q.y*151.+q.x*q.y*19.,251.);
	return step(gap*(.91+.09*meadow_contrast),(seed+.5)/251.);
}
float meadow_press(float gap){
	return meadow_contrast*smoothstep(.54,.87,gap);
}
float meadow_radius(float gap){
	// Ground contact divides by this value even at maximum opening.
	return max(.06,1.-.70*gap-.29*meadow_press(gap));
}
vec3 meadow_fan_scale(float cover,vec2 cell){
	if(block_planting){
		float level=floor(3.*(1.-cover)+.5);
		return vec3(meadow_keep(meadow_opening*level/3.,cell));
	}
	float gap=meadow_opening*(1.-cover);
	float radius=meadow_radius(gap);
	return vec3(radius,max(.07,1.-.78*gap-.215*meadow_press(gap)),radius);
}
