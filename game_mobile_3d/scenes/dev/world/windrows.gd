extends RefCounted
## The two lines of shade trees left in the pasture when the road
## was straightened. Preserve clear access to Farm Lane and the hay yard.
var roots:Array[Vector3]=[]
var mode=OS.get_cmdline_user_args()
func place(plan,x,z,h,spread):
	var land=plan.terrain
	var key=Vector2i(floori(x),floori(z))
	# An old decorative double trunk, a pair by the north fence and
	# the eastern alley for the truck. Keep the survey seed elsewhere.
	var move={Vector2i(118,-58):Vector2(113.6,-55.4),
		Vector2i(130,41):Vector2(130.2,40.8),Vector2i(208,55):Vector2(206.8,52.1)}
	var spot=move.get(key,Vector2(x,z))
	if key==Vector2i(157,-54) and h<7.:spot=Vector2(143.6,-53.2)
	var at=Vector3(spot.x,land.ground(spot.x,spot.y),spot.y)
	var type=2
	if "oak_row" not in mode:
		if key.x in [136,176,118]:type=4
		elif key.x in [112,196,154]:type=3
		elif key.x==173:type=5
	roots.append(at)
	land.flora.street_tree(at,h,spread,false,type)
	plan.wall(at.x,at.y+2.,at.z,.52,4.,.52)

func finish(land):
	land.flora.borders.windbreak=roots
	if "trim_row" in mode:return
	if "clipped_row" not in mode:
		# Store this once in the same lawn fringe byte as every other
		# hedgerow. Keep the verge on the far side of the mown apron.
		var density_key=1. if "wild_row" in mode else 0. if "sparse_row" in mode else .49
		for z in range(-62,58):
			if z> -47 and z<32:continue
			for x in range(107,216):
				var i=land.index(x,z)*3
				if land.land[i]!=13:continue
				var edge=absf(z-.5)-(.83*cos(x*.56)+1.63*cos(x*.21)+1.82*sin(x*.112))
				var weight=smoothstep(48.,55.,edge) if z<0 else smoothstep(41.-6.*density_key,53.,edge)
				if z>0:weight*=smoothstep(4.24,8.7,absf(x+.5-119.))
				if z<0:weight*=1.-smoothstep(168.,176.,x)
				weight*=smoothstep(107.,114.,x)*(1.-smoothstep(208.,216.,x))
				var island=sin(.34*x+.22*z)*.26+.16*cos(.52*z-.16*x)
				var density=clampf(.67+.31*density_key+island,.14,1.)
				land.land[i+2]=maxi(land.land[i+2],roundi(255.*weight*density))
	var groups=land.flora.borders.cells
	var count=0
	for root in roots:
		var rng=RandomNumberGenerator.new()
		rng.seed=hash(Vector2i(root.x*8,root.z*8))
		var angle=rng.randf()*TAU
		var length=rng.randi_range(8,18)
		for i in length:
			var turn=angle+float(i)/length*3.+rng.randf_range(-.16,.16)
			var reach=rng.randf_range(.66,1.82)
			var pt=root+Vector3(cos(turn),0.,sin(turn))*reach
			if land.kind(pt.x,pt.z)!=13 or land.ground(pt.x,pt.z)!=root.y:continue
			if absf(pt.x-119.)<4.7 and pt.z>0.:continue
			var cell=Vector2i(floori(pt.x*.02),floori(pt.z*.02))*50
			if not groups.has(cell):groups[cell]=[]
			# Keep one patch of flowers on the lane side, without splitting
			# every grass cell into tiny separate draws.
			var role=-1
			if cell==Vector2i(150,0) and i==5 and length>12:role=-2
			if cell==Vector2i(100,0) and i in [2,3,4]:role=1
			var size=rng.randf_range(.59,1.15) if role<0 else rng.randf_range(.35,.47)
			groups[cell].append([pt,role,size,rng.randf()*TAU])
			count+=1
	print("Windbreak ",roots.size()," plants ",count)
