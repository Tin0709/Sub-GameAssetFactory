extends RefCounted

## A shared limit for scene exposure and the optional raw bloom source.
const SHADER := """
float gaf_limit_neighborhood_gain(float gain_ev, float luminance, float broad_minus_local,
		vec2 uv, vec2 extent, vec4 protection, float broad_log, float sun_shadow_retention) {
 float minimum_gap = sun_shadow_retention > 0.0 ? .25 : .45;
 if (gain_ev <= 0.0 || broad_minus_local <= minimum_gap ||
     max(protection.z,sun_shadow_retention) <= 0.0) return gain_ev;
 vec2 from_actor=(uv-protection.xy)*vec2(extent.x/extent.y,1.0)*protection.w;
 float outside=smoothstep(1.35,3.0,length(from_actor));
 float disagreement=smoothstep(.45,1.65,broad_minus_local);
 float dim=smoothstep(.003,.012,luminance)*(1.0-smoothstep(.050,.140,luminance));
 float limited=max(0.0,gain_ev-protection.z*outside*disagreement*dim);
 // Both meters are already available. Keep depth in shade surrounded by sun.
 if (sun_shadow_retention <= 0.0 || limited <= 0.0) return limited;
 float bright=smoothstep(-2.8,-1.6,broad_log);
 float mixed=smoothstep(.25,1.0,broad_minus_local);
 return limited*(1.0-sun_shadow_retention*outside*bright*mixed);
}
"""
