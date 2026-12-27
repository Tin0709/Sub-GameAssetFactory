extends RefCounted
## World-only lighting of the local site grid. Seven sodium heads and
## two fluorescent canopies, one 39.4 KiB RG8 atlas for both LODs.
const HEADS=[[-176.,-3.197],[-126.,-3.197],[-176.,9.797],[-124.5,11.797],
	[-174.5,-10.797],[-126.,-28.047],[-122.,-35.797]]
var receivers=[]
var last=-1.

static func enabled():
	var args=OS.get_cmdline_user_args()
	return "plain_clinic" not in args and "cold_apron" not in args and "--old-lamps" not in args

static func bulbs(plan):
	if not enabled():return
	for head in HEADS:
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

func build(source):
	var site=source.find_child("Site grid - asphalt, paths & lawn",true,false)
	if not site:return
	var sheet=Image.create_empty(144,140,false,Image.FORMAT_RG8)
	for head in HEADS:stamp(sheet,head[0],head[1],6.84,6.47,false)
	for delta in [-2.9,0.,2.9]:stamp(sheet,-150.+delta,-7.47,4.3,4.73,true)
	for delta in [-2.,0.,2.]:stamp(sheet,-123.5,-22.87+delta,5.4,3.8,true)
	var texture=ImageTexture.create_from_image(sheet)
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

func dim(power,evening):
	var value=power*(1.+evening*.73)
	if is_equal_approx(value,last):return
	last=value
	for mat in receivers:mat.set_shader_parameter("strength",value)
