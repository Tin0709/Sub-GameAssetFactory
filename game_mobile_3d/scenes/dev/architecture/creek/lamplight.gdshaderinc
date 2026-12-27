// Vacancy = black, otherwise RG locates the fixture within its 4 m grid cell.
// The distance term tracks its downward spot so the two never stack.
uniform sampler2D fixture_grid : filter_nearest, repeat_disable;
uniform float grid_energy=0.;
uniform vec3 street_spectrum=vec3(.485,.246,.058);
uniform float path_energy=0.;
vec3 road_spill(vec3 at,vec3 eye,vec3 surface){
    vec2 q=(at.xz+vec2(352.,64.))*.25;
    vec3 record=texture(fixture_grid,q/vec2(128.,64.)).rgb;
    vec2 rel=record.rg;
    if(rel.r<.001) return vec3(0.);
    vec2 offset=(fract(q)-.5)*4.+(rel*255.-128.)*.125;
    if(record.b>.5){
        float d=distance(vec3(at.x-offset.x,2.553,at.z-offset.y),eye);
        float proxy=clamp((d-34.)/14.,0.,1.)*(1.-smoothstep(108.,174.,d));
        float r=dot(offset,offset);
        float width=1.-smoothstep(.4,46.,r);
        return surface*vec3(.656,.368,.139)*path_energy*proxy*width*width/(1.+.183*r);
    }
    vec3 lamp=vec3(at.x-offset.x,6.5,at.z-offset.y);
    float range=distance(lamp,eye);
    float distant=clamp((range-52.)/15.,0.,1.)*(1.-smoothstep(158.,315.,range));
    float r2=dot(offset,offset);
    float pool=1.-smoothstep(7.,185.,r2);
    return surface*street_spectrum*grid_energy*distant*pool*pool/(1.+.021*r2);
}
