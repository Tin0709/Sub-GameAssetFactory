vec3 paint_turf(vec3 color,float value,float tone){
 float a=ink_strength*value;
 return color+max(a,0.)*vec3(.41,.305,.062)+min(a,0.)*vec3(.33,.223,-.057)
             +tone*vec3(.107,.065,-.046);
}
vec3 paint_loam(vec3 color,float value){
 return color+ink_strength*(max(value,0.)*vec3(.397,.359,.24)+min(value,0.)*vec3(.42,.383,.246));
}
vec3 paint_shale(vec3 color,float value){
 return color+ink_strength*(max(value,0.)*vec3(.414,.372,.307)+min(value,0.)*vec3(.51,.49,.406));
}
