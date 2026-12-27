extends RefCounted
## The Wells sewing room's sawtooth star. The long drop faces the street.
## One metre per unit, local origin between the two trestle feet.
const LINEN="e4d5af"
const BRICK="9f4433"
const SLATE="52708c"
const INK="344b62"
const OCHRE="cc9045"
const OAK="916039"
const END="684128"
const LIGHT="c58d53"
const MID=1.058

static func build(p):
	var saved:Transform3D=p.frame
	p.wall(0,.88,0,2.94,1.76,.32)
	for side in [-1,1]:
		p.frame=saved.translated_local(Vector3(side*1.39,0,0))
		trestle(p)
	p.frame=saved
	p.box(0,.292,0,2.644,.088,.078,END)
	p.box(0,1.68,0,3.076,.156,.144,OAK)
	for side in [-1,1]:
		p.box(side*1.555,1.68,0,.034,.156,.144,END)
		p.box(side*1.36,1.745,.08,.356,.026,.016,LIGHT)
		p.box(side*1.39,1.657,.083,.052,.052,.022,"554434")
	quilt(p)
	p.frame=saved

static func trestle(p):
	var saved:Transform3D=p.frame
	# Dark sole and socket below the post. Two short diagonal knees tie
	# the upright into the foot, leaving the centre clear under the cloth.
	p.box(0,.027,0,.19,.054,1.13,END)
	p.box(0,.098,0,.184,.088,1.18,OAK)
	p.box(0,.193,0,.186,.102,.201,END)
	p.box(0,.884,0,.136,1.28,.144,OAK)
	p.box(0,1.563,0,.178,.078,.178,END)
	for side in [-1,1]:
		p.box(0,.151,.539*side,.18,.018,.102,LIGHT)
		p.frame=saved.translated_local(Vector3(0,.332,.262*side)).rotated_local(Vector3.RIGHT,-side*PI*.25)
		p.box(0,0,0,.089,.559,.092,"aa7748")
		p.frame=saved

static func quilt(p):
	# The two drops meet across the rail, with a short reverse on the
	# porch side. Binding follows the outside edge on both faces.
	p.box(0,MID,.09,2.36,1.4,.036,LINEN)
	p.box(0,1.251,-.09,2.36,1.014,.036,"d9c7a2")
	p.box(0,1.779,0,2.36,.042,.216,SLATE)
	for side in [-1,1]:
		p.box(1.13*side,MID,.116,.1,1.4,.016,INK)
		p.box(0,MID+.654*side,.116,2.16,.092,.016,SLATE)
		p.box(1.13*side,1.251,-.116,.1,1.014,.016,INK)
		p.box(0,1.251+.461*side,-.116,2.16,.092,.016,SLATE)
		p.box(.59*side,MID,.116,.041,1.216,.016,BRICK)
		# The narrow turned edges cast a small shadow over the binding.
		p.box(1.162*side,MID,.134,.036,1.4,.02,"405875")
		for row in [-1,0,1]:
			block_square(p,side*.841,MID+.394*row,row==0)
		peg(p,.914*side)
	star(p)
	# A strip of pieced backing is visible from the porch.
	for i in 7:
		p.box((i-3)*.288,1.04,-.116,.288,.183,.016,BRICK if i%2 else OCHRE)
	p.box(0,.907,-.116,2.016,.083,.016,INK)

static func star(p):
	# Each pair of stepped half-square triangles occupies four courses
	# of a 16-by-16 block. The opposite points share a fabric.
	const PIXEL=.068
	for arm in [-1,1]:
		for corner in [-1,1]:
			for i in 4:
				var span=(i+1)*PIXEL
				var near=corner*(4*PIXEL-span*.5)
				var far=arm*(7.5-i)*PIXEL
				p.box(near,MID+far,.116,span,PIXEL,.016,BRICK)
				p.box(far,MID+near,.116,PIXEL,span,.016,SLATE)
	p.box(0,MID,.116,.544,.544,.016,INK)
	var saved:Transform3D=p.frame
	p.frame=saved.translated_local(Vector3(0,MID,0)).rotated_local(Vector3.BACK,PI*.25)
	p.box(0,0,.131,.381,.381,.014,LINEN)
	p.box(0,0,.145,.255,.255,.014,BRICK)
	p.frame=saved
	p.box(0,MID,.159,.122,.122,.014,OCHRE)

static func block_square(p,x,y,blue):
	var saved:Transform3D=p.frame
	p.box(x,y,.116,.344,.344,.016,SLATE if blue else BRICK)
	p.frame=saved.translated_local(Vector3(x,y,0)).rotated_local(Vector3.BACK,PI*.25)
	p.box(0,0,.131,.213,.213,.014,LINEN)
	p.frame=saved
	p.box(x,y,.145,.113,.113,.014,BRICK if blue else OCHRE)

static func peg(p,x):
	# Two wooden jaws over the folded edge, held by a wire spring.
	p.box(x,1.82,0,.071,.04,.312,LIGHT)
	for side in [-1,1]:p.box(x,1.74,.14*side,.071,.12,.032,"b37a40")
	p.box(x,1.772,.166,.074,.027,.02,"716958")
