extends RefCounted
## Local horizontal irradiance atlas. Metres in the module's XZ plane.
## R sky access, G bounce from ceiling lights, B transmitted light, A enclosure.
const RECT:=Rect2(-24,-20,48,46)
const PPM:=4
static var image:Image
static var texture:ImageTexture

static func bake(sample:Callable,rect:Rect2=RECT,ppm:int=PPM)->Image:
	var img:=Image.create_empty(int(rect.size.x*ppm),int(rect.size.y*ppm),false,Image.FORMAT_RGBA8)
	for j in img.get_height():
		for i in img.get_width():
			var p:=rect.position+Vector2(i+.5,j+.5)/float(ppm)
			img.set_pixel(i,j,sample.call(p.x,p.y))
	return img

static func bind_alder(mat:ShaderMaterial)->void:
	if not texture:
		image=bake(alder)
		texture=ImageTexture.create_from_image(image)
	mat.set_shader_parameter("irradiance",texture)
	mat.set_shader_parameter("use_zones",true)
	mat.set_shader_parameter("use_spill",true)

static func sample_at(p:Vector3,field:Image=null)->Color:
	if field==null:field=image
	# World shells bake 2 samples/metre, Studio and upstairs surfaces use 4.
	# Match the normalized lookup in the building shader on both grids.
	var size:=Vector2(field.get_size())
	var uv:=(Vector2(p.x,p.z)-RECT.position)/RECT.size*size-Vector2(.5,.5)
	if not Rect2(Vector2.ZERO,size-Vector2.ONE).has_point(uv):return Color(1,0,0,0)
	var i:=floori(uv.x)
	var j:=floori(uv.y)
	return field.get_pixel(i,j).lerp(field.get_pixel(i+1,j),uv.x-i).lerp(field.get_pixel(i,j+1).lerp(field.get_pixel(i+1,j+1),uv.x-i),uv.y-j)

static func alder(x:float,z:float)->Color:
	var enclosure:=smoothstep(-.18,.28,minf(16.93-absf(x),9.99-absf(z)))
	var sky:=.13
	var bounce:=.77+.15*cos(x*PI/3.)+.08*cos((z+2.)*PI*.43)
	if z< -4.35:
		var dock:=exp(-Vector2((x+10.8)*.56,(z+10.)*.39).length_squared())
		var exit_light:=exp(-Vector2((x-10.9)*1.08,(z+10.)*.48).length_squared())
		sky=.039+.93*dock+.95*exit_light
		bounce*=.68
		if z> -5.93:
			sky+=.09*exp(-pow((x-8.58)*.49,2))
			bounce*=.79
		elif x> -3.6:
			if x<1.35:bounce=.82+.18*exp(-pow(x-.4,2))
			elif x<6.3:bounce=.64+.35*exp(-Vector2(x-4.1,z+8.9).length_squared()*.55)
			elif x<9.42:bounce=.56+.37*exp(-Vector2(x-8.52,z+9.2).length_squared())
			elif x>12.52:bounce*=1.2
	else:
		var dist:=Vector2(maxf(0.,absf(x)-13.),maxf(0.,10.-z)).length()
		sky+=.85*exp(-dist*.294)
		bounce*=1.-.29*smoothstep(6.,10.,z)
	var spill:=0.
	if z>9.75 and z<24. and absf(x)<21.:
		# Three samples across a luminous aperture. Trace to each post at the awning line.
		var d:=maxf(z-10.,0.)
		for portal in [[-10.7,3.2,.63],[-6.,1.21,1.],[-.5,4.,.62],[5.,1.21,1.],[10.14,3.7,.63]]:
			var width:float=portal[1]
			var strength:float=portal[2]
			var delta:float=x-portal[0]
			var coverage:=1.-smoothstep(width*.55,width+.46+d*.47,absf(delta))
			if coverage<.001:continue
			var light:=0.
			for t in [-.64,0.,.64]:
				var src:float=portal[0]+t*width
				var transmission:=1.
				if d>2.5:
					var ray:=lerpf(src,x,2.55/d)
					for post in [-15.65,-9.65,-2.65,2.39,9.62,15.55]:
						transmission*=smoothstep(.13,.33+d*.026,absf(ray-post))
				light+=transmission
			spill+=strength*coverage*light/3./(1.+d*d*.056)
		spill*=smoothstep(9.75,10.35,z)*(1.-smoothstep(17.,23.9,z))
	return Color(clampf(sky,0.,1.),bounce,minf(1.,spill),enclosure)

# Never edit shared Jade resources. Local surface overrides die with the lab actor.
var surfaces:=[]
var previous:=Color(-1,0,0)
func attach(actor)->void:
	for mesh in actor.meshes:
		for i in mesh.mesh.get_surface_count():
			var src:=mesh.get_active_material(i) as StandardMaterial3D
			if not src or not src.albedo_texture:continue
			var copy:=src.duplicate() as StandardMaterial3D
			var original:Material=mesh.get_surface_override_material(i)
			mesh.set_surface_override_material(i,copy)
			copy.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
			copy.emission_texture=src.albedo_texture
			copy.emission_enabled=true
			surfaces.append([src,copy,mesh,i,original])

func detach()->void:
	for pair in surfaces:pair[2].set_surface_override_material(pair[3],pair[4])
	surfaces.clear()

static func response(f:Color,night:float,power:bool,streamed:bool)->Color:
	var trans:=lerpf(1.,.44+.56*f.r,f.a)
	var lit:=(f.g*f.a*(.14+.28*night)+f.b*night*.55) if power else 0.
	if streamed:
		# Preserve some sky on the actor after a blackout (night shelter
		# study). Door spill is additive in the field, so compress its peak
		# where the same practical is already illuminating Jade directly.
		# StandardMaterial albedo is supplied in sRGB, while the atlas
		# stores a linear energy ratio. Avoid darkening twice in shadows.
		trans=Color(lerpf(trans,1.,.4*night),0.,0.).linear_to_srgb().r
		lit=lit/(1.+1.82*lit)
	return Color(trans,lit,night)

var previous_bounce:=0.
func shade(p:Vector3,night:float,power:bool,field:Image=null,streamed:=false,bounce:=0.)->void:
	var key:=response(sample_at(p,field),night,power,streamed)
	var trans:=key.r
	var lit:=key.g
	if previous.is_equal_approx(key) and is_equal_approx(previous_bounce,bounce):return
	previous=key
	previous_bounce=bounce
	# Separate the belt light return from the house circuit. Compress
	# it near working ceiling lights and keep the authored atlas intact.
	lit+=bounce/(1.+lit*8.)
	for pair in surfaces:
		var copy:StandardMaterial3D=pair[1]
		copy.albedo_color=pair[0].albedo_color*Color(trans,trans,trans)
		copy.emission=Color(1.,.90-.09*night,.74-.12*night)
		copy.emission_energy_multiplier=lit
