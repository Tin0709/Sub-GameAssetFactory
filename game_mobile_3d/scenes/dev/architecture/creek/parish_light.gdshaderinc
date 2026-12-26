// Church only. Project the actual leaded design from a side wall into the nave.
bool live=power && (circuit==0 || circuit==1);
if(print_id==336. || print_id==337.){
	EMISSION+=col*glass_gain*(.73*(1.-night)+(live?1.87:.04)*night);
}
if(night<1. && p.y<2.45 && abs(p.x)<5.18 && p.z<5.8 && p.z> -8.22 && glass_gain>0.){
	float sx=abs(parish_sun.x);
	// The fellowship wing occupies the lower west windows.
	float reach=(5.39-sign(parish_sun.x)*p.x)/max(.14,sx);
	vec2 hit=p.zy+parish_sun.zy*reach;
	float bay=clamp(round((hit.x+6.35)/2.5),0.,4.);
	vec2 coord=vec2((hit.x+6.35-bay*2.5)/1.32,(2.68-hit.y)/3.28);
	vec2 fade=1.-smoothstep(vec2(.39),vec2(.58),abs(coord));
	float wing=parish_sun.x<0.?smoothstep(3.4,3.9,hit.y):1.;
	vec2 loc=vec2(4.+40.*mod(bay,2.),932.)+clamp(coord+.5,vec2(.025),vec2(.975))*vec2(32.,24.);
	vec3 stain=textureLod(stitch,loc/vec2(512.,1128.),1.62).rgb;
	if(!power && bay==3.)wing*=smoothstep(1.99,2.26,hit.y);
	float shafts=fade.x*fade.y*wing*smoothstep(.07,.37,sx)*smoothstep(.01,.27,parish_sun.y);
	EMISSION+=glass_gain*(1.-night)*shafts*ao*max(0.,dot(n,parish_sun))*(vec3(.12,.068,.032)+stain*1.46)*(.51+col);
}
if(live && p.y<.25 && p.z>8.9 && p.z<12.){
	EMISSION+=night*col*vec3(1.,.53,.21)*max(0.,1.-length((p.xz-vec2(0.,9.57))*vec2(.43,.48)));
}
if(power && (circuit==0 || circuit==3) && p.z>5.76 && abs(p.x)<2.41){
	// Backscatter at the bell and on the face above the porch.
	float spill=max(0.,1.-abs(p.y-10.5)*.45)*.33+max(0.,1.-abs(p.y-4.4)*.29)*.18;
	EMISSION+=col*vec3(1.,.63,.29)*night*spill;
}
if(!power && id==15. && circuit!=4 && spec.z>.5 && p.x< -5.4 && p.z< -3.){
	EMISSION+=col*.68;
}
