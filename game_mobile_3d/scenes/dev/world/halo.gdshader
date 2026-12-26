shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, cull_disabled;
uniform float energy=0.;
varying float gain;
void vertex(){
    vec3 bulb=MODEL_MATRIX[3].xyz;
    vec3 eye=CAMERA_POSITION_WORLD-bulb;
    float d=length(eye);
    float below=1.-smoothstep(-.08,.25,eye.y/max(d,.01));
    gain=energy*below*smoothstep(1.,4.,d)*(1.-smoothstep(54.,202.,d));
    vec3 center=(VIEW_MATRIX*vec4(bulb,1.)).xyz;
    center.z+=.22;
    POSITION=PROJECTION_MATRIX*vec4(center+VERTEX,1.);
}
void fragment(){
    vec2 v=(UV-.5)*2.;
    float r=dot(v,v);
    float fog=max(0.,1.-r);
    float glow=.079*fog*fog/(1.+r*12.)+.222*exp(-62.*r);
    ALBEDO=vec3(1.,.625,.236);
    ALPHA=glow*gain;
}
