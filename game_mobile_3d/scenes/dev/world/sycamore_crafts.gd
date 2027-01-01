extends RefCounted
## Camp Hemlock. The two children share paint but have separate drying boards.
const SOURCE="../../world/sycamore_crafts.gd::"
const ROOM="Góc thủ công"
const FIR="76492f"
const PINE="d6a969"
const CREAM="f5e6c5"
const STEEL="a4b3b0"
const PAINT=["bf5037","edb63d","387a73"]
const TOP=.806
const SEAT=.482

static func furnish(b):
	var save=b.frame
	var layer=b.layer
	var slot=b.furnishing_slot
	b.layer="decor"
	b.furnishing_slot="sycamore_bench"
	b.at(3.78,0.,.37)
	workbench(b)
	for i in 2:
		var x=3.12+1.32*i
		b.furnishing_slot="sycamore_"+str(i)
		b.at(x,0.,1.27,-8. if i==0 else 6.)
		stool(b,i)
		b.at(x,TOP,.341,-17. if i==0 else 8.)
		birdhouse(b,i)
	b.furnishing_slot="sycamore_paint"
	b.at(3.78,TOP,.372)
	brushes(b)
	b.furnishing_slot="sycamore_shelf"
	b.at(3.78,0.,-2.165)
	organizer(b)
	b.frame=save
	b.layer=layer
	b.furnishing_slot=slot

static func workbench(b):
	b.tag_item("sycamore_bench","Bàn thủ công","utility",b.furnishing_slot,"pine",SOURCE+"workbench",ROOM)
	b.hit(0,TOP*.5,0,2.46,TOP,1.02)
	for side in [-1,1]:
		for end in [-1,1]:
			b.box(1.063*side,.351,.369*end,.131,.702,.131,FIR,b.WOOD,.012,0.,true)
			b.box(1.063*side,.617,.441*end,.048,.047,.019,STEEL,b.METAL)
		b.box(1.063*side,.223,0,.097,.094,.635,"905e3c",b.WOOD,.009)
		b.box(0,.623,.37*side,2.009,.146,.091,FIR,b.WOOD,.009)
	b.box(0,.223,0,2.088,.098,.093,FIR,b.WOOD,.009)
	for j in 4:
		b.box(0,TOP-.052,(j-1.5)*.256,2.46,.104,.252,["b57a49","c38d55","bb824e","b0794a"][j],b.WOOD,.024)
	b.end_item()

static func stool(b,i):
	b.tag_item("sycamore_stool","Ghế đẩu gỗ","living",b.furnishing_slot,"fox" if i==0 else "heron",SOURCE+"stool",ROOM)
	b.hit(0,SEAT*.5,0,.444,SEAT,.444)
	for s in [-1,1]:
		for t in [-1,1]:
			b.box(.146*s,.198,.146*t,.076,.396,.076,FIR,b.WOOD,.009,0.,true)
		b.box(.146*s,.182,0,.047,.052,.237,PINE,b.WOOD,.006)
		b.box(0,.145,.146*s,.237,.052,.047,PINE,b.WOOD,.006)
	b.box(0,SEAT-.046,0,.444,.092,.444,PAINT[2*i],b.WOOD,.025)
	b.end_item()

static func birdhouse(b,i):
	b.tag_item("sycamore_nest","Nhà chim gỗ","decor",b.furnishing_slot,"finished" if i==0 else "assembly",SOURCE+"birdhouse",ROOM)
	var root=b.frame
	var body=PAINT[1] if i==0 else PINE
	b.box(0,.011,0,.512,.022,.536,"d5c295",b.WOOD,.005)
	b.box(0,.046,0,.363,.048,.371,FIR,b.WOOD,.008)
	b.box(0,.229,0,.31,.318,.301,body,b.WOOD,.009,0.,true)
	# Two right triangles give the gable a continuous pitch under the planks.
	for side in [-1,1]:
		b.frame=root.rotated_local(Vector3.UP,PI if side>0 else 0.)
		b.sculpt(b.Form.SAW,-.0775,.44,0,.155,.104,.301,body,b.WOOD)
		b.frame=root.translated_local(Vector3(.099*side,.449,0)).rotated_local(Vector3.BACK,-side*.591)
		if i==0 or side<0:
			b.box(0,0,0,.253,.041,.394,PAINT[0] if i==0 else PAINT[2],b.WOOD,.006)
	b.frame=root
	# The second roof half is drying beside the unpainted box.
	if i==1:
		b.box(.395,.021,0,.253,.042,.394,PINE,b.WOOD,.006)
		for j in 3:
			var run=.327-.053*j
			b.box(.309+.081*j,.044,(run-.393)*.5,.081,.006,run,PAINT[2],b.WOOD)
	else:
		b.box(0,.516,0,.057,.039,.402,"923b2b",b.WOOD,.006)
		for s in [-1,1]:b.box(.129*s,.231,.155,.029,.298,.021,CREAM,b.WOOD,.004,0.,true)
	b.frame=root.translated_local(Vector3(0,.283,.154)).rotated_local(Vector3.RIGHT,PI*.5)
	b.sculpt(b.Form.ROLL,0,0,0,.139,.016,.139,CREAM,b.WOOD)
	b.sculpt(b.Form.ROLL,0,.011,0,.101,.009,.101,"312821",b.WOOD)
	b.frame=root
	b.box(0,.167,.205,.038,.037,.123,FIR,b.WOOD,.006)
	b.end_item()

static func brushes(b):
	b.tag_item("sycamore_paints","Khay sơn và cọ","decor",b.furnishing_slot,"enamel",SOURCE+"brushes",ROOM)
	var root=b.frame
	b.box(0,.014,0,.532,.028,.472,"88512e",b.WOOD,.006)
	for i in 3:
		var x=(i-1)*.166
		b.sculpt(b.Form.DRUM,x,.09,.126,.139,.124,.139,STEEL,b.METAL)
		b.sculpt(b.Form.ROLL,x,.129,.126,.122,.028,.122,PAINT[i],b.PLASTIC)
		b.box(x,.087,.196,.066,.049,.008,PAINT[i],b.CLOTH)
	b.sculpt(b.Form.DRUM,0,.118,-.097,.172,.18,.172,CREAM,b.METAL)
	for i in 3:
		var lean=i-1
		b.frame=root.translated_local(Vector3(.023*lean,.058,-.097)).rotated_local(Vector3.BACK,-lean*.176)
		var length=.245+.034*i
		b.box(0,length*.5,0,.021,length,.021,PINE,b.WOOD,.003,0.,true)
		b.box(0,length+.02,0,.043,.043,.024,STEEL,b.METAL)
		b.box(0,length+.063,0,.042,.046,.022,PAINT[i],b.CLOTH,.004)
	b.frame=root
	b.end_item()

static func organizer(b):
	b.tag_item("sycamore_stock","Kệ gỗ và hộp màu","utility",b.furnishing_slot,"cubby",SOURCE+"organizer",ROOM)
	b.hit(0,.539,0,1.56,1.078,.43)
	for s in [-1,1]:
		b.box(.719*s,.497,0,.082,.994,.408,FIR,b.WOOD,.009,0.,true)
		b.box(.229*s,.346,0,.053,.359,.367,"af7542",b.WOOD,.006,0.,true)
	for y in [.129,.564]:
		b.box(0,y,0,1.357,.076,.4,"b57f4e",b.WOOD,.012)
		b.box(0,y+.089,-.185,1.351,.106,.03,FIR,b.WOOD)
	b.box(0,1.036,0,1.56,.084,.43,PINE,b.WOOD,.016)
	for i in 3:
		var x=(i-1)*.468
		b.box(x,.296,0,.374,.258,.345,PAINT[i],b.WOOD,.015)
		b.box(x,.347,.174,.149,.041,.012,"433627",b.METAL,.004)
		b.box(x,.253,.178,.128,.059,.011,CREAM,b.CLOTH)
		b.sculpt(b.Form.ROLL,-.526+.195*i,.726,.01,.169,.248,.169,CREAM,b.METAL)
		b.sculpt(b.Form.ROLL,-.526+.195*i,.864,.01,.179,.033,.179,PAINT[i],b.METAL)
	for j in 4:
		b.box(.321+.019*(j%2),.636+.068*j,0,.511,.068,.306,PINE if j%2==0 else "c28950",b.WOOD,.006)
	b.end_item()
