extends "../architecture/creek/kit.gd"
## The shallow willow arm stays quiet. No map pin or artificial light.
const BARK=["65462f","916442","554032","784f31","896341","624c3c"]
func install(plan):
	name="West Pond willow lodge"
	plan.add_child(self)
	position=Vector3(-463.7,-2.,325.55)
	joint_span=2
	begin()
	stamp=false
	layer="reserve"
	# Mud core below interlocked willow poles. Its submerged base keys into the bed.
	box(0,-.5,0,2.62,1.11,2.36,"4d3c2c",STONE)
	at(0,0,0,34)
	box(.064,-.156,0,2.56,.85,2.01,"53412c",STONE)
	at(.05,0,.05,-14)
	box(0,.425,0,1.76,.35,1.56,"60482c",STONE)
	box(-.18,.624,0,1.17,.22,1.08,"655034",STONE)
	frame=Transform3D.IDENTITY
	hit(0,-.125,0,2.63,1.94,2.36)
	var rng=RandomNumberGenerator.new()
	rng.seed=53196
	for i in 13:
		var angle=i*TAU/13.
		at(cos(angle)*1.09,0,sin(angle)*.99,i*27.+rng.randf_range(-16,16))
		box(0,.021,0,.681,rng.randf_range(.49,.89),.777,["4f4030","594737","675436"][i%3],STONE)
	for i in 34:
		var a=i*2.4
		var radius=rng.randf_range(1.49,2.04)
		var low=Vector3(cos(a)*radius,-.12,sin(a)*radius*.91)
		var b=a+rng.randf_range(-2.38,2.38)
		var high=Vector3(cos(b)*.53-.14,rng.randf_range(.68,.89),sin(b)*.46)
		pole_piece(low,high,rng.randf_range(.079,.17),i)
	# Split branches across the crown. A small side cache points upstream.
	for i in 18:
		var a=i*2.4
		var u=Vector3(cos(a),0,sin(a))
		var t=Vector3(-u.z,0,u.x)
		var start=u*rng.randf_range(.47,.98)+Vector3.UP*rng.randf_range(.55,.77)
		pole_piece(start+t*rng.randf_range(.26,.54),u*1.21-t*rng.randf_range(.45,1.22)+Vector3.UP*rng.randf_range(-.17,.42),rng.randf_range(.079,.145),i)
	for i in 9:
		var a=i*1.86
		var dir=Vector3(sin(a),0,cos(a))
		pole_piece(-dir*.85+Vector3(-.08,.65,.05),dir*.74+Vector3(-.13,.976,.18),.099+i*.004,i+3)
	for i in 7:
		var x=rng.randf_range(1.17,1.53)
		var tip=Vector3(rng.randf_range(1.9,2.84),-.19,rng.randf_range(-1.42,.67))
		pole_piece(tip,Vector3(x,rng.randf_range(.07,.32),.03),.073+i*.01,i+1)
	at(1.2,.5,-4.05,18.)
	preload("gnaw_mark.gd").build(self)
	finish()
	for node in layers.reserve.get_children():
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		node.visibility_range_end=93.

func pole_piece(a:Vector3,b:Vector3,width:float,index:int):
	var ray=b-a
	var x=ray.normalized()
	var z=x.cross(Vector3.UP).normalized()
	frame=Transform3D(Basis(x,z.cross(x),z),(a+b)*.5)
	box(0,0,0,ray.length(),width,width,BARK[index%BARK.size()],WOOD)
	if index%4==0:
		box(ray.length()*.5+.024,0,0,.05,width*.83,width*.84,"cfaa6a",WOOD)
	if index%5==1:
		frame=frame.translated_local(Vector3(ray.length()*.26,0,0)).rotated_local(Vector3.BACK,.62)
		box(.212,0,0,.49,width*.46,width*.49,"694327",WOOD)
