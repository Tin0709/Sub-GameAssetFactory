// The same lateral scale controls a fan and the shadow at its foot.
// A zero uniform keeps the source geometry and contact radius intact.
uniform float meadow_opening : hint_range(0.,1.) = 0.;
uniform float meadow_contrast : hint_range(0.,1.) = 0.;
float meadow_press(float gap){
	return meadow_contrast*smoothstep(.54,.87,gap);
}
float meadow_radius(float gap){
	// Ground contact divides by this value even at maximum opening.
	return max(.06,1.-.70*gap-.29*meadow_press(gap));
}
vec3 meadow_fan_scale(float cover){
	float gap=meadow_opening*(1.-cover);
	float radius=meadow_radius(gap);
	return vec3(radius,max(.07,1.-.78*gap-.215*meadow_press(gap)),radius);
}
