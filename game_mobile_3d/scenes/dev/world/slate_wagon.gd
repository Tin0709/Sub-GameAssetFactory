extends RefCounted
## Dust control wagon parked in the lee of the eastern road cut since 1989.
const ROOT=Vector3(725.,1.,-96.5)
const ANGLE=.302
const INK="5c7064"
const RUST="814329"

# Only break the sod beneath the axle pairs, keeping the old grass between.
static func wheel_bed(x:int,z:int)->bool:
	var local=Vector2(x+.5-ROOT.x,z+.5-ROOT.z).rotated(ANGLE)
	return absf(local.x)<1.5 and (absf(local.y+2.46)<1.62 or absf(local.y-3.)<.84)

static func paint(raster:Image,offset:Vector2i):
	for z in range(-101,-91):
		for x in range(722,729):
			var pos=Vector2i(x,z)-offset
			if wheel_bed(x,z) and raster.get_pixelv(pos).r8<=2:
				raster.set_pixelv(pos,Color8(9,0,170))

static func build(p):
	var save=p.frame
	var truck=Transform3D(Basis(Vector3.UP,ANGLE),ROOT)
	p.frame=truck
	preload("station_fuel.gd").tandem(p,true)
	for s in [-1.,1.]:
		p.frame=truck.translated_local(Vector3(s*1.08,2.09,-1.54)).rotated_local(Vector3.UP,s*PI*.5)
		# The ridge profile repeats the hand-painted board at Mill Road.
		for j in 10:
			var h=[1,2,3,4,5,4,3,4,3,2][j]*.079
			p.box(-.979+j*.087,-.12+h*.5,.009,.087,h,.019,INK if j<6 else "86784d")
		p.box(-.588,-.202,.009,.87,.059,.019,RUST)
		for line in [-1.,1.]:p.box(.567,line*.094,.01,1.105,.084,.021,INK)
		p.box(.335,0,.009,.651,.043,.02,"ae6938")
		p.frame=truck
		# Mineral stains under the retaining bands, peeling paint at the lip.
		for z in [-2.978,-.102]:
			p.box(s*1.151,1.874,z,.021,.067,.135,"85462d")
			p.box(s*1.084,1.942,z-.126,.019,.392,.101,"a67248")
			p.box(s*1.084,2.072,z-.226,.019,.127,.104,"b78e58")
			p.box(s*.994,1.655,z-.138,.029,.149,.085,"744634")
		p.box(s*.819,2.728,-2.56,.034,.09,.486,"a08251")
		p.box(s*.584,2.986,1.233,.431,.032,.352,"aa6c46")
		p.box(s*.905,2.986,1.292,.213,.031,.188,"875337")
		for j in 3:
			p.box(s*1.14,1.067+j*.119,1.19+j*.118,.023,.113,.372-j*.112,RUST)
		p.box(s*1.151,1.423,2.09,.032,.212,.327,"6d3728")
	# One lamp is gone and a strip of primer peels along the bonnet.
	p.box(-.966,1.243,3.846,.343,.147,.022,"473831")
	p.box(.29,2.157,3.394,.49,.018,.138,"86432b")
	p.box(.475,2.156,3.231,.17,.017,.19,"905038")
	p.box(.322,2.95,-1.399,.302,.026,.664,"a47244")
	p.box(.196,2.95,-1.896,.24,.024,.334,"ab8862")
	p.box(-.378,2.951,-2.341,.204,.024,.556,"92865b")
	p.frame=save
