extends RefCounted
## Attach to the three working storefronts. Reuse the terrain's contact
## texture without adding a viewport, re-baking lights or cloning materials.
var shop_mats:Array[ShaderMaterial]=[]
var paving:ShaderMaterial
var area:=Vector3.ZERO
var use_contacts:=false
var option:=2
var span_mode:=0

func bind(world):
	paving=world.street.plan.clay
	# Use the original depth/stride taper for tagged overhead spans.
	if "cp16-wire-ink" in world.args:span_mode=1
	elif "cp16-gap" in world.args:span_mode=2
	for b in world.street.plan.homes:
		if b.has_meta("retail_bulb"):shop_mats.append(b.mat)
	if "cp16-soft-shop" in world.args:option=1

func configure(active:bool,contact:bool,soil):
	use_contacts=contact
	area=Vector3.ZERO
	for mat in shop_mats:
		mat.set_shader_parameter("cp16_fascia",option if active else 0)
		mat.set_shader_parameter("cp16_contact_map",soil.field if contact else null)
		mat.set_shader_parameter("cp16_contact_area",area)
	if paving:
		paving.set_shader_parameter("cp16_span_view",span_mode if active else 0)
		paving.set_shader_parameter("cp16_contact_map",soil.field if contact else null)
		paving.set_shader_parameter("cp16_contact_area",area)
	if contact:update(soil)

func update(soil):
	if not use_contacts:return
	var region:=Vector3(soil.origin.x,soil.origin.y,1./float(soil.SIZE))
	if area==region:return
	area=region
	if paving:paving.set_shader_parameter("cp16_contact_area",area)
	for mat in shop_mats:mat.set_shader_parameter("cp16_contact_area",area)

func clear():
	configure(false,false,null)
	shop_mats.clear()
	paving=null
