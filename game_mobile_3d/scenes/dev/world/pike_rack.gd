extends RefCounted
## Pike's apron special. The caller supplies a ground frame facing +Z.
const MARINE="255464"
const OXIDE="ad422d"
const GOLD="f3b643"
const IVORY="f4e7c7"
const RUBBER="262a2e"

static func build(p):
	p.wall(0,.725,0,1.74,1.45,.75)
	p.shade(0,0,1.61,.629,.36,.71)
	for x in [-.8,.8]:
		p.shade(x,0,.135,.74,.26,.96)
		p.box(x,.06,0,.14,.12,.752,"393f41")
		p.box(x,.814,-.28,.108,1.228,.11,MARINE)
		p.box(x,.298,0,.108,.196,.45,MARINE)
	p.box(0,.16,0,1.74,.08,.764,MARINE)
	p.box(0,.19,.392,1.74,.14,.02,OXIDE)
	p.box(0,.225,.41,1.74,.054,.016,GOLD)
	# A broadside sample in its own cradle, then three upright stock slots.
	for z in [-.15,.15]:p.box(-.4,.247,z,.46,.094,.062,"555b5a")
	tire(p,-.4,true)
	for i in 3:
		var x=.088+.262*i
		if i!=1:
			tire(p,x,false)
			continue
		# The torn label remains inside the tyre's footprint. Only its
		# removable rubber gets a separate draw, sharing the stand collider.
		p.box(x,.206,.104,.081,.012,.32,"dbc69e",.16)
		p.box(x-.036,.206,-.133,.055,.012,.109,"dbc69e",.34)
		var previous=p.sectors
		p.sectors={}
		tire(p,x,false)
		var data=[]
		for row in p.sectors.values():data.append_array(row)
		p.sectors=previous
		var stock=MultiMesh.new()
		stock.mesh=BoxMesh.new()
		stock.mesh.material=p.clay
		stock.transform_format=MultiMesh.TRANSFORM_3D
		stock.use_colors=true
		stock.instance_count=data.size()/2
		for j in stock.instance_count:
			stock.set_instance_transform(j,data[j*2])
			stock.set_instance_color(j,data[j*2+1])
		var wheel=MultiMeshInstance3D.new()
		wheel.multimesh=stock
		wheel.name="Pike replacement"
		wheel.visibility_range_end=82.
		p.add_child(wheel)
		wheel.visible=not p.outbreak.visible
		p.outbreak.visibility_changed.connect(func():wheel.visible=not p.outbreak.visible)
	signboard(p)

static func tire(p,x:float,sample:bool):
	var saved:Transform3D=p.frame
	var axle=saved.translated_local(Vector3(x,.531,0))
	if sample:axle=axle.rotated_local(Vector3.UP,-PI*.5)
	# Eight overlapping rubber sections leave an open bead. Stagger the
	# shoulder widths so adjacent sections never share a sidewall plane.
	for i in 8:
		p.frame=axle.rotated_local(Vector3.RIGHT,i*PI*.25)
		p.box(0,.244,0,.224 if i%2 else .238,.14,.26,RUBBER if i%2 else "2d3033")
		# Raised centre rib and alternating shoulder blocks. The lowest rib
		# meets the deck at .531 - .314 - .017 = .200 m.
		p.box(0,.3225,0,.072,.017,.234,"383a3c")
		for side in [-1,1]:
			p.box(.078*side,.3225,.043*side,.058,.017,.131,"343638")
	p.frame=saved

static func signboard(p):
	# Match the parts desk's $38 tire rate and the oxide shop fascia.
	p.box(0,1.198,-.185,1.744,.46,.08,OXIDE)
	p.box(0,1.454,-.203,1.788,.052,.264,MARINE)
	p.box(.443,1.198,-.128,.714,.362,.034,GOLD)
	# PIKE in warm enamel on the left half.
	for r in [[0,0,1,5],[1,0,2,1],[3,1,1,1],[1,2,2,1],
			[5,0,3,1],[6,1,1,3],[5,4,3,1],[9,0,1,5],[10,2,1,1],
			[11,1,1,1],[12,0,1,1],[11,3,1,1],[12,4,1,1],
			[14,0,1,5],[15,0,2,1],[15,2,2,1],[15,4,2,1]]:
		p.box(-.805+(r[0]+r[2]*.5)*.048,1.198+(2.5-r[1]-r[3]*.5)*.052,-.134,
			r[2]*.048,r[3]*.052,.022,IVORY)
	# Dollar sign, three and eight. One piece per connected straight stroke.
	for r in [[1,-1,1,1],[0,0,3,1],[0,1,1,1],[0,2,3,1],[2,3,1,1],[0,4,3,1],[1,5,1,1],
			[4,0,3,1],[6,1,1,1],[4,2,3,1],[6,3,1,1],[4,4,3,1],
			[8,0,3,1],[8,1,1,1],[10,1,1,1],[8,2,3,1],[8,3,1,1],[10,3,1,1],[8,4,3,1]]:
		p.box(.443+(r[0]+r[2]*.5-5.5)*.053,1.198+(2.5-r[1]-r[3]*.5)*.046,-.1,
			r[2]*.053,r[3]*.046,.022,"452e27")
