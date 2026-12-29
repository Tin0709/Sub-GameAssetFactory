extends "../architecture/creek/kit.gd"
## Family plot beside the Oakes wheat entrance. Keep the wagon lane open.
const RIND=["be541b","dc7226","da882b","deaf53","779046"]
const BED=.017

func install(p):
	name="Oakes harvest"
	p.add_child(self)
	position=Vector3(-111.5,0.,449.5)
	joint_span=12
	joint_origin=Vector3(6.,1.,6.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3.ONE/12.)
	layer="walls"
	at(-4.45,0.,1.77,22.)
	preload("oakes_straw.gd").build(self)
	var vine=preload("oakes_leaf.gd").new()
	preload("oakes_loam.gd").build(self)
	for row in 4:
		var x=-3.21+row*1.88
		for i in 5:
			var n=row*5+i
			if n in [9,14,18,19]:continue
			var z=-1.76+i*1.03
			vine.add(x,z,n)
			at(x+(.23 if n%2 else -.19),BED,z+.081,17.*n)
			var d=.316+.054*(n*3%5)
			var tone=RIND[[2,1,4,0,1,0,3][n%7]]
			fruit(d,tone)
			layer="distant"
			box(0.,d*.38,0.,d*.98,d*.76,d*.68,tone)
			box(0.,d*.37,0.,d*.65,d*.73,d*.98,tone)
			box(0.,d*.79+.039,0.,.076,.118,.079,"617034")
			layer="walls"
		at(x,0.,2.442)
		layer="distant"
		box(-.54,.187,.028,.055,.442,.047,"957142",WOOD)
		box(-.54,.364,.063,.286,.156,.037,"d1ba84",WOOD)
		layer="walls"
		box(-.54,.187,.028,.055,.442,.047,"957142",WOOD)
		box(-.54,.364,.063,.286,.156,.037,"d1ba84",WOOD)
		box(-.587,.361,.085,.079,.081,.012,RIND[row])
		box(-.491,.376,.087,.074,.018,.011,IRON)
		box(-.51,.341,.087,.041,.018,.011,IRON)
	vine.finish(self)
	layer="distant"
	at(-4.45,0.,1.77,22.)
	box(0.,.68,0.,.14,1.39,.13,"805838",WOOD)
	box(0.,1.18,0.,.48,.68,.33,"364e6a",CLOTH)
	box(0.,1.38,0.,1.86,.21,.2,"425f80",CLOTH)
	box(0.,1.54,.06,.44,.13,.35,RED,CLOTH)
	box(0.,1.77,0.,.37,.36,.33,"d3ab70")
	box(0.,1.93,0.,.71,.08,.56,"e0b558")
	box(0.,2.06,0.,.39,.2,.37,"d4a552")
	at(4.86,0.,2.,-19.)
	box(0.,.494,0.,.84,.092,1.32,"a8754c")
	for side in [-1.,1.]:
		box(.4*side,.693,0.,.06,.31,1.32,"b55236",WOOD)
		box(0.,.693,.631*side,.76,.31,.06,"ad4832",WOOD)
		box(.51*side,.29,.144,.132,.58,.55,INK)
		box(.586*side,.29,.144,.03,.32,.32,"c4a679")
		box(.31*side,.24,-.53,.088,.48,.09,"784434")
		box(.31*side,.515,-.99,.092,.098,.94,"91623b")
	layer="walls"
	preload("oakes_cart.gd").build(self)
	cargo()
	at(0,0,0)
	finish()
	for piece in find_children("*","GeometryInstance3D",true,false):
		piece.visibility_range_end=81.
	# One parent for the near batches keeps the switch independent of each
	# batch centre. Soil, leaves, and the state-specific load stay in place.
	var far=layers.distant.get_child(0)
	far.visibility_range_begin=27.
	far.visibility_range_begin_margin=2.
	for part in layers.walls.get_children():
		part.visibility_parent=part.get_path_to(far)
	p.outbreak.visibility_changed.connect(refresh.bind(p.outbreak))
	refresh(p.outbreak)

func fruit(d:float,tone):
	draw_fruit(self,d,tone)

static func draw_fruit(k,d:float,tone):
	var height=d*.79
	k.box(0.,height*.5,0.,d*.747,height,d*.746,tone)
	k.box(0.,height*.47,0.,d,height*.704,d*.643,tone)
	k.box(0.,height*.484,0.,d*.601,height*.744,d,tone)
	k.box(0.,height+.046,0.,.076,.102,.079,"617034")
	k.box(.021,height+.102,0.,.068,.042,.067,"827638")

func cargo():
	var wagon=frame
	layer="market"
	for i in 3:
		frame=wagon.translated_local(Vector3(.089 if i==1 else -.066,.54,.37*(i-1)))
		fruit(.337,RIND[i])
	layer="story"
	frame=wagon.translated_local(Vector3(.14,.54,-.31))
	fruit(.324,"916235")
	at(4.67,0.,2.83,18.)
	fruit(.302,"7b672e")
	layer="walls"

func refresh(event):
	layers.market.visible=not event.visible
	layers.story.visible=event.visible

# Print worn ground into the existing colour lookup. No change to survey,
# collision, crop ownership or the road network.
static func tread(raster:Image,offset:Vector2i):
	for cell in [[-107,454],[-108,453],[-107,453],[-106,453],[-108,452],
			[-107,452],[-107,451],[-106,451],[-107,450],[-109,452],
			[-111,452],[-111,451],[-113,452],[-115,452],[-116,451]]:
		var q=Vector2i(cell[0],cell[1])-offset
		raster.set_pixelv(q,Color8(9,0,170))
