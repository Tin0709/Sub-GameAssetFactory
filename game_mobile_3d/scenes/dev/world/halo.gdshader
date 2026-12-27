shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, cull_disabled;
uniform float energy=0.;
uniform float evening=0.;
uniform float vapor=0.;
varying float gain;
varying float scatter;
varying float side;
void vertex(){
    vec3 bulb=MODEL_MATRIX[3].xyz;
    vec3 eye=CAMERA_POSITION_WORLD-bulb;
    float d=length(eye);
    float below=1.-smoothstep(-.08,.25,eye.y/max(d,.01));
    gain=energy*below*smoothstep(1.,4.,d)*(1.-smoothstep(54.,202.,d));
    // Only the scatter in the air is seen above the opaque fixture.
    gain+=energy*evening*(.44+.56*below)*smoothstep(8.,36.,d)*(1.-smoothstep(94.,227.,d));
    // A little light in the damp air below the housing is visible
    // from above, while the opaque cap still hides the bulb itself.
    side=length(VIEW_MATRIX[1].xy);
    scatter=energy*vapor*(1.-below)*smoothstep(2.,10.,d)*(1.-smoothstep(58.,158.,d));
    vec3 center=(VIEW_MATRIX*vec4(bulb,1.)).xyz;
    center.z+=.22;
    // The smaller lanterns have frosted side panes and lower wattage.
    float scale=bulb.y<3.?.61:1.;
    gain*=scale<1.?.52:1.;
    scatter*=scale;
    POSITION=PROJECTION_MATRIX*vec4(center+VERTEX*scale,1.);
}
void fragment(){
    vec2 v=(UV-.5)*2.;
    float r=dot(v,v);
    float fog=max(0.,1.-r);
    float glow=(.079+.07*evening)*fog*fog/(1.+r*12.)+(.222+.84*evening)*exp(-62.*r);
    ALBEDO=vec3(1.,.625,.236);
    ALPHA=glow*gain;
    if(scatter>0.){
        vec2 lower=v*vec2(1.12,1.)-vec2(0.,.15*side);
        float haze=dot(lower,lower);
        float drop=max(0.,1.-haze*1.68);
        vec2 lens=vec2(v.x,v.y-.042*side);
        ALPHA+=scatter*(drop*drop*.073/(1.+haze*10.)+.205*exp(-dot(lens*lens,vec2(31.,89.))));
    }
}
