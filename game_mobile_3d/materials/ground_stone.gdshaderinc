// Keep the survey's rock, moss and sediment boundaries. Paint larger
// clusters from the shared 16 texel/m print, leaving quiet areas between
// facets. Only exposed survey lips receive short strokes of warm light.
uniform float stone_print : hint_range(0.,1.) = 0.;
vec3 paint_rock_face(vec3 original,vec3 pigment,float worn,float moss,float sand,
        float broad,float rim,float recess){
    vec3 slate=mix(vec3(.392,.449,.502),vec3(.574,.566,.540),.45+broad*.64);
    vec3 strata=mix(slate,vec3(.671,.564,.437),sand);
    vec3 paint=mix(strata,vec3(.386,.483,.279),moss);
    float mark=smoothstep(.1,.39,worn);
    paint+=pigment.x*vec3(.169,.163,.154)+mark*vec3(.042,.035,.021);
    paint+=pigment.z*vec3(.239,.235,.213)*(1.-moss*.58);
    paint+=rim*vec3(.069,.059,.039)*smoothstep(-.15,.18,pigment.x+.33*pigment.z);
    paint-=recess*vec3(.044,.026,.004);
    return mix(original,paint,.77);
}
