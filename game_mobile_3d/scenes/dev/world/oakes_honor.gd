extends "../architecture/creek/kit.gd"
## Unattended roadside produce trailer, on the south shoulder of the wheat track.
const PINE="285950"
const FORD_RED="993626"
const OIL="3f4743"

static func pad(x:int,z:int)->bool:
	if z<424 or z>440:return false
	# Worn sales bay and a tapered pull-through. Leave turf at the rear.
	if x>=28 and x<=31:
		return z>=426-(x-28) and z<=437+(x-28)
	if x==27:return z>=427 and z<=435
	if x>=25 and x<=26:return z>=428 and z<=434
	return x>=23 and x<=24 and z>=429 and z<=433

static func wheel(z:float)->float:
	return 35.25-5.44*smoothstep(413.,428.,z)*(1.-smoothstep(434.,445.,z))

static func paint(raster:Image,offset:Vector2i):
	for z in range(424,441):
		for x in range(23,32):
			if not pad(x,z):continue
			var at=Vector2i(x,z)-offset
			if raster.get_pixelv(at).r8<=2:
				# Encode the pickup arc with the existing wheel shader. Leave the
				# pedestrian counter apron and the original wheat road untouched.
				var normal=Vector2(1.,wheel(z)-wheel(z+1)).normalized()
				var offset_m=(x+.5-wheel(z+.5))*normal.x
				var pigment=Color8(9,0,170)
				if absf(offset_m)<1.96:
					pigment=Color8(9,128+roundi(normal.angle()*127./PI),128+roundi(offset_m*32.))
				raster.set_pixelv(at,pigment)

func install(p):
	name="Oakes honor stand"
	p.add_child(self)
	position=Vector3(24.5,0.,431.5)
	joint_span=8
	joint_origin=Vector3(4.,1.,4.)
	begin()
	mat.set_shader_parameter("contact_origin",joint_origin)
	mat.set_shader_parameter("contact_scale",Vector3(.125,1./12.,.125))
	layer="walls"
	at(0,0,0,90.)
	var trailer=frame
	preload("oakes_trailer.gd").build(self)
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			box(s*1.602,1.65,t*.671,.083,1.62,.083,"906239",WOOD,.009,0.,true)
			box(s*1.602,.938,t*.671,.101,.172,.105,OIL,METAL,.006)
		box(1.602*s,2.389,0.,.083,.102,1.965,"6f4730",WOOD)
		box(0.,2.36,.671*s,3.15,.091,.086,"855837",WOOD)
		box(0.,1.+s*.096,-.681,3.13,.126,.046,"9a6641",WOOD)
	# Tensioned canvas, scalloped block hem and a projecting fruit board.
	for i in 11:
		var shade=PINE if i%2==0 else "e3d29f"
		var x=(i-5)*.34
		for s in [-1.,1.]:
			frame=trailer*Transform3D(Basis(Vector3.RIGHT,s*.243),Vector3(x,2.557,.544*s))
			box(0.,0.,0.,.34,.071,1.127,shade,CLOTH)
			frame=trailer
			box(x,2.339,1.084*s,.34,.202,.045,shade,CLOTH)
			box(x,2.215,1.084*s,.246,.05,.045,shade,CLOTH)
	box(0.,2.681,0.,3.81,.074,.098,"79624b",WOOD,.009)
	box(0.,2.321,1.128,2.018,.398,.058,FORD_RED,WOOD,.014)
	for s in [-1.,1.]:box(0.,2.321+s*.165,1.161,1.97,.021,.013,SUN)
	word("OAKES FARM",0.,2.321,1.174,.03,CREAM,0.)
	frame=trailer.translated_local(Vector3(0.,.85,.371))
	preload("oakes_stock.gd").build(self)
	frame=trailer
	# Lockbox bolted to the deck. A folded hand lettered card is kept behind it.
	box(1.232,1.069,.446,.418,.438,.358,PINE,METAL,.019)
	box(1.232,1.307,.446,.446,.055,.385,"567971",METAL,.01)
	box(1.232,1.211,.631,.236,.032,.019,INK)
	box(1.232,1.083,.639,.187,.121,.026,OIL,METAL)
	box(1.232,1.039,.669,.091,.103,.048,"c18a43",METAL,.009)
	box(1.232,1.039,.695,.018,.043,.01,INK)
	box(1.232,1.276,.216,.075,.839,.057,OAK,WOOD)
	layer="market"
	box(1.232,1.534,.263,.554,.237,.05,"dcc192",WOOD,.006)
	word("PAY HERE",1.232,1.534,.296,.0103,DARK,0.)
	layer="walls"
	box(-1.215,.894,.334,.642,.088,.678,"815839",WOOD)
	layer="market"
	# Prices in dollars per piece, on the front slats below the produce.
	for point in [[-.432,".50"],[.432,".25"]]:
		box(point[0],.971,.69,.29,.127,.017,CREAM,WOOD)
		word(point[1],point[0],.971,.706,.013,FORD_RED,0.)
	box(-1.215,.895,.691,.321,.113,.021,CREAM,WOOD)
	word("2.00",-1.215,.895,.709,.012,FORD_RED,0.)
	# Same small squash as the field farther up this lane.
	for n in 2:
		frame=trailer.translated_local(Vector3(-1.211,.938,.164+n*.332))
		preload("oakes_patch.gd").draw_fruit(self,.317,["c85d21","e08a32"][n])
	frame=trailer
	layer="story"
	box(1.232,1.534,.263,.554,.237,.05,PINE,WOOD,.006)
	word("FREE",1.232,1.534,.296,.019,CREAM,0.)
	box(1.232,1.211,.65,.284,.068,.013,"bba581",CLOTH)
	frame=trailer.translated_local(Vector3(-.42,.883,.39))
	preload("oakes_patch.gd").draw_fruit(self,.267,"ae6b27")
	layer="walls"
	# Wagon chocks and loose gravel along the turnout margins.
	frame=trailer
	for side in [-1.,1.]:
		box(-.184+side*.318,.057,.898,.187,.114,.243,"85613c",WOOD,.008)
	for chip in [[-1.23,1.88],[.07,2.44],[.67,2.68],[1.98,3.89],[2.88,4.12],
			[2.77,4.24],[2.68,4.03],[3.63,5.05],[3.41,5.26],[3.44,5.02],
			[1.14,-3.37],[1.23,-3.29],[1.31,-3.55],[-.86,-2.6],[-.97,-2.87]]:
		var size=.078+.054*absf(sin(chip[0]*11.))
		box(chip[0],.009,chip[1],size,.048,size*.77,"958675" if size>.104 else "b19c81",BLOCK)
	# Readable fruit blocks beyond the distance where ears and stems resolve.
	layer="load"
	box(-1.211,1.06,.334,.292,.25,.604,"d7802d")
	box(-.43,1.064,.37,.64,.16,.47,"c34423")
	box(.43,1.056,.37,.64,.164,.47,"abac43")
	box(1.232,1.534,.263,.554,.237,.05,"dcc192")
	at(0.,0.,0.)
	# Reuse the structural transforms and colours with plain corners. Preserve
	# the farm name even where the smaller price lettering stops resolving.
	var distant=[]
	for key in batches.walls:
		var raw=batches.walls[key]
		for i in range(0,raw.size(),3):
			var tr:Transform3D=raw[i]
			var size=tr.basis.get_scale().abs()
			if size[size.max_axis_index()]<.18 and tr.origin.y<2.1:continue
			var details:Color=raw[i+2]
			details.r=0.
			distant.append_array([tr,raw[i+1],details])
	batches["silhouette"]={Vector3i.ZERO:distant}
	finish()
	for node in find_children("*","GeometryInstance3D",true,false):
		node.visibility_range_end=92.
	p.honor_stand=self
	p.outbreak.visibility_changed.connect(refresh.bind(p.outbreak))
	refresh(p.outbreak)

var distant=false
var evacuated=false

# The overhead gameplay rig can sit far behind Jade even at close zoom.
# Only fly views use lens distance. Switch all state layers together.
func observe(target:Vector3):
	var limit=19.5 if distant else 22.5
	var small=target.distance_squared_to(global_position+Vector3.UP*1.3)>limit*limit
	if small!=distant:
		distant=small
		show_stock()

func refresh(event):
	evacuated=event.visible
	show_stock()

func show_stock():
	layers.silhouette.visible=distant
	layers.load.visible=distant and not evacuated
	layers.walls.visible=not distant
	layers.market.visible=not distant and not evacuated
	layers.story.visible=not distant and evacuated
