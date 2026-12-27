// World-space turf pigment. Incoming and outgoing colours are in the
// palette's display space. Keep light response outside the paint pass.
vec3 meadow_paint(vec3 base, vec3 stamp, float dry, float woods, float wear, float amount){
    float fresh=smoothstep(-.042,.105,base.g-base.r);
    vec3 green=mix(vec3(.345,.515,.287),vec3(.576,.615,.293),dry);
    green=mix(green,vec3(.297,.445,.264),woods);
    vec3 sod=mix(base,green,(.28+.52*fresh)*amount);
    sod=mix(sod,mix(vec3(.584,.457,.368),vec3(.396,.339,.261),woods),wear);
    sod+=(stamp.r-.502)*vec3(.162,.129,.053);
    sod+=(stamp.b-.502)*vec3(.29,.259,.072)*(1.-wear);
    return sod;
}
