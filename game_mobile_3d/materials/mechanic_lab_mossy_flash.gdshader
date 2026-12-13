shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

instance uniform float hit_flash : instance_index(0) = 0.0;
instance uniform float flash_red : instance_index(2) = 3.2;
uniform bool neon_surface_flash = false;
#define ZOMBIE_HIT_FLASH
#define MOSSY_SKIN
#include "res://materials/mechanic_lab_zombie_skin.gdshaderinc"
