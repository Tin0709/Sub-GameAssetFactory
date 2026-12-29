extends "../architecture/creek/kit.gd"
## Family plot beside the Oakes wheat entrance. Keep the wagon lane open.
const RIND=["be541b","dc7226","da882b","deaf53","779046"]
const LEAF=["618039","759145","446834","809542"]
const BED=.051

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
	for row in 4:
		var x=-3.21+row*1.88
		for i in 5:
			var n=row*5+i
			var z=-1.76+i*1.03
			at(x,0.,z)
			# Stagger bed edges and leave bare mulch at the harvested end.
			var wide=1.19+((n*7+row*3)%5)*.069
			box(0.,-.025,0.,wide,.152,1.03,"775437" if n%3 else "815c40",BLOCK)
			var side=1. if (i+row)%2 else -1.
			box(side*.38,.056,-.22+.072*(n%3),.212+.044*(n%4),.014,.138,"865b38",BLOCK)
			if n%3:box(-side*.34,.058,.24,.219,.018,.091,"6b442d",BLOCK)
			if i==0:
				var extra=[.31,.71,.18,.45][row]
				box(-.08,-.018,-.515-extra*.5,wide-.275,.121,extra,"815c40",BLOCK)
			if n in [9,14,18,19]:continue
			box(.015,.093,0.,.071,.074,1.03,"54662d")
			for j in 3:
				var angle=120.*j+n*113.
				at(x,0.,z,angle)
				var green=LEAF[(n+j*3)%4]
				var y=.137+.038*((j+n)%3)
				box(.026,(y+.062)*.5,0.,.063,y-.04,.067,"66783a")
				box(.276,y-.023,0.,.54,.046,.054,"778234")
				box(.474,y,0.,.348,.071,.355,green)
				box(.699,y+.024,0.,.129,.052,.219,green)
				box(.482,y+.04,0.,.35,.022,.044,"97a84f")
			at(x+(.23 if n%2 else -.19),BED,z+.081,17.*n)
			fruit(.316+.054*(n*3%5),RIND[[2,1,4,0,1,0,3][n%7]])
	# Eroded corners, loose earth and seed stakes at the head of each bed.
		at(x,0.,2.442)
		box(-.18,.007,.056,.734,.061,.272,"926941",BLOCK)
		box(.42,.003,.238,.224,.047,.165,"856039",BLOCK)
		box(-.54,.187,.028,.055,.442,.047,"957142",WOOD)
		box(-.54,.364,.063,.286,.156,.037,"d1ba84",WOOD)
		box(-.587,.361,.085,.079,.081,.012,RIND[row])
		box(-.491,.376,.087,.074,.018,.011,IRON)
		box(-.51,.341,.087,.041,.018,.011,IRON)
	at(4.86,0.,2.,-19.)
	preload("oakes_cart.gd").build(self)
	cargo()
	at(0,0,0)
	finish()
	for piece in find_children("*","GeometryInstance3D",true,false):
		piece.visibility_range_end=81.
	p.outbreak.visibility_changed.connect(refresh.bind(p.outbreak))
	refresh(p.outbreak)

func fruit(d:float,tone):
	var height=d*.79
	box(0.,height*.5,0.,d*.747,height,d*.746,tone)
	box(0.,height*.47,0.,d,height*.704,d*.643,tone)
	box(0.,height*.484,0.,d*.601,height*.744,d,tone)
	box(0.,height+.046,0.,.076,.102,.079,"617034")
	box(.021,height+.102,0.,.068,.042,.067,"827638")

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
