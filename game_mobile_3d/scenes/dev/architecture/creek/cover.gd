extends RefCounted
## One opaque set of batches, including fixtures. Reversible even halfway through.
var batches:=[]
var amount:=0.
var inside:=false
var mode:=2
var mat:ShaderMaterial
var hidden:=false
var channel:="reveal"
var footprint:=Rect2(-17.8,-11.8,35.6,25.04)

func setup(material:ShaderMaterial,groups:Array)->void:
	mat=material
	for group in groups:batches.append_array(group.get_children())

func crosses(foot:Vector3)->bool:
	var padding:=.74 if inside else 0.
	inside=footprint.grow(padding).has_point(Vector2(foot.x,foot.z))
	return inside

func advance(open:bool,dt:float)->void:
	var next:=move_toward(amount,float(open),dt/.46)
	if amount==next:return
	amount=next
	mat.set_shader_parameter(channel,smoothstep(0.,1.,amount))
	if hidden==(amount==1.):return
	hidden=amount==1.
	for batch in batches:
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if hidden else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
