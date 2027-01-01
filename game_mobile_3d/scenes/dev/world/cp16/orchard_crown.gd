extends "../canopy.gd"
## Two cultivated profiles beside the existing round tree. The same post,
## buttresses, grain, fruit tags and canopy shader are used at both LODs.
const SPURS := [
	# A mature tree pruned open across its short axis.
	[Vector3(1.51,2.92,.14),Vector3(1.02,3.19,-.27),Vector3(1.44,3.07,.04),Vector3(.87,2.91,.23)],
	# A younger leader, bearing most heavily on a single south branch.
	[Vector3(1.13,3.08,-.12),Vector3(1.38,2.90,.24),Vector3(.98,3.27,.16),Vector3(1.06,3.18,-.18)]]
const AXES := [Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD]
var profile: int

func fruit_tree(id: int) -> void:
	var pear := id==9
	var upright := profile==1
	var leaves := Color("568147" if upright else "759543") if pear else Color("52863b" if upright else "74913c")
	var fruit := Color("ef9b46" if pear else "cf4225")
	# Match the original collar and collision box. Lift new leaves away
	# from the picking aisle, even on the shortest apple rootstock.
	g.timber(0,1.26,0,.493,2.86,.492,bark)
	g.timber(0,3.05,0,1.75,1.78,1.75,leaves.darkened(.2))
	if upright:
		g.timber(-.25,4.14,.125,1.42 if pear else 1.65,1.59,1.34,leaves)
	else:
		g.timber(.44,3.82,-.2,1.91,.99,1.51,leaves.darkened(.05))
	for i in 4:
		var spec: Vector3 = SPURS[profile][i]
		var out: Vector3 = AXES[i]
		var arm := out*.51
		g.timber(arm.x,1.79,arm.z,.24+absf(out.x),.28,.24+absf(out.z),bark)
		g.timber(arm.x*1.88,2.14,arm.z*1.88,.25,.93,.25,bark.darkened(.07))
		var pos := _pos(i)
		var size := _size(i)
		g.timber(pos.x,pos.y,pos.z,size.x,size.y,size.z,leaves.darkened(.20-.044*i))
		var tip: Vector3 = pos-out*.27+AXES[(i+1)%4]*(.36 if spec.z>=0. else -.32)
		tip.y += .82 if upright else .61
		g.timber(tip.x,tip.y,tip.z,1.18+(i%2)*.24,.96 if upright else .80,1.26,leaves)
	core = 19
	for i in 4:
		var out: Vector3 = AXES[i]
		var across: Vector3 = AXES[(i+1)%4]
		var pos := _pos(i)
		var half := _size(i)*.5
		# Fruit sits directly on the lowest spray. Unequal loads leave
		# one of the four sides almost clear after the first picking.
		var count := 1 + (i+profile+id)%3
		for j in count:
			var p := pos + across*(j*.36-.18*(count-1))
			if j==1 or (count==1 and i%2==0):
				p += out*.34-Vector3.UP*(half.y+.01)
			else:
				p += out*absf(out.dot(half))+Vector3.UP*(-.37+.13*j)
			g.timber(p.x,p.y,p.z,.176,.232 if pear else .187,.179,fruit.darkened(.053*((i+j)%3)))
		for side in [-1,1]:
			var anchor: Vector3 = pos+out*.35+across*(.45*side)
			Ecology.frond(g.batch,anchor,(i-1)*PI*.5+.38*side,.96,.84,leaves.lightened(.064))

func _pos(i: int) -> Vector3:
	var v: Vector3 = SPURS[profile][i]
	return AXES[i]*v.x+Vector3.UP*v.y+AXES[(i+1)%4]*v.z

func _size(i: int) -> Vector3:
	var long_side := profile==0 and i%2==0
	var w := 1.79 if long_side else 1.55
	var d := 1.62 if long_side else 1.39
	return Vector3(w,1.31,d) if i%2==0 else Vector3(d,1.31,w)
