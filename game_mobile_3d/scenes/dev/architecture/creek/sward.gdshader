shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D mask: filter_nearest,repeat_disable;
uniform bool fallow=false;
uniform vec2 land_offset;
varying vec3 pt;
float hash(vec2 v){
	vec3 q=fract(vec3(v.xyx)*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void vertex(){pt=VERTEX;}
void fragment(){
	vec3 nm=normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if(nm.z<0.)nm=-nm;
	NORMAL=nm;
	vec2 p=pt.xz;
	float band=hash(floor(p*.68));
	float wide=hash(floor(p*.16));
	float fine=mix(hash(floor(p*7.)),.5,smoothstep(.13,.44,length(fwidth(p))));
	float patch=sin(.196*p.x+.156*p.y+sin(.31*p.y))*.5+.5;
	int id=int(texture(mask,(p+land_offset)/vec2(textureSize(mask,0)) * 2.).r*255.+.5);
	float furrow=fract((p.x+sin(p.y*.076)*.42)*.834);
	vec3 c=mix(vec3(.122,.231,.049),vec3(.354,.483,.103),.26*wide+.27*band+.47*patch);
	vec3 soil=vec3(.315,.186,.088);
	if(p.x<=0.){
		float yard=smoothstep(0.,9.,max(p.y-58.,-62.-p.y));
		if(id==0)c=mix(vec3(.218,.296,.065),c,yard);
	}
	if(id==1)c=mix(vec3(.54,.305,.046),vec3(.886,.607,.146),.37*band+.343*patch+.24*furrow);
	if(id==2){
		float row=abs(fract((p.x-.19*sin(p.y*.137))/1.44+.5)-.5);
		c=mix(vec3(.145,.126,.042),vec3(.229,.343,.035),.18*patch+.13*band+.69*(1.-smoothstep(.21,.45,row)));
	}
	if(id==3||id==10)c=mix(soil,vec3(.677,.433,.149),.17*patch+.41*band+.29*furrow);
	if(fallow&&id>0&&(id<=3||id==10))c=mix(c,vec3(.175,.197,.049),.45*patch);
	if(id==4)c=vec3(.428,.362,.277)*(.76+.47*fine);
	if(id==7)c=mix(vec3(.167,.197,.033),soil,.1+.61*band);
	if(id==5)c=vec3(.454,.291,.122)*(.92+.16*band);
	if(id==6)c=soil*.87;
	if(id==8)c=mix(vec3(.259,.207,.128),vec3(.46,.405,.312),band);
	if(id==9){
		float riffle=hash(floor(p*vec2(1.73,10.)+vec2(-TIME*.43,0.)));
		float band2=.5+.5*sin(p.y*1.37+1.8*sin(p.x*.38));
		c=mix(vec3(.035,.134,.151),vec3(.108,.29,.27),.5*band2+.4*wide)+smoothstep(.91,1.,riffle)*.144*band2;
	}
	if(abs((INV_VIEW_MATRIX*vec4(nm,0.)).y)<.58)c=soil;
	ALBEDO=c*(.76+.29*fine+.112*wide);
}
