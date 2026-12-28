extends RefCounted
## World-only lighting of the local site grid. Seven sodium heads and
## two fluorescent canopies, one 39.4 KiB RG8 atlas for both LODs.
const HEADS=[[-176.,-3.197],[-126.,-3.197],[-176.,9.797],[-124.5,11.797],
	[-174.5,-10.797],[-126.,-28.047],[-122.,-35.797]]
# Clear the last pair of stalls and retain a corner for the kerb ramp.
const COMMUNITY=[[-176.,-3.197],[-126.,-4.51],[-176.,9.797],[-125.62,13.91],
	[-174.5,-10.797],[-126.,-28.047],[-122.,-35.797]]
var receivers=[]
var power_uniform="strength"
var spill=[]
var last=-1.

static func enabled():
	var args=OS.get_cmdline_user_args()
	return "plain_clinic" not in args and "cold_apron" not in args and "--old-lamps" not in args

static func bulbs(plan):
	if not enabled():return
	for head in COMMUNITY if plan.community else HEADS:
		plan.box(head[0],4.357,head[1],.233,.042,.435,Color(1.,.93,.68,.79))

func stamp(sheet,x,z,w,d,white):
	var center=Vector2(x+186.,z+51.)*2.
	var radius=Vector2(w,d)*2.
	for j in range(maxi(0,floori(center.y-radius.y)),mini(140,ceili(center.y+radius.y))):
		for i in range(maxi(0,floori(center.x-radius.x)),mini(144,ceili(center.x+radius.x))):
			var r=((Vector2(i+.5,j+.5)-center)/radius).length_squared()
			if r>=1.:continue
			var value=(1.-r)*(1.-r)/(1.+1.42*r)
			var c=sheet.get_pixel(i,j)
			if white:c.g=maxf(c.g,value*.72)
			else:c.r=maxf(c.r,value)
			sheet.set_pixel(i,j,c)

func atlas(heads):
	var sheet=Image.create_empty(144,140,false,Image.FORMAT_RG8)
	for head in heads:stamp(sheet,head[0],head[1],6.84,6.47,false)
	for delta in [-2.9,0.,2.9]:stamp(sheet,-150.+delta,-7.47,4.3,4.73,true)
	for delta in [-2.,0.,2.]:stamp(sheet,-123.5,-22.87+delta,5.4,3.8,true)
	return ImageTexture.create_from_image(sheet)

func street(material):
	# Only the clinic apron samples this map. Reuse the existing street
	# pixel shader, lamp clock and one RG8 table. No separate ground mesh.
	power_uniform="care_watts"
	var code=material.shader.code
	var shader=Shader.new()
	shader.code=code.replace("uniform float lamp_power","uniform sampler2D care_pool : filter_linear, repeat_disable;\nuniform float care_watts=0.;\nuniform float lamp_power").replace("ROUGHNESS=1.;","""
	if(care_watts>0. && world.y<.12 && n.y>.5 && world.x< -114. && world.x> -186. && world.z<19. && world.z> -51.){
		vec2 light=texture(care_pool,(world.xz+vec2(186.,51.))/vec2(72.,70.)).rg;
		EMISSION+=care_watts*(light.r*vec3(1.,.504,.157)+light.g*vec3(.87,.818,.637))*(.037+.86*ALBEDO);
	}
	ROUGHNESS=1.;""")
	material.shader=shader
	material.set_shader_parameter("care_pool",atlas(COMMUNITY))
	receivers.append(material)

func build(source):
	var site=source.find_child("Site grid - asphalt, paths & lawn",true,false)
	if not site:return
	var texture=atlas(HEADS)
	for i in site.mesh.get_surface_count():
		var m=site.get_active_material(i)
		if not m is StandardMaterial3D or not m.albedo_texture:continue
		var mat=ShaderMaterial.new()
		mat.shader=preload("clinic_pools.gdshader")
		mat.set_shader_parameter("paving",m.albedo_texture)
		mat.set_shader_parameter("pools",texture)
		mat.set_shader_parameter("finish",Vector2(m.roughness,m.metallic_specular))
		site.set_surface_override_material(i,mat)
		receivers.append(mat)

# Restrict the local fill to the vehicles and people under the two
# awnings. The distance fade leaves just the static apron and cores.
func canopy(parent):
	if "flat_bays" in OS.get_cmdline_user_args():return
	for entry in [[-150.,-7.72,5.62,"ffce8a",1.08],[-123.83,-22.85,4.78,"ffe6bc",.94]]:
		var lamp=SpotLight3D.new()
		lamp.position=Vector3(entry[0],3.16,entry[1])
		lamp.rotation.x=-PI*.5
		lamp.spot_angle=73.
		lamp.spot_range=entry[2]
		lamp.spot_attenuation=.71
		lamp.spot_angle_attenuation=.5
		lamp.light_color=Color(entry[3])
		lamp.light_specular=.38
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=32.
		lamp.distance_fade_length=14.
		lamp.visible=false
		parent.add_child(lamp)
		spill.append([lamp,entry[4]])

func dim(power,evening):
	var value=power*(1.+evening*.73)
	if is_equal_approx(value,last):return
	last=value
	for row in spill:
		row[0].visible=power>.001
		row[0].light_energy=value*row[1]
	for mat in receivers:mat.set_shader_parameter(power_uniform,value)
