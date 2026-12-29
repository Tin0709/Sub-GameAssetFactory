shader_type spatial;
render_mode cull_disabled,specular_disabled;
#include "stand_range.gdshaderinc"
#include "res://scenes/dev/world/night_return.gdshaderinc"
#include "res://materials/harvest_light.gdshaderinc"
varying vec3 crown_site;
uniform bool atlas;
uniform vec3 leaf_gain=vec3(1.);
uniform bool scenery=false;
uniform sampler2D fleck:filter_nearest_mipmap,repeat_enable;
uniform bool printed=false;
varying vec2 seed;
varying float cut;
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
    // Anchor the field above the trunk, independent of the card's camera-facing tilt.
    crown_site=root+vec3(0.,.72*h*length(MODEL_MATRIX[1].xyz),0.);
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
    // At altitude a shallow pitch still sees an entire foreground of
    // descending slopes. The close-flight lift alone retires their crowns
    // long before the far depth ramp. Keep the orthographic map intact.
    if(printed && PROJECTION_MATRIX[3].w<.5){
        float drop=max(0.,eye.y-48.);
        lift=max(lift,drop*.958*smoothstep(0.,112.,drop)*smoothstep(-.52,.15,back.y)*1.76);
    }
    // Scenery slots 0 and 2 have matching near meshes. Scenery slots
    // 1 and 3 are silhouettes only, including when the viewer is close.
    bool volume=scenery && (species==0. || species==2.);
    if(volume && gate<=0.)span=vec2(0.);
    if(!atlas && ((!scenery && gate< -3.) || gate>395.+.76*lift))span=vec2(0.);
    seed=fract(root.xz*vec2(.713,.427)+root.zx*vec2(.042,.132));
    cut=(!atlas && !snag && printed)?1.:0.;
    if(cut>.5)span.x*=1.+(seed.y-.38)*.22;
    POSITION=PROJECTION_MATRIX*((VIEW_MATRIX*vec4(center,1.))+vec4(VERTEX.xy*span,0.,0.));
    if(cut>.5 && span.x>0. && PROJECTION_MATRIX[3].w<.5){
        // A steep perspective lens fans vertical trees outward near the
        // sides of the frame. Match the projected stem instead of screen Y.
        vec3 ray=normalize(eye-center);
        vec3 right=cross(vec3(0.,1.,0.),ray);
        right=length(right)<.01?MAIN_CAM_INV_VIEW_MATRIX[0].xyz:normalize(right);
        vec3 up=normalize(cross(ray,right));
        float rake=abs(ray.y);
        top=smoothstep(.62,1.,rake);
        span.x*=mix(1.,pine?1.19:1.06,top);
        span.y=max(span.x*.94,height*sqrt(max(0.,1.-rake*rake))+.72*side*rake);
        center.y=root.y+height*(.5+.16*top);
        vec3 corner=center+right*VERTEX.x*span.x+up*VERTEX.y*span.y;
        POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(corner,1.);
    }
    tone=COLOR.rgb;
    shape=vec3(float(pine),top,.55/side);
}
void fragment(){
    float x=abs(UV.x-.5)*2.;
    float y=floor((1.-UV.y)*13.)/13.;
    float branch=mix(.31,.21,shape.x);
    float tree=mix(1.-1.14*max(0.,y-.59),1.15-y,shape.x);
    float outline=mix(y<branch?shape.z:tree,1.-max(0.,abs(y-.49)-.25)*1.52,shape.y);
    float mass=0.;
    float tip=0.;
    if(cut>.5){
        vec2 grid=floor(UV*16.)+.5;
        vec2 ink=grid/16.-.5;
        vec2 id=floor(seed*108.);
        float patch=textureLod(fleck,(floor(grid*.46)+id)/128.,0.).r-.5;
        float dot_ink=textureLod(fleck,(grid+id)/128.,0.).r-.5;
        float needle=shape.x;
        float radius=max(abs(ink.x),abs(ink.y))+.29*min(abs(ink.x),abs(ink.y));
        float lobes=fract((1.-UV.y)*4.1+seed.x*.7);
        float steps=(.5-lobes)*.24*needle;
        float arms=radius+.18*min(abs(ink.x),abs(ink.y))*needle;
        float standing=y<branch?shape.z:tree+steps+.23*patch;
        float rim=1.-arms*1.97+.28*patch;
        outline=x+mix(standing-x,rim,shape.y*shape.y);
        float peak=1.-smoothstep(.07,.56,radius);
        tip=mix(y,peak,shape.y);
        mass=.64*patch+.35*dot_ink+steps;
    }
    if(x>outline)discard;
    ALBEDO=y<branch && shape.y<.5?vec3(.094,.045,.019):tone*(.4+.84*y+.19*shape.y-.17*x);
    if(cut>.5 && (y>=branch || shape.y>.49)){
        vec3 leaf=tone*mix(vec3(.57,.74,.72),vec3(1.68,1.66,1.46),tip);
        leaf*=vec3(1.08,1.04,.98)+mass*vec3(.93,.76,.62);
        leaf+=vec3(.064,.044,.003)*tip*shape.x*(.65+seed.x);
        leaf*=mix(vec3(.74,.91,1.26),vec3(1.04,1.31,1.41),tip);
        leaf+=vec3(.04,.065,.021)*tip*tip;
        float row=fract((y+seed.x*.16)*5.);
        float sunlit=smoothstep(.37,.93,row+.13*mass);
        leaf*=.73+.43*sunlit;
        leaf+=shape.x*vec3(.041,.081,.052)*tip*tip*tip;
        ALBEDO=leaf*leaf_gain;
    }else if(cut>.5){
        ALBEDO=mix(vec3(.071,.039,.016),tone*.55,shape.y);
    }
    NORMAL=normalize(mat3(VIEW_MATRIX)*vec3(.08,1.,.15));
    EMISSION=sky_return(ALBEDO);
    if(!IN_SHADOW_PASS && cut>.5 && clouds_enabled && field_sun.w>0. && (y>=branch || shape.y>.49)){
        ALBEDO*=harvest_light(crown_site,vec3(0.,1.,0.));
    }
    ROUGHNESS=1.;
}
