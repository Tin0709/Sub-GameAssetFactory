shader_type spatial;
render_mode cull_disabled,specular_disabled;
#include "stand_range.gdshaderinc"
uniform bool atlas;
varying vec3 tone;
varying vec3 shape;
void vertex(){
    vec3 root=MODEL_MATRIX[3].xyz;
    float species=round(COLOR.a*10.);
    bool pine=species<1.5;
    bool snag=species==6.;
    bool orchard=species>7.5;
    float h=pine?12.:(snag?8.:(orchard?4.7:(species==3.?10.1:(species==4.?11.9:11.))));
    float w=pine?4.15:(snag?.49:(orchard?4.2:6.45));
    vec3 eye=MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
    float gate=stand_range(root,eye);
    float side=length(MODEL_MATRIX[0].xyz)*w;
    float height=length(MODEL_MATRIX[1].xyz)*h;
    // Blend a vertical tree silhouette into a plan view as the eye climbs.
    vec3 back=MAIN_CAM_INV_VIEW_MATRIX[2].xyz;
    float slope=abs(back.y);
    float top=smoothstep(.33,.95,slope);
    vec3 center=root+vec3(0.,height*(.5+.11*top),0.);
    float projected=height*sqrt(max(0.,1.-slope*slope));
    vec2 span=vec2(side,mix(projected+.33*slope*side,side,top));
    // Maintain the same haze margin while a high flight looks down into the valley.
    float lift=.83*max(0.,eye.y-48.)*smoothstep(.13,.86,back.y);
    if(!atlas && (gate< -3. || gate>395.+.76*lift))span=vec2(0.);
    POSITION=PROJECTION_MATRIX*((VIEW_MATRIX*vec4(center,1.))+vec4(VERTEX.xy*span,0.,0.));
    tone=COLOR.rgb;
    shape=vec3(float(pine),top,.55/side);
}
void fragment(){
    float x=abs(UV.x-.5)*2.;
    float y=floor((1.-UV.y)*13.)/13.;
    float branch=mix(.31,.21,shape.x);
    float tree=mix(1.-1.14*max(0.,y-.59),1.15-y,shape.x);
    float outline=mix(y<branch?shape.z:tree,1.-max(0.,abs(y-.49)-.25)*1.52,shape.y);
    if(x>outline)discard;
    ALBEDO=y<branch && shape.y<.5?vec3(.094,.045,.019):tone*(.4+.84*y+.19*shape.y-.17*x);
    NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(.08,1.,.15));
    ROUGHNESS=1.;
}
