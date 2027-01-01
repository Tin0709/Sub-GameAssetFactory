extends "mill_corner.gd"
## Street furniture for the downtown survey. Units are metres from NW, not
## world coordinates. Keep slab heights below the 38 mm perimeter pavement.
const Camp=preload("../hemlock_camp.gd")
const Delivery=preload("../main_delivery.gd")
const Timber="90613d"
const Birch="c6945a"
const Paint="ede2ba"
const Asphalt="696867"
const Dust="ac9268"
const Brick="ab6847"

func reserve(l,r,t,b):
	assert(l>=300. and r<=672. and t>=310. and b<=590. and r>l and b>t)
	_clear(Rect2i(floori(l),floori(t),ceili(r)-floori(l),ceili(b)-floori(t)))
	_at(0,0)

func pad(l,r,t,b,tone=Dust,h=.018):
	reserve(l,r,t,b)
	a._slab(l,r,t,b,tone,h)

func walk(l,r,t,b,h=.034):
	reserve(l,r,t,b)
	a._walk(l,r,t,b,r-l<b-t,h)

func gravel(l,r,t,b):
	pad(l,r,t,b,"998657",.015)
	# Rutted approaches wear along the wheel tracks, not across them.
	var along=b-t>r-l
	for k in [-.89,.89]:
		if along:a._slab((l+r)*.5+k-.22,(l+r)*.5+k+.22,t,b,"ac9268",.021)
		else:a._slab(l,r,(t+b)*.5+k-.22,(t+b)*.5+k+.22,"ac9268",.021)

func rail(x,z,length,vertical=false,white=false):
	_at(x,z,0,-90 if vertical else 0)
	var n=ceili(length/2.45)
	for j in n+1:
		var u=length*j/n
		p.box(u,.51,0,.143,1.02,.143,"cdc3a1" if white else "705037")
		p.box(u,1.027,0,.158,.052,.16,Paint if white else Birch)
	for y in [.38,.77]:p.box(length*.5,y,.081,length,.124,.071,Paint if white else Timber)
	p.wall(length*.5,.478,.035,length,.956,.17)

# Keep the new street trees out of existing 50/100 m stands. Only regroup
# the transforms appended by this survey. Grove uses key + (25,25) as
# its streaming centre. Offset keys avoid both the terrain and city grids.
var start_counts={}
func begin_groves():
	var catalog=p.terrain.flora.catalog
	for tile in catalog:
		if not Rect2i(-325,-175,426,326).has_point(tile):continue
		start_counts[tile]={}
		for kind in catalog[tile]:
			start_counts[tile][kind]=catalog[tile][kind].size()

func finish_groves():
	var catalog=p.terrain.flora.catalog
	for tile in catalog.keys():
		if not Rect2i(-325,-175,426,326).has_point(tile):continue
		var group=catalog[tile]
		for kind in group.keys():
			var head=start_counts.get(tile,{}).get(kind,0)
			var points=group[kind]
			if head==points.size():continue
			for i in range(head,points.size()):
				var point=points[i].origin
				var key=Vector2i(floori(point.x/20.),floori(point.z/20.))*20-Vector2i(14,14)
				if not catalog.has(key):catalog[key]={}
				if not catalog[key].has(kind):catalog[key][kind]=[]
				catalog[key][kind].append(points[i])
			points.resize(head)
			if not head:group.erase(kind)
	start_counts.clear()

func grove(points):
	p.frame=Transform3D.IDENTITY
	for row in points:
		var x=row[0]-600.
		var z=row[1]-450.
		var h=row[2]
		Beds.tree(p,x,z,h,.84,row[3],0.)
		for i in 3:Beds.tuft(p,x-.71+.54*i,z+.85-.24*i,i*.67,1 if i==0 else -1,0.)

func shrubs(x,z,n,vertical=false,tone=""):
	_at(x,z,0,-90 if vertical else 0)
	for i in n:
		var side=sin(3.45*i)*.38
		garden.shrub(p,i*1.15,side,1.1+.18*cos(i),.87+.21*sin(i*1.75),tone if i%3==0 else "")

func seat(x,z,heading=0,y=.034):
	_at(x,z,y,heading)
	Walk.bench(p)

func picnic(x,z,turn=0,y=.018):
	_at(x,z,y,turn)
	Camp.picnic(p)
	p.shade(0,0,2.29,1.53,.61,.55)

func signpost(x,z,title,color=Green,heading=0,y=0.):
	_at(x,z,y,heading)
	for s in [-1,1]:
		p.box(s*1.1,.94,0,.142,1.88,.155,Timber)
		p.box(s*1.1,1.9,0,.16,.07,.169,Birch)
	p.box(0,1.42,.096,2.49,.781,.135,Paint)
	p.box(0,1.42,.17,2.402,.695,.038,color)
	p.box(0,1.84,.061,2.664,.093,.37,"654832")
	p.wall(0,.92,.05,2.3,1.84,.22)
	Letter.letter(p,title,Vector3(0,1.446,.198),.0086,Paint)

func bin_at(x,z,y=0.,color=Green):
	_at(x,z,y)
	p.box(0,.408,0,.566,.79,.547,color)
	for s in [-1,1]:
		p.box(.279*s,.435,0,.041,.819,.567,"465554")
		p.box(0,.76,.27*s,.42,.122,.034,"172822")
	for h in [.091,.626,.851]:p.box(0,h,0,.63,.078,.617,Steel)
	p.box(0,.916,0,.47,.076,.472,color)
	p.box(0,.457,.282,.21,.135,.019,Paint)
	p.shade(0,0,.63,.61,.32,.76)
	p.wall(0,.45,0,.6,.9,.6)

func dumpster(x,z,turn=0,y=.018,tone="395852"):
	_at(x,z,y,turn)
	for s in [-1,1]:
		for j in [-1,1]:p.box(s*.71,.095,j*.427,.148,.189,.119,"242729")
	p.box(0,.696,0,1.895,1.097,1.16,tone)
	for s in [-1,1]:
		p.box(s*.98,.743,0,.174,.167,1.215,Steel)
		p.box(s*.981,.749,.614,.11,.089,.01,"222526")
		p.box(s*.49,1.296,0,.963,.108,1.268,"283537")
		for i in 4:p.box(s*(.18+.19*i),1.36,0,.071,.051,1.16,"374342")
	for j in [-.86,-.38,.38,.86]:p.box(j,.665,.581,.052,.96,.05,"53726b")
	p.box(0,.758,.59,.522,.34,.02,"d7c594")
	p.box(0,.745,.603,.327,.062,.02,Green)
	p.shade(0,0,1.89,1.21,.46,.89)
	p.wall(0,.672,0,2.,1.336,1.19)

func crates(x,z,count,turn=0,y=.018):
	for i in count:
		_at(x,z,y,turn)
		p.frame=p.frame.translated_local(Vector3(i*1.39,0,0))
		Delivery.pallet(p)

func board(x,z,heading=0):
	_at(x,z,0,heading)
	for s in [-1,1]:p.box(s*.86,1.01,0,.141,2.02,.175,Timber)
	p.box(0,1.445,0,2.,1.231,.154,"60412b")
	p.box(0,1.445,.078,1.818,1.038,.042,"ae8052")
	for i in 5:
		var u=i*.327-.65
		p.box(u,1.53+.183*cos(i*2.),.109,.289,.384,.02,[Paint,"c4d8d3","ebc074"][i%3])
		p.box(u,1.633+.183*cos(i*2.),.127,.204,.048,.02,Red if i%2 else Green)
	p.box(0,2.117,0,2.245,.144,.56,Green)
	p.box(0,2.204,0,2.14,.061,.302,"4a8073")
	p.wall(0,1.,0,1.96,2.,.238)

func crossing(x,z,width,vertical=false):
	_at(x,z,0,-90 if vertical else 0)
	var n=roundi(width/.72)
	for i in n:p.box((i-(n-1)*.5)*.72,.012,0,.342,.009,2.14,"e0d5b4")

func racks(x,z,y=.018):
	_at(x,z,y)
	for d in [-.385,.385]:p.box(0,.058,d,2.419,.115,.114,Steel)
	for i in 6:
		for d in [-.35,.35]:p.box(i*.436-1.09,.446,d,.069,.864,.069,"77898a")
		p.box(i*.436-1.09,.87,0,.067,.071,.755,"9da698")
	p.wall(0,.442,0,2.387,.885,.88)

func flower(x,z,n,seed=0):
	reserve(x-n*.5-.1,x+n*.5+.1,z-.58,z+.58)
	_planter(x,z,n,.92,seed)

func plot(x,z,n,tone):
	reserve(x-n*.5-.1,x+n*.5+.1,z-.62,z+.62)
	_at(x,z)
	p.patch(0,0,n,1.14,"754f34",.121)
	for k in [-1,1]:
		p.box(0,.1,k*.562,n,.2,.098,Timber)
		p.box(k*n*.5,.1,0,.094,.2,1.19,Birch)
	garden.bed(p,0,0,n-.13,1.02,.122,tone)
