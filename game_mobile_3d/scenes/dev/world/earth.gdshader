shader_type spatial;
render_mode cull_disabled;
uniform sampler2D survey : filter_nearest, repeat_disable;
uniform sampler2D fleck : filter_nearest_mipmap, repeat_enable;
uniform vec4 domain;
uniform bool aged=false;
varying vec3 p;
const vec3 pigments[16]=vec3[16](
 vec3(.51,.63,.24),vec3(.305,.457,.205),vec3(.63,.659,.297),vec3(.57,.52,.363),
 vec3(.145,.379,.397),vec3(.758,.68,.48),vec3(.688,.552,.271),vec3(.418,.519,.158),
 vec3(.706,.656,.313),vec3(.629,.474,.295),vec3(.473,.493,.245),vec3(.535,.50,.415),
 vec3(.397,.401,.394),vec3(.471,.55,.274),vec3(.553,.535,.502),vec3(.492,.47,.433));
float tex(vec2 q){return texture(fleck,q/128.).r-.5;}
void fragment(){
 vec3 n=normalize(cross(dFdx(p),dFdy(p)));
 if(dot(n,CAMERA_POSITION_WORLD-p)<0.)n=-n;
 NORMAL=mat3(VIEW_MATRIX)*n;
 vec3 loc=texture(survey,(p.xz-domain.xy-n.xz*.012)/domain.zw).rgb;
 int k=clamp(int(round(loc.r*255.)),0,15);
 vec2 plane=abs(n.y)>.52?p.xz:vec2(p.x+p.z,p.y);
 float grain=tex(plane*16.);
 float mottled=tex(plane*3.8);
 float broad=tex(plane*.51);
 vec3 dye=pigments[k];
 float ao=1.-loc.g*.23;
 if(abs(n.y)<.42){

   if(k!=15 && k!=4){
    float band=fract(p.y*2.+.002);
    dye=mix(vec3(.49,.334,.201),vec3(.64,.452,.285),.5+mottled);
    if(k<=2 && band>.58+grain*.39)dye=pigments[k]*.9;
    if(k==3 || k==5)dye=pigments[k]*.84;
    ao=.76+.24*band;
   }else dye*=.86;
 }
 float variation=grain*.135+mottled*.147+broad*.122;
 if(k==6 || k==7){
   variation+=.13*step(.54,fract(p.x*1.25))-.08;
   if(aged)dye=mix(dye,pigments[2],.33);
 }
 if(k==15){
   float ledge=tex(vec2(p.x+p.z,p.y*6.));
   variation+=ledge*.13;
   dye=mix(dye,vec3(.355,.413,.23),smoothstep(.23,.48,mottled)*.67);
 }
 if(k==1 && grain>.37 && mottled>.09)dye=mix(dye,vec3(.58,.395,.165),.65);
 if(k==12){
    variation*=.46;
    if(broad>.316 && mottled<.117)variation-=.084;
    if(broad>.355 && abs(mottled+grain*.12)<.035)variation-=.17;
    vec2 f=abs(p.xz-vec2(p.z<0.?-46.:37.,24.));
    float t=min(f.x,f.y);
    if((f.y<3.99 || (f.x<3.49 && (p.z< -92. || p.z>104.))) && max(f.x,f.y)>4.8){
     if(abs(t-.135)<.057)dye=vec3(.934,.727,.298);
     if(abs(t-(f.y<f.x?3.66:3.18))<.072)dye=vec3(.846,.815,.698);
    }
 }
 if(k==4){
   float ripple=tex(plane*vec2(1.5,7.)+TIME*.52);
   dye=mix(vec3(.32,.617,.56),vec3(.105,.321,.37),smoothstep(.45,.96,loc.b));
   variation=grain*.04+ripple*.122+step(.438,ripple)*.157;
   ROUGHNESS=.32;
   SPECULAR=.48;
 }else{ROUGHNESS=.94;SPECULAR=.08;}
 ALBEDO=pow(max(vec3(.02),dye*(1.+variation)),vec3(2.2))*ao;
}
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
