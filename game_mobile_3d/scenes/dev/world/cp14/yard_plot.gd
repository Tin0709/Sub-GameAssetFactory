extends "yards.gd"
## Common carpenter's kit. All placements are authored in local metres,
## with the centre of the house at (0,0) and +Z toward the street.
const Stone=["bcae95","cfc1a7","baad99","c8bba4"]
const Fleet=preload("../mill_cars.gd")
const Walk=preload("../mill_sidewalk.gd")
var grove=preload("../../architecture/bowen_trees.gd").new()
var trees=[]
var drive_x:float
var drive_w:float
var edge:float
var verge:float
var sidewalk=true
var home
var address:String

func install(kit,tree_list,b,curb,in_world,id):
	p=kit
	home=b
	address=id
	walk_x=b.entrance
	picket.p=p
	g=preload("../../architecture/bowen_privet.gd").new()
	if in_world:
		g.by_parcel=true
		g.surfaces=kit.plan.garden_surfaces
	grove.surfaces=g.surfaces
	grove.house_half=Vector2(b.width,b.depth)
	trees=tree_list
	edge=curb
	sidewalk=not address.begins_with("Mill-") and address!="SF-10" and not address.begins_with("Ridge-")
	verge=edge-1.83 if sidewalk else edge
	layout()
	if in_world and address in ["Mill-3","Laurel-1","Laurel-3","Park-2","Six-2","SF-02"]:
		kit.restore_lawn(11,int(edge)-1)
	if not in_world and sidewalk:
		_pavers(0.,edge-.91,23.,1.8,"b9b2a3")
		if drive_w>0.:p.patch(drive_x,edge+.025,drive_w,.08,"998b7b",.018)
		# The pavement continues across the driveway, as it does in town.
	if not in_world and address=="Elm-7":p.patch(0,-16.25,22.,4.5,"686766",.017)
	if not in_world and address.begins_with("Mill-"):
		p.patch(0,edge+.8,22.,1.6,"837b6a",.018)
		if address in ["Mill-2","Mill-3"]:
			p.patch(-12. if address=="Mill-2" else 12.,0.,4.,36.,"9d7850",.017)
	if not grove.wood.points.is_empty():grove.finish(p)
	g.finish(p)

func layout():
	assert(false,"Missing yard composition "+address)

func _tree(x,z,h,kind=0):
	grove.tree(p,trees,x,z,h)

func _pavers(x,z,w,d,tone="",level=.023):
	var n=ceili(maxf(w,d)/1.1)
	var along=w>d
	var pitch=maxf(w,d)/n
	for j in n:
		var offset=pitch*(j+.5-n*.5)
		p.patch(x+(offset if along else 0.),z+(0. if along else offset),
			pitch-.026 if along else w,d if along else pitch-.026,
			tone if tone!="" else Stone[j%4],level)

func _path(x,a,b,w=1.,tone=""):
	_pavers(x,(a+b)*.5,w,absf(b-a),tone)

func _link(z,a,b,w=1.,tone=""):
	_pavers((a+b)*.5,z,absf(b-a),w,tone)

func _front(w=1.72,tone=""):
	# The original front steps always finish at local z=11.
	_path(walk_x,11.,verge,w,tone)

func _parking(x,start,w,tone,car="",car_z=0.,estate=false):
	drive_x=x
	drive_w=w
	p.patch(x,(start+edge)*.5,w,edge-start,tone,.019)
	if car!="":
		var save=p.frame
		p.frame=save.translated_local(Vector3(x,.023,car_z))
		p.shade(0,0,1.66,4.1,.49,.68)
		Fleet.wagon(p,car,estate)
		p.frame=save

func _post(x,z,tone):
	p.shade(x,z,.3,.35,.42,.65)
	p.box(x,.489,z,.127,.978,.128,"785139")
	p.box(x,.917,z,.365,.082,.524,"9c6942")
	p.box(x,1.091,z,.324,.268,.495,tone)
	p.box(x,1.239,z,.273,.052,.48,tone)
	p.box(x,1.081,z+.252,.285,.215,.024,"38464b")
	p.box(x,1.14,z+.276,.121,.034,.037,"ebe3c7")
	p.box(x+.18,1.24,z,.036,.26,.04,"b43a29")
	p.box(x+.18,1.348,z+.054,.042,.066,.113,"c4412c")

func _fence_x(x,a,b,white=false):
	var save=p.frame
	p.frame=save.translated_local(Vector3(x,0,0)).rotated_local(Vector3.UP,-PI*.5)
	if white:picket._pickets(a,b,0.)
	else:_rail(a,b,0.)
	p.frame=save

func _bench(x,z,turn=0.):
	var save=p.frame
	p.frame=save.translated_local(Vector3(x,.026,z)).rotated_local(Vector3.UP,PI*.5*turn)
	Walk.bench(p)
	p.frame=save

func _pot(x,z,tone):
	p.shade(x,z,.52,.51,.31,.67)
	p.box(x,.152,z,.43,.304,.43,"a45134")
	p.box(x,.33,z,.53,.106,.53,"c8764c")
	p.box(x,.386,z,.41,.024,.41,"583119")
	g.bed(p,x,z,.54,.48,.397,tone)
