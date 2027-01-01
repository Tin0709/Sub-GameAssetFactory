// A patch of short forage has the same radius in the ground contact
// pass and in the meadow vertex pass. The same integer root drives both.
uniform vec2 cp16_bough_dir=vec2(0.);
uniform sampler2D cp16_shelter_map : filter_linear_mipmap,repeat_disable;
uniform vec4 cp16_shelter_bounds;
uniform vec2 cp16_shelter_gain = vec2(0.);
vec3 cp16_woodlight(vec2 point) {
    vec2 uv=(point-cp16_shelter_bounds.xy)*cp16_shelter_bounds.zw;
    float closure=textureLod(cp16_shelter_map,uv,0.).r;
    float mass=smoothstep(.03,.88,closure);
    vec3 floor_light=vec3(.58,.73,1.01);
    if(cp16_shelter_gain.y>1.5)floor_light=vec3(.39,.54,.81);
    if(cp16_shelter_gain.y>2.5){
        floor_light=vec3(.49,.64,.94);
        mass=.74*mass+.26*closure;
    }
    if(cp16_shelter_gain.y>=3.5){
        // LOD 2 covers an eight-metre patch of actual crowns. The
        // adjacent stand occupies part of the sky even outside its
        // projected shadow, with more influence on the shady flank.
        vec2 drift=cp16_bough_dir*cp16_shelter_bounds.zw;
        float region=textureLod(cp16_shelter_map,uv+drift,2.).r;
        float side=textureLod(cp16_shelter_map,uv+.38*drift,1.).r;
        float veil=smoothstep(.017,.385,.36*closure+.31*side+.33*region);
        float dapple=clamp(1.8*closure-.73*side,.0,1.);
        float outer=1.-smoothstep(.17,.68,region);
        float grove_wrap=veil*(1.-.53*mass);
        vec3 sky=vec3(.91,.975,1.018);
        vec3 moss=vec3(.47,.67,.927);
        float step_in=.40*mass+.49*grove_wrap+.18*dapple;
        if(cp16_shelter_gain.y>4.5){
            // Try a more pronounced seam between a cool forest margin
            // and grass in the open. Preserve sun flecks in deep stands.
            sky=vec3(1.035,1.024,.98);
            moss=vec3(.31,.47,.77);
            step_in=.72*grove_wrap+.37*mass+.10*dapple*outer;
        }
        vec3 radiance=mix(sky,moss,clamp(step_in,0.,1.));
        return mix(vec3(1.),radiance,cp16_shelter_gain.x);
    }
    return mix(vec3(1.),floor_light,mass*cp16_shelter_gain.x);
}
uniform int cp16_sward=0;
uniform int cp16_turf_ink=0;
// Linear RGB. Keep value, seams and dry leaves. In open turf reduce
// the cobalt cast in blades separately from chartreuse in the grass top.
vec3 cp16_leaf_stock(vec3 dye, vec2 ratios, float amount) {
    const vec3 lum=vec3(.2126,.7152,.0722);
    float fresh=smoothstep(.06,.48,1.-dye.r/max(dye.g,.006));
    vec3 stock=vec3(ratios.x,1.,ratios.y);
    stock*=dot(dye,lum)/dot(stock,lum);
    return mix(dye,stock,fresh*amount);
}
vec2 cp16_grass_shape(sampler2D field,vec2 cell) {
    vec2 c=cell+vec2(.5);
    float drift=textureLod(field,(c+vec2(-27.,13.))*.136/128.,0.).r;
    float tussock=textureLod(field,(c+vec2(12.,51.))*.347/128.,0.).r;
    float variation=fract(dot(mod(c,61.),vec2(.731,.31)));
    float stand=.63*drift+.37*tussock+.083*(variation-.5);
    float tall=smoothstep(.31,.72,stand);
    float opening=1.-smoothstep(.264,.48,stand+.16*(variation-.5));
    if(cp16_sward>=13){
        float tuft=.79+.21*tall-.09*opening;
        return vec2(tuft,tuft+.13-.03*opening);
    }
    if(cp16_sward>=5){
        float tuft=.67+.27*tall-.10*opening;
        float shelter=1.-smoothstep(.52,.89,tuft);
        return vec2(tuft*(1.-.115*shelter),tuft+.125-.03*opening);
    }
    if(cp16_sward==3){
        float thick=.67+.27*tall-.10*opening;
        return vec2(thick,thick+.12-.056*opening);
    }
    if(cp16_sward==4){
        float lane=1.-smoothstep(.325,.58,stand);
        float graze=smoothstep(.08,.36,variation-.48*lane);
        float bush=.83+.17*tall;
        return vec2(bush,bush+.095)*(.14+.86*graze);
    }
    if(cp16_sward==1)return vec2(.89+.116*tall-.32*opening,.58+.49*tall-.27*opening);
    // Paths made by grazing animals leave a finer underlayer under
    // intact seed heads. Only shorten low tufts; leave flowers alone.
    float gap=smoothstep(.30,.51,stand+.064*(variation-.5));
    return vec2(.42+.58*gap,.19+.63*gap+.24*tall);
}

// A bounded pigment approximation for green turf under the carry light.
// Distance is measured from the same source for blade and ground receivers.
uniform vec4 cp16_moss_lamp=vec4(0.);
vec3 cp16_lit_grass(vec3 paint, vec3 point){
    vec3 d=point-cp16_moss_lamp.xyz;
    float r2=dot(d,d);
    if(r2>=24.)return paint;
    float leaf=smoothstep(.025,.23,(paint.g-max(paint.r,paint.b))/max(.04,paint.g));
    float edge=(1.-smoothstep(1.,24.,r2))*leaf*cp16_moss_lamp.w;
    return paint*mix(vec3(1.),vec3(1.04,.62,1.),edge);
}
