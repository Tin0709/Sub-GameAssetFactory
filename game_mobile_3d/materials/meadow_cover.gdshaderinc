// The same lateral scale controls a fan and the shadow at its foot.
// A zero uniform keeps the source geometry and contact radius intact.
uniform float meadow_opening : hint_range(0.,1.) = 0.;
float meadow_radius(float gap){
	return 1.-.70*gap;
}
vec3 meadow_fan_scale(float cover){
	float gap=meadow_opening*(1.-cover);
	return vec3(meadow_radius(gap),1.-.78*gap,meadow_radius(gap));
}
