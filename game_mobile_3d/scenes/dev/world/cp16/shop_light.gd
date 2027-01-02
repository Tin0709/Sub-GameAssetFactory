extends RefCounted
## Attach to the three working storefronts. Reuse the terrain's contact
## texture without adding a viewport, re-baking lights or cloning materials.
var shop_mats:Array[ShaderMaterial]=[]
var paving:ShaderMaterial
var area:=Vector3.ZERO
var use_contacts:=false
var option:=2
var span_mode:=3
var _span_sent:=-1
var _foot:=Vector3.INF

func bind(world):
	paving=world.street.plan.clay
	# Preserve the old taper and both ink studies as comparison controls.
	if "cp16-wire-ink" in world.args:span_mode=1
	elif "cp16-gap" in world.args:span_mode=2
	elif "cp16-wide-wire" in world.args:span_mode=0
	else:span_mode=3
	for b in world.street.plan.homes:
		if b.has_meta("retail_bulb"):shop_mats.append(b.mat)
	if "cp16-soft-shop" in world.args:option=1

func follow_span(fixed:bool,foot:Vector3):
	if not paving:return
	if span_mode==3 and fixed and foot!=_foot:
		_foot=foot
		paving.set_shader_parameter("cp16_walker",foot)
	var mode:=span_mode if fixed or span_mode!=3 else 0
	if mode!=_span_sent:
		_span_sent=mode
		paving.set_shader_parameter("cp16_span_view",mode)

func configure(active:bool,contact:bool,soil):
	use_contacts=contact
	area=Vector3.ZERO
	for mat in shop_mats:
		mat.set_shader_parameter("cp16_fascia",option if active else 0)
		mat.set_shader_parameter("cp16_contact_map",soil.field if contact else null)
		mat.set_shader_parameter("cp16_contact_area",area)
	if paving:
		if not active:
			_span_sent=0
			paving.set_shader_parameter("cp16_span_view",0)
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
	_span_sent=-1
	_foot=Vector3.INF
	paving=null
