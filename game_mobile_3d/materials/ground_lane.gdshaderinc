// A quarter-metre layout with a pixel-sized edge, shared by the receiving ground.
// UV origin and scale are supplied by the site. No chart means no projection.
uniform sampler2D lane_chart : filter_linear,repeat_disable;
uniform vec4 lane_uv=vec4(0.);

void paint_lane(vec2 pixel,vec4 ink,float grain,float patch,float strength,inout vec3 ground,inout float variation){
    vec2 st=(pixel-lane_uv.xy)*lane_uv.zw;
    if(lane_uv.z>0. && all(greaterThanEqual(st,vec2(0.))) && all(lessThan(st,vec2(1.)))){
        vec2 dist=textureLod(lane_chart,st,0.).rg;
        float patch_ink=ink.r-.502;
        float gravel=ink.a-.502;
        float chip=ink.g;
        float edge=dist.r+strength*(patch_ink*.48+gravel*.23+chip*.19+grain*.14+.18*patch);
        float cover=mix(smoothstep(.47,.54,dist.r),smoothstep(.31,.62,edge),strength);
        float trail=smoothstep(.33,.66,dist.g+strength*(.31*patch_ink+.11*grain-.13*chip));
        vec3 sand=mix(vec3(.665,.563,.401),vec3(.628,.503,.384),strength);
        sand*=1.-trail*mix(.15,.092,strength);
        sand+=strength*(vec3(.17,.151,.105)*patch_ink+vec3(.23,.228,.2)*gravel+
            vec3(.065,.04,.023)*chip+vec3(.126,.095,.055)*patch);
        float grass=(1.-smoothstep(.47,.77,edge))*strength;
        sand=mix(sand,ground,grass*.32);
        ground=mix(ground,sand,cover);
        variation*=1.-cover*.78;
    }
}
