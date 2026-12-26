// Vacancy = black, otherwise RG locates the fixture within its 4 m grid cell.
// The distance term tracks its physical OmniLight so the two never stack.
uniform sampler2D fixture_grid : filter_nearest, repeat_disable;
uniform float grid_energy=0.;
vec3 road_spill(vec3 at,vec3 eye,vec3 surface){
    vec2 q=(at.xz+vec2(352.,64.))*.25;
    vec2 rel=texture(fixture_grid,q/vec2(128.,64.)).rg;
    if(rel.r<.001) return vec3(0.);
    vec2 offset=(fract(q)-.5)*4.+(rel*255.-128.)*.125;
    vec3 lamp=vec3(at.x-offset.x,6.5,at.z-offset.y);
    float range=distance(lamp,eye);
    float distant=clamp((range-52.)/15.,0.,1.)*(1.-smoothstep(158.,315.,range));
    float r2=dot(offset,offset);
    float pool=1.-smoothstep(7.,185.,r2);
    return surface*vec3(.97,.56,.204)*grid_energy*distant*pool*pool/(1.+.021*r2);
}
