extends "yard_plot.gd"
## Elm. The first eight front lawns are only a few steps deep. Access
## to the rear strip is from the alley for some families, not all.
func layout():
	match address:
		"Elm-0":_ellis()
		"Elm-1":_wells()
		"Elm-2":_pearce()
		"Elm-3":_sloan()
		"Elm-4":_gibson()
		"Elm-5":_mann()
		"Elm-6":_webb()
		"Elm-7":_boyd()
		"Elm-8":_reeves()
		"Elm-9":_kerr()
		_:assert(false,"Unknown Elm lot")

func _ellis():
	# The block's dead end. A pair of child-sized red and blue picnic
	# benches faces the swing. No gate directly into the turning area.
	_front(1.71,"b77b56")
	_parking(-8.57,1.42,3.64,"a19480","69817d",6.68,true)
	_link(9.04,-6.71,-1.06,1.11)
	_post(-6.,11.47,"974e35")
	_box(-3.71,10.9,3.62,R)
	_spire(2.31,8.86,1.65)
	_tree(9.4,8.27,6.44)
	_border(5.37,11.19,5.03,W)
	_rail(2.79,9.66,10.59)
	_link(9.79,.79,7.97,.86)
	_path(7.57,-9.83,9.32,1.)
	_link(-10.31,5.42,8.01,.9)
	p.patch(2.74,-9.31,4.45,4.19,"b29972",.017)
	_fence_x(10.15,-11.53,10.61)
	_rail(-9.21,10.06,-11.64)
	_tree(-7.73,-6.84,7.03)
	_drift(-7.2,-8.43,R)
	_pavers(-3.72,-9.26,3.55,2.83,"b19778")
	_children(-3.72,-9.21)
	_fence_x(-9.36,-11.53,-.84)
	_pot(-4.97,-6.16,Y)

func _children(x,z):
	p.wall(x,.31,z,1.61,.62,1.62)
	for side in [-1,1]:
		p.box(x+side*.58,.27,z,.114,.54,1.44,"95603a")
		p.box(x,.345,z+side*.66,1.71,.086,.29,"498385" if side==1 else "be543b")
	for i in 4:p.box(x,.592,z+(i-1.5)*.202,1.79,.092,.19,"c3894e")
	for j in 3:
		p.box(x+(j-1)*.36,.729,z+.062*j,.154,.183,.151,["bf473e","ebbc68","466375"][j])

func _wells():
	# A mending household. Airing linen hangs over a clean side of the
	# lawn. Keep the ironing station tucked under the back eave.
	_front(1.78,"b47a58")
	_parking(8.87,11.08,3.54,"aea391")
	_plant("Elm-1")
	_post(5.84,11.33,"384e50")
	_link(9.91,1.04,7.02,1.03)
	_tree(5.63,8.66,5.66)
	_pot(3.62,11.26,C)
	_path(-8.6,-9.51,10.38,.97)
	_link(-10.02,-9.06,4.94,.91)
	_fence_x(-9.97,-7.06,10.51,true)
	_hedge(-6.59,-10.87,5.22,.69,"")
	_rail(1.81,9.91,-11.09)
	_spire(5.62,-8.12,1.77)
	_tree(8.6,-7.68,6.85)
	_box(7.75,-10.13,3.28,V)
	_pavers(3.23,-6.99,3.64,3.42,"c2b59f")
	_bench(4.61,-7.06,-1)
	_ironing(2.57,-6.16)
	_hedge(-6.11,-7.03,2.07,.64,W)

func _ironing(x,z):
	p.wall(x,.53,z,1.74,1.06,.59)
	for side in [-1,1]:
		p.box(x+side*.59,.426,z,.071,.85,.086,"627978")
		p.box(x+side*.59,.059,z,.091,.099,.79,"5c6359")
	p.box(x,.905,z,1.76,.128,.603,"87aaa5")
	p.box(x-.42,.985,z,.61,.052,.694,"f8efcf")
	p.box(x-.42,.721,z-.329,.61,.493,.051,"dcc599")
	p.box(x+.461,1.034,z,.389,.131,.232,"435559")
	p.box(x+.526,1.126,z,.212,.057,.079,"ebe2cd")

func _pearce():
	# Woodshed and splitting block with a covered stack facing the alley.
	_parking(7.94,1.64,3.58,"95806d")
	_front(1.68)
	_link(9.13,.73,6.12,1.08)
	_post(5.56,11.26,"475d67")
	_nest(-3.03,9.03)
	_bush(2.15,8.82,W,.89)
	_drift(-5.32,9.93,V)
	_hedge(-4.73,11.54,6.16,.71)
	_tree(-8.57,5.08,6.14)
	_bush(-8.54,7.11,W,1.26)
	_path(9.4,-9.45,1.59,1.01,"a39076")
	_link(-10.04,1.51,9.92,1.13)
	_pavers(-2.62,-9.11,3.51,3.34,"ae9474")
	_tree(-6.55,-7.21,6.92)
	_border(-6.32,-8.64,2.77,V)
	_rail(-9.51,.54,-11.44)
	_rail(3.48,8.19,-11.39)
	_hedge(-8.98,-3.63,8.25,1.22,"",true)
	_pavers(6.21,-7.48,4.82,3.49,"a18563")
	_split(5.42,-7.69)
	for j in 3:
		for i in 4-j:
			p.box(7.55,.139+.262*j,-7.99+.285*(i+.5*j),1.32,.252,.271,"6b4329")
			p.box(6.887,.139+.262*j,-7.99+.285*(i+.5*j),.016,.193,.192,"db9a5e")

func _split(x,z):
	p.wall(x,.391,z,.88,.78,.83)
	p.box(x,.391,z,.86,.76,.82,"724428")
	p.box(x,.775,z,.74,.029,.68,"cb975f")
	p.box(x,.947,z,.126,.34,.41,"485354")
	p.box(x,1.065,z+.428,.092,.096,1.246,"b7864d")
	p.box(x,1.065,z+.962,.112,.112,.23,"804231")
	p.box(x+.53,.12,z+.51,.168,.234,.71,"c99b66")

func _sloan():
	# A break in the front fence makes a small paved visiting court.
	_front(1.77)
	_parking(8.66,-1.91,3.67,"ada18c")
	_post(5.97,11.34,"344d5a")
	_plant("Elm-3")
	_bench(-4.61,7.34)
	_link(8.94,-8.94,-.78,1.16)
	_link(10.5,1.08,6.78,.87)
	_path(-8.39,-10.41,8.33,1.06)
	_fence_x(-9.74,-7.32,10.87,true)
	_bush(-8.86,9.76,W,1.15)
	_tree(4.94,7.49,6.15)
	_nest(-5.9,-7.78)
	_hedge(-3.94,-9.32,4.61,.81,Y)
	_link(-10.98,-8.91,.13,.95)
	_bush(5.96,-7.39,W)
	_tree(-3.61,-7.76,5.81)
	_rail(1.42,9.56,-11.42)
	# Sun-faded paddle pool on the open side.
	_pool(3.61,-9.23)

func _pool(x,z):
	p.wall(x,.24,z,3.02,.48,2.74)
	p.shade(x,z,3.46,3.12,.49,.76)
	p.box(x,.132,z,2.99,.263,2.61,"538b9a")
	p.box(x,.277,z,2.87,.041,2.58,"7bc2cc")
	for side in [-1,1]:
		for j in 3:
			var tint=["407488","77b8ca","efcd69"][j]
			p.box(x,.091+j*.141,z+side*1.348,3.21,.143,.195,tint)
			p.box(x+side*1.506,.091+j*.141,z,.196,.143,2.53,tint)
	p.box(x-.72,.332,z+.29,.325,.124,.181,"a73d23")
	p.box(x-.65,.474,z+.29,.055,.188,.037,"f2e6c8")
	p.box(x-.74,.511,z+.29,.162,.153,.028,"f4e2c4")
	p.box(x-.711,.399,z+.29,.096,.075,.028,"e47a45")

func _gibson():
	# Behind the screen porch a cook grows herbs and dries peppers.
	_front(1.71)
	_parking(7.81,11.08,3.58,"a49b8a")
	_plant("Elm-4")
	_post(5.57,10.28,"495b55")
	_link(10.1,.74,5.13,1.14)
	_tree(-9.27,5.6,6.11)
	_path(-8.08,-10.71,9.64,1.01)
	_link(10.17,-8.53,-1.11,.94)
	_hedge(-9.61,-1.43,10.12,.92,"",true)
	_link(-10.14,-7.56,4.44,.93)
	_pavers(4.1,-7.27,4.33,3.67,"bb9371")
	_rail(-9.35,-2.94,-11.37)
	_rail(4.89,9.63,-10.76)
	_tree(8.16,-7.08,6.7)
	_drift(7.25,-9.68,C)
	_pot(5.46,-8.58,W)
	_bench(5.73,-6.8,-1)
	_dryer(3.61,-5.96)

func _dryer(x,z):
	p.wall(x,1.1,z,2.49,2.2,.32)
	for s in [-1,1]:
		p.box(x+1.17*s,1.01,z,.124,2.02,.124,"714a30")
		p.box(x+1.17*s,.079,z,.203,.158,.69,"ae7346")
	p.box(x,1.964,z,2.61,.139,.19,"9b7148")
	for i in 6:
		var xx=x+(i-2.5)*.338
		p.box(xx,1.63,z,.027,.57,.029,"e8d791")
		for j in 4+i%3:
			p.box(xx+.072*(1 if j%2 else -1),1.656-.153*j,z,.145,.204,.158,["a43e2c","9f301a","be622e"][(j+i)%3])

func _mann():
	# The street play space belongs to the whole block. One empty strip
	# stays open for a stroller. Back fence encloses the swings.
	_front(1.69,"bcae91")
	_parking(8.74,1.86,3.18,"a89880")
	_post(6.31,10.23,"415959")
	_rail(-7.06,-3.57,9.72)
	_border(-5.51,8.95,3.19,V)
	_spire(-2.51,8.84,1.57)
	_link(10.37,1.27,7.11,.88)
	_path(-8.47,-10.24,9.11,1.1)
	_link(-10.54,-8.95,-6.08,1.03)
	_tree(-9.69,-3.13,6.71)
	_box(4.49,-7.85,3.13,V)
	picket._pickets(-9.59,-.36,-11.43)
	picket._pickets(3.87,8.16,-11.43)
	_fence_x(9.76,-11.49,.75)
	p.patch(-3.13,-8.81,4.37,4.02,"ac8964",.015)
	_bench(6.26,-9.82,2)
	_tree(7.97,-6.62,6.2)
	_drift(8.11,-8.62,W)
	var save=p.frame
	p.frame=save.translated_local(Vector3(3.81,0.,8.5)).rotated_local(Vector3.UP,PI*.5)
	_little_train(0.,0.)
	p.frame=save
	_link(10.64,-8.98,-.61,.93)
	_path(-8.47,9.14,10.15,1.08)
	_border(-5.67,-6.47,2.37,C)

func _little_train(x,z):
	# A short front-yard toy train with planted boxcars.
	for i in 3:
		var zz=z+i*1.39
		p.box(x,.25,zz,.71,.16,1.31,"51382a")
		for side in [-1,1]:
			for end in [-1,1]:p.box(x+.37*side,.163,zz+end*.39,.113,.318,.312,"403b34")
		if i==0:
			p.box(x,.565,z,.721,.533,1.18,"386e68")
			p.box(x,.87,z+.318,.736,.428,.534,"bb5a37")
			p.box(x,1.111,z+.318,.888,.09,.706,"314145")
			p.box(x,.964,z-.36,.239,.363,.238,"524537")
		else:
			p.box(x,.477,zz,.79,.344,1.096,"9d4a32" if i==1 else "c19448")
			g.bed(p,x,zz,.682,.974,.65,Y if i==1 else C)

func _webb():
	# Every spare patch behind the bungalow is used for seedlings.
	_front(1.71)
	_parking(8.,11.08,3.61,"a6987c")
	_post(5.77,10.44,"586553")
	_plant("Elm-6")
	_tree(-9.54,6.84,5.63)
	_link(10.56,-7.92,-.94,.81)
	_path(-7.94,-11.98,10.99,1.09)
	_fence_x(-9.96,-11.44,2.63)
	_link(-11.48,-7.36,3.84,1.06)
	_path(-4.63,-10.91,-7.69,1.06)
	_rail(4.06,9.87,-10.79)
	_tree(9.03,-6.43,6.28)
	_bush(-6.31,-7.86,R,1.16)
	_box(6.09,-9.48,3.96,V)
	_pot(4.43,-6.82,R)
	_hedge(-5.79,-9.43,2.02,.73)
	_plant_markers(6.09,-9.83)
	_link(10.38,1.04,6.15,.93)

func _plant_markers(x,z):
	for i in 4:
		var xx=x+(i-1.5)*.882
		p.box(xx,.695,z,.058,.981,.053,"b48954")
		p.box(xx,1.112,z,.449,.282,.042,"e3d8b4")
		p.box(xx,1.112,z-.024,.17,.148,.018,["76854a","bb5533","ca8940","6b635e"][i])

func _boyd():
	# Side-loading from the service lane. The street has a continuous
	# planted sill, with space for two chairs outside the sewing room.
	drive_w=0.
	_front(1.67)
	_post(4.39,10.35,"4b5751")
	_plant("Elm-7")
	picket._pickets(1.38,3.95,10.34)
	_border(2.79,9.53,2.34,W)
	_tree(7.11,9.34,6.04)
	_fence_x(10.42,-8.84,9.78)
	_bush(8.62,8.91,R,1.07)
	_path(9.89,-6.33,6.22,.91)
	_link(6.8,4.16,10.32,1.03)
	_path(4.61,7.34,9.47,.92)
	_link(-6.78,5.05,10.33,.82)
	_hedge(-4.63,-5.82,4.46,.91,W)
	_tree(-5.23,-8.26,5.48)
	_drift(-4.4,-9.96,V)
	_rail(-5.94,2.96,-11.46)
	# The paved pad runs three metres past the lot to the public rear lane.
	p.patch(-8.48,-10.62,3.48,6.76,"a89b88",.017)
	_path(-8.99,-7.21,5.92,1.01)
	_link(6.28,-9.47,-3.56,.64)
	_path(-4.23,6.63,8.02,.77)
	var save=p.frame
	p.frame=Transform3D(Basis(Vector3.UP,PI),Vector3(-8.46,.02,-10.18))
	Fleet.wagon(p,"a19b79",false)
	p.frame=save
	_bench(6.93,-8.81,2)
	_pot(8.3,-8.88,R)

func _reeves():
	# Around the corner the street opens up. A re-used cart painted in
	# fairground colours lives on the lawn next to the long front bench.
	_front(1.73)
	_parking(7.59,6.09,3.96,"9a907e")
	_link(15.08,.92,5.56,1.19)
	_post(5.03,20.51,"654936")
	_plant("Elm-8")
	_tree(-5.4,6.94,5.82)
	_tree(4.76,-8.25,6.63)
	_drift(5.28,-9.77,Y)
	_path(-9.04,-9.34,19.75,.91)
	_link(20.26,-9.46,-.91,.96)
	_link(-9.91,-9.45,-.73,1.09)
	_pavers(1.38,-8.84,4.04,3.42,"b78661")
	_hedge(4.05,18.63,3.22,.61,"",true)
	_fence_x(9.57,-10.,5.94)
	_pot(4.34,9.73,C)
	_pot(4.34,10.57,Y)
	_bush(-5.25,-6.77,C)
	_rail(-9.54,-4.54,-11.35)
	_bench(-6.66,-7.09,2)
	_whirligig(-3.53,11.55)

func _whirligig(x,z):
	# A painted folk-art wind spinner on a weathered post.
	p.box(x,1.,z,.118,2.,.123,"745339")
	for s in [-1,1]:
		p.box(x+s*.369,1.964,z+.086,.726,.069,.059,"946539")
		p.box(x,1.964+s*.369,z+.086,.07,.736,.057,"946539")
		for j in 3:
			p.box(x+s*(.29+.18*j),1.964+s*(.086+.033*j),z+.121,.18,.173+j*.066,.063,"ba4235" if j!=1 else "f0c48b")
			p.box(x-s*(.086+.033*j),1.964+s*(.29+.18*j),z+.121,.173+j*.066,.18,.063,"447771" if j!=1 else "efe3be")
	p.box(x,1.964,z+.196,.23,.223,.134,"e4a344")

func _kerr():
	# A fenced front exercise court looking onto the east road. The
	# doghouse stays in the shade and the shed opens into the service path.
	_front(1.71)
	_parking(-8.53,3.11,3.72,"9c8e78","42676b",16.48,false)
	_post(-5.94,19.54,"8d4338")
	_link(11.84,-6.62,-.68,1.1)
	picket._pickets(1.68,9.6,18.64)
	picket._pickets(-5.08,-1.02,18.64)
	_border(-3.25,19.54,3.57,R)
	_fence_x(9.65,6.23,18.49,true)
	_tree(8.06,8.33,7.03)
	_bench(6.61,10.45,-1)
	_hedge(1.99,14.16,4.86,.64,W,true)
	_bush(7.57,13.12,W,1.11)
	_bush(-3.89,16.97,R,1.03)
	_pavers(6.11,10.36,1.89,2.77,"b09b7d")
	_link(10.03,1.12,5.13,.99)
	_link(16.56,-6.64,-.71,.97)
	_path(-8.58,-10.19,3.07,1.14)
	_link(-10.76,-9.09,1.4,1.06)
	_tree(-6.71,-6.82,5.79)
	_hurdles(4.61,15.12)
	_path(2.18,-10.02,-8.52,1.11)
	_link(-10.6,1.44,2.72,1.09)
	_fence_x(-9.83,-11.19,-1.88)
	_box(4.83,-7.97,3.46,R)
	_box(4.02,-9.98,2.19,W)
	_rail(3.26,9.32,-11.42)
	_hedge(9.51,-2.17,9.67,.96,"",true)

func _hurdles(x,z):
	# A low plank walk with a pair of chunky stepped ends.
	for s in [-1,1]:
		for i in 3:
			var h=.13*(i+1)
			p.box(x,h*.5,z+(1.91-i*.36)*s,.66,h,.366,"a6804f" if i==2 else "b99a65")
		p.box(x,.21,z+.79*s,.49,.42,.19,"695039")
	p.box(x,.443,z,.66,.102,2.05,"336e75")
	p.wall(x,.21,z,.659,.417,2.12)
