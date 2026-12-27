// Shared between street slabs and authored shop forecourts. This
// optional blue-hour response affects neutral paving, never lawn colour.
uniform float stone_sky=0.;
vec3 reflected_paving(inout vec3 surface){
	float low=min(surface.r,min(surface.g,surface.b));
	float peak=max(surface.r,max(surface.g,surface.b));
	float weight=stone_sky*(1.-smoothstep(.27,.59,(peak-low)/max(peak,.001)));
	surface*=mix(vec3(1.),vec3(1.,.97,.64),weight);
	return vec3(.068,.048,.034)*surface*weight;
}
