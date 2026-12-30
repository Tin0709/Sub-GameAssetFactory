extends "site_edges.gd"
## Farm-G hardening-off station. The compact bench faces the lawn. In the
## working yard its long edge faces the cart lane, with compost behind it.
var variant:=1

func bind(w) -> void:
	clear()
	if variant not in [1,2,3,4] or not w.compact or w.mode!="World":return
	var plan=w.street.plan
	var home=plan.settlement.at.get("Farm-G")
	if not home:return
	_yards=Node3D.new()
	_yards.name="CP16GreenhouseYard"
	_yards.hide()
	plan.add_child(_yards)
	_site=Node3D.new()
	_site.name="Farm-G"
	_site.transform=home.transform
	# The glasshouse slab is raised 60 mm above its level grass plot.
	_site.position.y=w.valley.ground(home.position.x,home.position.z)
	_yards.add_child(_site)
	_sun_source=home.mat
	rng.seed=hash("Farm-G")
	base=Transform3D.IDENTITY
	offset=Vector2.ZERO
	batch=Batch.new()
	cards=Batch.new()
	var full:=variant>=2
	var k:=_new_stock(-61.*PX,116.*PX,0.,6 if variant==4 else 5) if full else _new_stock(-68.*PX,106.*PX)
	if variant>=3:
		# Keep all three pieces in one joint field.
		# Shift the sampling origin before the first joint is stamped.
		k.joint_origin=Vector3(5.14 if variant==4 else 4.49,1.,1.5)
		k.mat.set_shader_parameter("contact_origin",k.joint_origin)
	if full:k.at(0,0,0,90.)
	_soil(k,full)
	_bench(k)
	if full:_compost(k)
	if variant>=3:_cold_frame(k)
	_bake(plan)
	_site=null
	batch=null
	cards=null

# All coordinates here are in bench texels. Keep the bench and bin in
# a single kit, so they share the same small contact field and shadow batch.
func _yard_point(k:Kit,x:float,y:float,z:float) -> Vector3:
	return k.position+k.frame*(Vector3(x,y,z)*PX)

func _bench(k:Kit) -> void:
	k.hit(0,8.*PX,0,36.*PX,16.*PX,14.*PX)
	for s:float in [-1.,1.]:
		for end:float in [-1.,1.]:
			k.box(end*15.*PX,7.5*PX,s*5.*PX,2.*PX,15.*PX,2.*PX,"547467",Kit.WOOD,.008)
			var foot:=_yard_point(k,end*15.,0,s*5.)
			_mark(foot.x,foot.z,.29,.25,"665739")
		k.box(0,14.*PX,s*6.5*PX,33.*PX,2.*PX,PX,"406759",Kit.WOOD,.008)
		k.box(s*15.*PX,3.*PX,0,2.*PX,2.*PX,8.*PX,"75553c",Kit.WOOD,.008)
		k.box(0,4.5*PX,s*1.9*PX,33.*PX,PX,3.6*PX,"866344",Kit.WOOD,.008)
	for i in 4:
		var z:=(i-1.5)*3.5*PX
		var tone:String=["a07954","b78c5e","a97f54","ba9364"][i]
		k.box(0,15.5*PX,z,35.6*PX,PX,3.34*PX,tone,Kit.WOOD,.008)
		for s:float in [-1.,1.]:
			k.box(s*17.9*PX,15.5*PX,z,.2*PX,PX,3.25*PX,"8e6844",Kit.END,.003)
	# Two nests of used clay pots on the lower shelf.
	for i in 2:
		var x:=(i*7.-8.)*PX
		k.box(x,7.*PX,0,4.*PX,4.*PX,4.*PX,"aa573b",Kit.CHINA,.014)
		for j in (3-i):
			k.box(x,(9.+j)*PX,0,5.*PX,PX,5.*PX,"cb784c" if j%2==0 else "b46245",Kit.CHINA,.008)
		k.box(x,(11.5-i)*PX,0,4.*PX,.15*PX,4.*PX,"673a2b",Kit.CHINA)
	# Starts waiting to be potted up. Leave an empty plug by the label.
	k.box(-7.*PX,17.*PX,0,16.*PX,2.*PX,10.*PX,"375650",Kit.PLASTIC,.012)
	k.box(-7.*PX,18.*PX,0,15.*PX,.5*PX,9.*PX,"54392b",Kit.TAR)
	for i in 3:
		for s:float in [-1.,1.]:
			if i==2 and s<0.:continue
			var x:=-12.+5.*i
			k.box(x*PX,18.75*PX,s*2.*PX,PX,1.25*PX,PX,"79923a",Kit.CLOTH)
			_sprout(_yard_point(k,x,18.85,s*2.),false)
	k.box(-2.*PX,20.5*PX,-3.*PX,2.*PX,5.*PX,.5*PX,"ebe4bb",Kit.PLASTIC,.005)
	k.box(-2.*PX,22.*PX,-3.*PX,2.04*PX,PX,.55*PX,"df8d41",Kit.PLASTIC)
	# A trowel lies in the clear strip between the tray and the mother plant.
	k.box(4.*PX,16.3*PX,-2.*PX,2.5*PX,.6*PX,4.*PX,"82918a",Kit.METAL,.009)
	k.box(4.*PX,16.5*PX,2.*PX,PX,PX,4.*PX,"bd6437",Kit.WOOD,.01)
	k.box(12.*PX,18.5*PX,-PX,6.*PX,5.*PX,6.*PX,"b85c40",Kit.CHINA,.018)
	k.box(12.*PX,21.5*PX,-PX,7.*PX,PX,7.*PX,"d87c4c",Kit.CHINA,.009)
	k.box(12.*PX,22.*PX,-PX,6.*PX,.5*PX,6.*PX,"583e2c",Kit.TAR)
	k.box(12.*PX,24.*PX,-PX,PX,4.*PX,PX,"588042",Kit.CLOTH)
	_sprout(_yard_point(k,12.,22.6,-1.),true)
	_sprout(_yard_point(k,12.,25.6,-1.),false)

func _sprout(root:Vector3,mature:bool,scale:=1.) -> void:
	base=Transform3D(Basis.IDENTITY,root)
	for dir:Vector3 in [X,-Z,-X,Z]:
		var tone:String=["6fa344","8eaf39","4f853e","a5c44f"][rng.randi_range(0,3)]
		_card(Vector3.ZERO,dir,rng.randf_range(.55,1.19)*scale,4 if mature else 7,tone,.18)
	base=Transform3D.IDENTITY

func _compost(k:Kit) -> void:
	k.at(-18.*PX,0,-8.*PX)
	k.hit(0,6.*PX,0,18.*PX,12.*PX,18.*PX)
	_mark(k.position.x-18.*PX,k.position.z-8.*PX,1.22,1.18,"675b3a")
	for s:float in [-1.,1.]:
		for end:float in [-1.,1.]:
			k.box(s*7.*PX,6.*PX,end*7.*PX,2.*PX,12.*PX,2.*PX,"647664",Kit.WOOD,.008)
		for j in 3:
			var h:=(2.+j*4.)*PX
			k.box(s*8.5*PX,h,0,PX,3.8*PX,16.*PX,"997749",Kit.WOOD,.007)
			k.box(0,h,s*8.5*PX,18.*PX,3.8*PX,PX,"926945" if j%2 else "b0895a",Kit.WOOD,.007)
	# Damp mix under a slatted half-cover, with a few loose clods.
	k.box(0,4.5*PX,0,16.*PX,9.*PX,16.*PX,"554030",Kit.TAR)
	k.box(-2.*PX,9.5*PX,2.*PX,8.*PX,PX,7.*PX,"664935",Kit.TAR)
	k.box(4.*PX,9.5*PX,4.*PX,2.*PX,PX,3.*PX,"805539",Kit.TAR)
	for j in 2:
		k.box(0,12.5*PX,(-7.+4.*j)*PX,18.*PX,PX,3.8*PX,"9c825e",Kit.WOOD,.008)
	for s:float in [-1.,1.]:
		k.box(s*6.*PX,13.25*PX,-5.*PX,PX,.5*PX,8.*PX,"50625b",Kit.METAL,.006)

# Field side, leaving a 31-texel working aisle beside the compost box.
# The shaded end is low; older starts are uncovered at the sunny end.
func _cold_frame(k:Kit) -> void:
	k.at((-76. if variant==4 else -68.)*PX,0,24.*PX)
	k.hit(0,3.*PX,0,20.*PX,6.*PX,60.*PX)
	k.box(0,2.*PX,0,18.*PX,4.*PX,58.*PX,"624636",Kit.TAR)
	for s:float in [-1.,1.]:
		k.box(s*9.5*PX,1.5*PX,0,PX,3.*PX,58.*PX,"795640",Kit.WOOD,.008)
		k.box(s*9.5*PX,4.5*PX,0,PX,3.*PX,58.*PX,"af885d",Kit.WOOD,.008)
		k.box(0,3.*PX,s*29.5*PX,20.*PX,6.*PX,PX,"996e48",Kit.WOOD,.008)
		for end:float in [-1.,1.]:
			k.box(s*8.*PX,5.25*PX,end*28.*PX,2.*PX,2.5*PX,2.*PX,"765537",Kit.END,.007)
	# A removable lath shade rests on both side boards. Leave a little of
	# the seed bed visible through its slats, without a glass draw layer.
	for s:float in [-1.,1.]:
		k.box(s*9.*PX,6.5*PX,-21.*PX,2.*PX,PX,14.*PX,"527269",Kit.WOOD,.006)
	for j in 5:
		k.box(0,7.5*PX,(-27.+j*3.)*PX,20.*PX,PX,1.8*PX,"cba472" if j%2 else "b88e59",Kit.WOOD,.006)
	_flat(k,-5.,false)
	_flat(k,16.,true)
	_frame_soil(_yard_point(k,0,0,0))

func _flat(k:Kit,z:float,grown:bool) -> void:
	var length:=20. if grown else 16.
	k.box(0,5.*PX,z*PX,16.*PX,2.*PX,length*PX,"4b6257" if grown else "404e48",Kit.PLASTIC,.009)
	k.box(0,6.*PX,z*PX,14.*PX,.5*PX,(length-2.)*PX,"493529",Kit.TAR)
	for row in (2 if grown else 3):
		for s:float in [-1.,1.]:
			if not grown and row==0 and s>0.:continue
			var x:=s*(4. if grown else 3.)
			var u:=z+(row-.5)*9. if grown else z+(row-1.)*5.
			var h:=rng.randf_range(1.5,2.6) if grown else 1.
			k.box(x*PX,(6.2+h*.5)*PX,u*PX,PX,h*PX,PX,"6d923b",Kit.CLOTH)
			_sprout(_yard_point(k,x,6.1+h,u),grown,.72 if variant==4 else 1.)
	if not grown:
		k.box(4.*PX,8.5*PX,(z-5.)*PX,2.*PX,5.*PX,.5*PX,"ecdba7",Kit.PLASTIC,.005)

func _frame_soil(at:Vector3) -> void:
	# A packed patch at the lifting edge thins into scuffs around the end
	# of the bench. Keep bare earth away from the gravel and the doorway.
	_wear(at.x+1.01,at.z-.18,.92,2.58,true)
	_wear(at.x+.49,at.z+1.39,1.28,1.01,true)
	for j in 16:
		var t:=j/15.
		var x:=lerpf(-2.58,at.x+1.,t)
		var z:=7.28+.73*sin(t*PI)+rng.randf_range(-.09,.09)
		_mark(x,z,.33,.32,"8a7846" if j%3 else "968252")
		if j%3!=1:_mark(x-.09,z+.2,.24,.18,"7d793a")
	_mark(at.x,at.z,1.28,3.46,"66573c")
	for j in 15:
		var z:=at.z+(j-7.)*.221
		var s:float=-1. if j%3==0 else 1.
		_mark(at.x+s*.65,z,rng.randf_range(.14,.32),.2,"906945" if j%3 else "717137")
	for p:Vector2 in [Vector2(-.78,-1.53),Vector2(-.86,-1.23),Vector2(-.72,.21),
			Vector2(-.8,1.24),Vector2(-.61,1.78),Vector2(.33,1.86)]:
		_grass(at.x+p.x,at.z+p.y)
	_fronds(at.x-.97,at.z+.88,.42)
	_fronds(at.x-.75,at.z-1.94,.37)

func _soil(k:Kit,full:bool) -> void:
	# Worn arc from the edge of the existing two-metre path to the standing
	# side of the bench. The far corners remain grassy and catch volunteers.
	var stance:=_yard_point(k,0,0,14.)
	_wear(stance.x,stance.z,.93 if full else 2.05,1.89 if full else .89,true)
	_wear(k.position.x,k.position.z,1.16 if full else 2.14,2.13 if full else 1.06,true)
	for j in 8:
		var t:=j/8.
		var x:=lerpf(-1.36,stance.x,t)
		var z:=lerpf(7.31,stance.z,t)+.12*sin(t*PI)
		_mark(x,z,.37,.29,"908149" if j%3 else "9c8955")
		_mark(x-.06,z+(.19 if j%2 else -.23),.19,.12,"77823b")
	for j in 11:
		var p:=_yard_point(k,rng.randf_range(-15.,15.),0,rng.randf_range(6.,12.))
		_mark(p.x,p.z,.13,.12,"765431" if j%2 else "82673e")
	for pt:Vector3 in [Vector3(-4.33,4.65,.48),Vector3(-5.41,5.54,.45),Vector3(4.34,4.86,.57)]:
		_fronds(pt.x,pt.y,pt.z)
	for pt:Vector2 in [Vector2(-4.1,3.75),Vector2(-4.26,4.04),Vector2(-5.15,6.07),
			Vector2(-5.39,6.24),Vector2(-3.59,5.42),Vector2(3.83,5.43),Vector2(3.35,5.55)]:
		_grass(pt.x,pt.y)
	if full:
		_fronds(-4.38,6.98,.56)
		_fronds(-4.16,2.19,.44)
		_grass(-3.92,7.55)
		_grass(-4.82,6.84)
