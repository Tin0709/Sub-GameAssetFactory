shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform sampler2D meadow:source_color,filter_nearest_mipmap,repeat_disable;
uniform sampler2DArray slab_ink:filter_nearest_mipmap,repeat_enable;
uniform bool cut_stone=false;
uniform float rock_clouds=0.;
uniform float soil_bounce=0.;
uniform vec3 sun_axis;
uniform bool ranged=false;
#include "res://materials/harvest_light.gdshaderinc"
#ifdef GAF_SHARED_MIST
#include "res://materials/world_map_mist.gdshaderinc"
#endif
#include "res://scenes/dev/world/foliage.gdshaderinc"
