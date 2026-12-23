extends "res://scenes/dev/art_direction_v2/props.gd"

const Leaves=preload("res://scenes/dev/art_direction_v3/leaves.gdshader")
const BARK=["48302a","614134","50332c","714d39","513733"]
var groves:Array[Dictionary]=[]

# A leafy spray has two broad planes joined along a shallow fold.
# UV.y is distance from the twig, UV2 identifies the cutout.
func spray(base:Vector3,angle:float,r:float,col:Color) -> void:
	var v:=Vector3(cos(angle),0,sin(angle))
	var u:=v.cross(UP)
	var pitch:=rng.randf_range(-.23,.23)
	var seed:=Vector2(rng.randi_range(1,900),0)
	var width:=r*rng.randf_range(.35,.51)
	var drop:=rng.randf_range(.19,.41)
	for j in 2:
		var n:Vector3=(UP+v*(drop if j else .05)-u*pitch).normalized()
		for index in [0,2,1,2,3,1]:
			var uv:=Vector2(float(index%2),float(j+(index>>1))*.5)
			var t:=uv.y
			var x:float=(uv.x*2.-1.)*width
			var y:float=pitch*x+r*(.065*t-drop*t*t)
			geo.set_uv(uv)
			geo.set_uv2(seed)
			pt(base+v*r*(t-.18)+u*x+UP*y,n,col)
		count+=2

func crown(center:Vector3,r:float,light:float) -> void:
	var rot:=rng.randf_range(0,TAU)
	for level in 3:
		var k:float=clampf(light+.19*(level-1)+rng.randf_range(-.095,.095),0.,1.)
		var color:=Color("225849").lerp(Color("70a33a"),minf(1.,k*1.7))
		color=color.lerp(Color("c2d84d"),maxf(0.,k-.57)*2.25)
		var p:=center+UP*r*(level-1)*.165
		for j in 5:
			var a:float=rot+TAU*j/5.+level*2.24+rng.randf_range(-.18,.18)
			var size:float=r*rng.randf_range(.96,1.26)*(1.-.12*level)
			spray(p+Vector3(cos(a),0,sin(a))*r*.18,a,size,shade(color,rng.randf_range(.89,1.1)))

func limb(a:Vector3,b:Vector3,r:float,s:float) -> void:
	var axis:=(b-a).normalized()
	var ref:=axis.cross(Vector3.BACK if absf(axis.z)<.94 else Vector3.RIGHT).normalized()
	var count_sides:=7 if r>.2 else 5
	for i in count_sides:
		var u:=ref.rotated(axis,i*TAU/count_sides)
		var v:=ref.rotated(axis,(i+1)*TAU/count_sides)
		var c:=Color(BARK[rng.randi_range(0,4)])
		quad(a+u*r,a+v*r,b+v*s,b+u*s,c)
		tri(b,b+u*s,b+v*s,c)

func oak(x:float,z:float,k:float,phase:float) -> void:
	var base:=Vector3(x,0,z)
	var trunk:=start("Heartwood")
	var top:=base+Vector3(.08,2.28,0)*k
	limb(base-UP*.1,base+Vector3(-.12,1.05,.08)*k,.73*k,.51*k)
	limb(base+Vector3(-.12,.87,.08)*k,top,.54*k,.43*k)
	var tips:Array[Dictionary]=[]
	for i in 9:
		var a:=TAU*i/9.+phase
		var v:=Vector3(cos(a),0,sin(a))
		var toe:=base+v*k*rng.randf_range(.77,1.21)+UP*.26*k
		limb(base+UP*.88*k,toe,.43*k,.24*k)
		limb(toe-UP*.025*k,toe+v*.76*k-UP*.31*k,.25*k,.095*k)
	var joint:=top
	for j in 3:
		var next:=joint+Vector3([-.34,.49,-.25][j],1.52,.15*cos(phase+j))*k
		limb(joint-UP*.15*k,next,(.46-.116*j)*k,(.36-.118*j)*k)
		for i in (4 if j<2 else 3):
			var a:=phase+1.97*j+TAU*i/(4 if j<2 else 3)+rng.randf_range(-.14,.14)
			var v:=Vector3(cos(a),0,sin(a))
			var arm:=joint.lerp(next,.13+.1*i)
			var length:float=(3.39-.87*j)*k*rng.randf_range(.91,1.09)
			var fork:=arm+v*length*.52+UP*.53*k
			var radius:=k*(.214-.044*j)
			limb(arm,fork,radius,radius*.78)
			var elbow:=fork+v*length*.28+UP*.79*k
			limb(fork-v*.06*k,elbow,radius*.82,radius*.59)
			var tip:=elbow+v*length*.2+UP*rng.randf_range(.49,1.04)*k
			limb(elbow,tip,radius*.62,.048*k)
			limb(elbow.lerp(tip,.26),tip+v.rotated(UP,1.44)*k*.64,radius*.29,.029*k)
			tips.append({"p":tip,"r":rng.randf_range(1.32,1.82)*k,"light":.214+.234*j})
			var twig:=fork+v.rotated(UP,1.04)*1.34*k+UP*k*.87
			limb(fork,twig,radius*.58,.048*k)
			tips.append({"p":twig,"r":k*1.04,"light":.159+.195*j})
		joint=next
	tips.append({"p":joint,"r":k*1.38,"light":.93})
	hit(x,0,z,.98*k,5*k,.98*k)
	var regular=mat
	var foliage:=start("Canopy")
	mat.shader=Leaves
	mat.set_shader_parameter("fade",1.)
	for t in tips:crown(t.p,t.r,t.light)
	flush()
	mat=regular
	groves.append({"wood":trunk,"leaves":foliage,"p":base,"scale":k})

var grass_sites:Array[Vector3]=[]

func grass_patch(x:float,z:float,k:float,flowers:bool) -> void:
	grass_sites.append(Vector3(x,k,z))
	for i in 8:
		var a:float=i*2.4
		var h:=rng.randf_range(.14,.43)*k
		var v:=Vector3(cos(a),0,sin(a))
		var p:=Vector3(x,-.015,z)+v*k*rng.randf_range(.02,.29)
		var tip:=p+(UP+v*.43)*h
		if flowers and i%3==0:
			rod(p,tip,.038*k,Color(LEAF[2]))
			var bloom:=tip+UP*.08*k
			rod(tip,bloom,.038*k,Color(LEAF[2]))
			block(bloom,Vector3(.16,.099,.16)*k,Color("fdf0ca" if i else "ffa33a"))
			block(bloom+UP*.057*k,Vector3(.071,.033,.071)*k,Color("f9bb47"))
