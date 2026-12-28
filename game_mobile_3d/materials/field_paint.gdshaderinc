// Display-space paint for fields. Keep large land colour and authored
// tracks. Only vary the little cuts and scuffs with the shared 16 px/m ink.
uniform float field_print : hint_range(0.,1.) = 0.;

vec3 harvest_paint(vec3 base,vec4 page,float warmth,float growth,float furrows,float scuff){
    vec3 chip=page.rba-vec3(.502);
    float open_soil=page.g*scuff*smoothstep(-.42,.43,.05-growth);
    vec3 earth=mix(vec3(.54,.427,.284),vec3(.597,.438,.232),warmth);
    vec3 plant=mix(vec3(.345,.518,.214),vec3(.842,.639,.278),warmth);
    // Pair dark and bright edges into short shoots or broken straw.
    vec3 color=mix(base,plant,.19+.12*growth);
    color=mix(color,earth,open_soil);
    color+=chip.r*mix(vec3(.16,.125,.059),vec3(.177,.149,.077),warmth);
    color+=chip.g*vec3(.27,.253,.08)*(.68+.45*growth)*(1.-open_soil);
    color+=chip.b*vec3(.143,.102,.075)*(.34+.66*furrows);
    return color;
}
