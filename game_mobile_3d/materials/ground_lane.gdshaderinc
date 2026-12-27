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
        float cover=mix(smoothstep(.47,.54,dist.r),smoothstep(.35,.56,edge),strength);
        cover*=smoothstep(.0,.18,dist.r);
        float trail=smoothstep(.31,.7,dist.g+strength*(.26*patch_ink+.08*grain-.13*chip));
        vec3 sand=mix(vec3(.665,.563,.401),vec3(.611,.507,.419),strength);
        sand*=1.-trail*mix(.15,.14,strength);
        sand+=strength*(vec3(.211,.196,.158)*patch_ink+vec3(.26,.248,.219)*gravel+
            vec3(.037,.028,.018)*chip+vec3(.076,.068,.047)*patch);
        float grass=(1.-smoothstep(.52,.92,edge))*strength;
        sand=mix(sand,ground,grass*.26);
        ground=mix(ground,sand,cover);
        variation*=1.-cover*.78;
    }
}
