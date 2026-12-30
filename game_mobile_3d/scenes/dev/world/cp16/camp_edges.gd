extends "site_edges.gd"
## Hemlock's three west- and south-facing porches. Use the existing plot
## transform, not the pre-compact camp coordinates. +Z faces the approach.
var variant:=1

func bind(w) -> void:
	clear()
	if variant not in [1,2,3] or not w.compact or w.mode!="World":return
	var plan=w.street.plan
	_yards=Node3D.new()
	_yards.name="CP16CampEdges"
	_yards.hide()
	plan.add_child(_yards)
	for id in ["Camp-A","Camp-L","Camp-S"]:
		var home=plan.settlement.at.get(id)
		if not home:continue
		_site=Node3D.new()
		_site.name=id
		_site.transform=home.transform
		_site.position.y=w.valley.ground(home.position.x,home.position.z)
		_yards.add_child(_site)
		_sun_source=home.mat
		rng.seed=hash(id)
		base=Transform3D.IDENTITY
		offset=Vector2.ZERO
		batch=Batch.new()
		cards=Batch.new()
		match id:
			"Camp-A":_juniper()
			"Camp-L":_laurel()
			"Camp-S":_sycamore()
		_bake(plan)
	_site=null
	batch=null
	cards=null

# Stock dimensions are mill-block texels. One chamfer batch, one contact
# volume and one simple blocker per station, independent of its clothing.
func _piece(k:Kit,x:float,y:float,z:float,w:float,h:float,d:float,tone:String,kind:=Kit.WOOD) -> void:
	k.box(x*PX,y*PX,z*PX,w*PX,h*PX,d*PX,tone,kind,.009)

func _station(x:float,z:float,width:float,height:float,depth:float) -> Kit:
	var k:=_new_stock(x*PX,z*PX)
	k.hit(0,height*.5*PX,0,width*PX,height*PX,depth*PX)
	# The gravel occupies |X| < 1 m. Let the tread wear out on the grass
	# before reaching that print. Feet rest on the lawn, not the 6 cm slab.
	var front:=(z+depth*.5+5.)*PX
	var size:=1. if variant<3 else 1.39 if _site.name=="Camp-A" else .84 if _site.name=="Camp-L" else 1.14
	_wear(x*PX,front,width*.054*size,.68*size,true)
	var n:=ceili((x*PX-1.38)/.29)
	for j in n:
		if (j==2 or j==n-3) and (variant<3 or _site.name!="Camp-A"):continue
		var t:=j/float(n)
		var u:=lerpf(1.38,x*PX,t)
		var v:=front+.22*sin(t*PI)
		if variant==3:
			if _site.name=="Camp-A":
				v-=.74*(1.-t)
				_mark(u,v+.25,.35,.39,"9f8755" if j%3==0 else "8f814c")
			elif _site.name=="Camp-S":v-=1.04*(1.-t)
			else:v+=.43*(1.-t)
		_mark(u,v,.32,.23,"938451" if j%3 else "80783f")
		if j%2:_mark(u-.06,v+.18,.17,.11,"878044")
	return k

func _foot(k:Kit,x:float,z:float,w:float,d:float) -> void:
	var p:=k.position+k.frame*Vector3(x*PX,0,z*PX)
	_mark(p.x,p.z,w*PX+.18,d*PX+.15,"685b3a")

# A few fixed root groups follow the shaded side of a footing or an
# outlet. Only individual leaf shapes and the turf print vary by parcel.
func _bank(x:float,z:float,across:=false) -> void:
	for root:Vector3 in [Vector3(-.37,.07,.74),Vector3(-.09,-.05,1.16),Vector3(.23,.11,.99),Vector3(.51,-.03,.6)]:
		var u:=x+(root.y if across else root.x)
		var v:=z+(root.x if across else root.y)
		_mark(u,v,.41,.34,"607639")
		base=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*root.z),Vector3(u,.004,v))
		for s:Vector3 in [X,Z,-X,-Z]:
			_card(Vector3.ZERO,s,rng.randf_range(.46,1.03),4 if s.z!=0. else 0,"7c9b41" if s.z!=0. else "55804a")
	base=Transform3D.IDENTITY
	_grass(x+(.11 if across else -.69),z+(-.64 if across else .17))
	_grass(x+(-.09 if across else .81),z+(.82 if across else .08))

func _outlets(x:float,z:float) -> void:
	for s:float in [-1.,1.]:
		var width:=.61
		var runoff:=1.03
		if variant==3:
			var tall:=(s<0.)==(_site.name=="Camp-A")
			runoff=1.48 if tall else .92
			width=.54 if tall else .78
			if tall:
				_mark(s*(x+.29),z-.80,.31,.49,"73603a")
				_grass(s*(x+.36),z-1.1)
		_wear(s*x,z+.175-runoff*.5,width,runoff,true)
		for g:Vector2 in [Vector2(.06,.03),Vector2(-.04,-.18),Vector2(.14,-.34),Vector2(-.17,-.46)]:
			_mark(s*(x+g.x),z+g.y,.24,.17,"776d55" if g.y<-.27 else "716042")
		_bank(s*(x+.79),z-.31,true)

func _landing(half:float,z:float) -> void:
	for s:float in [-1.,1.]:
		_mark(half*s,z+.11,.45,.19,"756a41")
		_mark(1.21*s,z+.13,.36,.23,"948253")
		_mark(1.14*s,z+.38,.18,.15,"887646")
		_grass(s*(half+.32),z+.24)

# A place to sit while the infirmary is occupied. Keep the litter at
# the right porch post and the story-period supply box on the left free.
func _juniper() -> void:
	_landing(2.08,4.93)
	_outlets(4.06,-4.28)
	_bank(-3.52,4.09)
	_bank(5.06,-1.27,true)
	_bank(5.18,2.41,true)
	if variant>=2:_bank(3.62,4.11)
	var k:=_station(76.,73.,36.,17.,12.) if variant==1 else _station(71.,103. if variant==3 else 116.,36.,17.,12.)
	for s:float in [-1.,1.]:
		var u:=14.*s
		_foot(k,u,0.,3.,11.)
		_piece(k,u,1.,0,3,2,11,"4f5849")
		_piece(k,u,4.,0,2,4,9,"356352")
		_piece(k,u,6.5,0,2,1,11,"604835")
		_piece(k,u,12,-5,2,10,2,"356352")
		if variant>=2:
			_piece(k,u,9.5,3,1.5,3,1.5,"446452")
			_piece(k,u,11.5,0,2.3,1,9,"bd8b54")
	for j in 3:
		_piece(k,0,7.5,-2.+3.2*j,36,1,3.1,"b08051" if j!=1 else "c39461")
	for j in 2:
		_piece(k,0,12.+3.3*j,-3.5,36,3,1,"40715e" if j else "356454")
	if variant>=2:
		# A waiting hiker's canvas bag and carry loop, well below the sign.
		_piece(k,8,11,1,8,6,5,"b76b37",Kit.CLOTH)
		_piece(k,8,10.5,4,6,3,1,"cf8e42",Kit.CLOTH)
		for u:float in [6.,10.]:_piece(k,u,14.5,1,1,1,1,"65482e",Kit.CLOTH)
		_piece(k,8,15.5,1,5,1,1,"65482e",Kit.CLOTH)

# Laurel already has a boot stand on deck. Raised sleepers keep the trail
# trunks dry; in the second study a towel rail replaces the second trunk.
func _laurel() -> void:
	_landing(3.89,6.24)
	_outlets(4.91,-4.55)
	_bank(-3.01,6.75)
	_bank(5.09,4.78,true)
	_bank(6.23,-1.74,true)
	_bank(6.34,1.73,true)
	var k:=_station(82.,142.,40.,24. if variant>=2 else 12.,14.)
	for s:float in [-1.,1.]:
		_foot(k,s*17.,0,3,14)
		_piece(k,s*17.,1,0,3,2,14,"76523a")
		_piece(k,0,2.5,s*3.,40,1,5.7,"ad7d4e")
	_trunk(k,-8.,"556d58")
	if variant==1:
		_trunk(k,9.,"935437")
		return
	for s:float in [-1.,1.]:
		_piece(k,s*18.,12.5,0,2,21,2,"895c38")
		_piece(k,s*18.,22.5,0,2.2,1,2.2,"51635e",Kit.METAL)
	_piece(k,0,22,0,34,2,1.5,"c49a66")
	_towel(k,-8.,11.,10.,"b95d3c")
	_towel(k,6.,12.,15.,"447882")

func _trunk(k:Kit,x:float,tint:String) -> void:
	_piece(k,x,6.5,0,15,7,10,tint,Kit.METAL)
	_piece(k,x,11,0,15.5,2,10.4,tint,Kit.METAL)
	for dx:float in [-5.,5.]:
		_piece(k,x+dx,7.6,0,1,9.2,10.6,"513e33",Kit.CLOTH)
		_piece(k,x+dx,9.5,5.5,1.3,1.5,.5,"d2b06e",Kit.METAL)
	_piece(k,x,7.,5.5,4,1,1,"b9b7a4",Kit.METAL)

func _towel(k:Kit,x:float,w:float,drop:float,tint:String) -> void:
	_piece(k,x,23.5,0,w,1,3.5,tint,Kit.CLOTH)
	_piece(k,x,23.-drop*.5,1.25,w,drop,1,tint,Kit.CLOTH)
	_piece(k,x,24.-drop*.5,-1.25,w,drop-2.,1,tint,Kit.CLOTH)
	_piece(k,x,24.5-drop,1.25,w+.06,1.3,1.12,"f4dfad",Kit.CLOTH)

# Camp paddles drying on the woodcraft side of Sycamore. Avoid the west
# approach trail, the open middle of both side rails, and the sign bay.
func _sycamore() -> void:
	_landing(1.84,4.23)
	_bank(-4.33,4.77)
	_bank(6.84,-2.63,true)
	_bank(6.87,3.28,true)
	if variant>=2:_bank(4.91,4.91)
	var k:=_station(74.,86.,32.,29.,12.) if variant==1 else _station(84.,112. if variant==3 else 125.,48.,29.,12.)
	if variant>=2:k.at(-8.*PX,0,0)
	for s:float in [-1.,1.]:
		_foot(k,s*13.,0,3,12)
		_piece(k,s*13.,1,0,3,2,12,"785439")
		_piece(k,s*13.,11.,-1.5,2,18,2,"3f6556")
		_piece(k,s*13.,18.,0,2,1,1,"406558")
		_piece(k,s*13.,20.5,-1.5,2,1,2,"b98d5c",Kit.END)
	_piece(k,0,2.5,0,32,1,8,"a26e42")
	_piece(k,0,18.,-1.5,24,2,2,"bd8e53")
	_piece(k,0,4.,3.5,32,2,1,"775337")
	_piece(k,0,18.,1,28,1,1,"406558")
	for j in 3:
		var u:=(j-1.)*7.
		var h:=27.+j
		var paint:String=["b95134","e3a038","397363"][j]
		_piece(k,u,3.5,0,3,1,1,paint)
		_piece(k,u,7.5,0,4,7,1,paint)
		_piece(k,u,11.5,0,3,1,1,"ead6a4")
		_piece(k,u,(h+11.)*.5,0,1,h-13.,1,"c49058")
		_piece(k,u,h-.5,0,3,1,1,paint)
	if variant>=2:
		# Two folded flotation vests in a low open crate on the same skid.
		k.at(16.*PX,0,0)
		_foot(k,0,0,15,12)
		_piece(k,0,3.,0,15,6,12,"865438")
		_piece(k,0,6.5,0,16,1,12,"bc905e")
		for j in 2:
			var h:=8.5+j*3.
			_piece(k,0,h,0,13,3,10,"b7522d" if j==0 else "df813e",Kit.CLOTH)
			for u:float in [-4.,4.]:_piece(k,u,h,0,1.4,3.1,10.3,"e7dbb9",Kit.CLOTH)
