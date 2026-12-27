// Keep the survey's rock, moss and sediment boundaries. Paint larger
// clusters from the shared 16 texel/m print, leaving quiet areas between
// facets. Only exposed survey lips receive short strokes of warm light.
uniform float stone_print : hint_range(0.,1.) = 0.;
vec3 paint_rock_face(vec3 original,vec3 pigment,float worn,float moss,float sand,
        float broad,float rim,float recess){
    vec3 slate=mix(vec3(.381,.441,.491),vec3(.593,.586,.538),.50+broad*.69);
    vec3 strata=mix(slate,vec3(.671,.564,.437),sand);
    vec3 paint=mix(strata,vec3(.417,.531,.238),moss);
    float mark=smoothstep(.15,.65,worn);
    paint+=pigment.x*vec3(.147,.144,.139)+mark*vec3(.036,.031,.018);
    paint+=pigment.z*vec3(.266,.255,.228)*(1.-moss*.58);
    paint+=rim*vec3(.079,.068,.048)*smoothstep(-.21,.16,pigment.x+.33*pigment.z);
    paint-=recess*vec3(.044,.026,.004);
    return mix(original,paint,.72);
}
