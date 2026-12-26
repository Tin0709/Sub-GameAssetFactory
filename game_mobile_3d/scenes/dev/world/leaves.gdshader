shader_type spatial;
render_mode cull_disabled,specular_disabled;
uniform sampler2D meadow:source_color,filter_nearest_mipmap,repeat_disable;
#include "foliage.gdshaderinc"
