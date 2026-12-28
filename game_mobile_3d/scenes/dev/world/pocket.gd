extends RefCounted
## Recessed bathroom leaves in the 162 mm hall partition.
## Geometry rides with the room's existing bevel MultiMesh. Keep moving
## parts out of the baked contact field and out of the fixed traffic hull.
const WOODWORK={
	"Six-1":["805338","956944","c58d5f"],
	"Ridge-0":["785034","93603c","ac7955"],
	"Mill-1":["abc3b0","c3d2b8","d7dfbd"],
	"Elm-3":["ddd0b4","f0debc","fff3cf"]}
const KEY=Vector3i(0,1,0)
const FLUSH=["Mill-0","Mill-4","Elm-1","Elm-4","Elm-7","Laurel-1","Park-4","Ridge-2","Ridge-4"]
const LEDGED=["Ridge-0","Ridge-3","Ridge-5","Ridge-6","Mill-3","Oak-1","Elm-6"]
const LIGHT=["Laurel-3","Oak-3","Elm-5","Park-1","Six-2","Elm-9","Ridge-1","Oak-5"]
const LINEN=["dbcea9","e6d9bc","efe4c6"]
const VENEER=["ad7b52","b78b59","bc916b"]
const FIR=["78472f","995f40","905739"]
const WALNUT=["835031","9b6444","a57248"]
var bucket=str("decor/",KEY)
const TRAVEL=.659
var center:Vector2
var index:int
var rest:Array[Transform3D]=[]
var travel=0.

func install(b):
	var prev=b.frame
	var material=b.stamp
	var layer=b.layer
	b.layer="decor"
	b.stamp=false
	var flush=b.address in FLUSH
	var ledge=b.address in LEDGED
	var finish=LINEN if b.address in LIGHT else VENEER if flush else FIR if ledge else WALNUT
	var colors=WOODWORK.get(b.address,finish)
	var metal="bfc2b8" if flush else "c09659"
	center=Vector2(-.269,3.11-b.depth)
	b.at(center.x,0.,center.y)
	var group=b.batches.decor
	index=group.get(KEY,[]).size()/3
	for s in [-1.,1.]:
		var x=.327*s
		# Leave 23 mm over the floor finish. All relief fits inside the pocket.
		b.box(x,1.149,0,.648,2.248,.056,colors[0],b.WOOD,.009,0.,true)
		for face in [-1.,1.]:
			if ledge:
				for r in [.341,1.755]:
					b.box(x,r,.036*face,.636,.146,.026,colors[1],b.WOOD,.006)
			elif not flush:
				for panel in [[.492,.738],[1.582,1.051]]:
					b.box(x,panel[0],face*.034,.45,panel[1],.016,colors[1],b.WOOD,.005,0.,true)
				b.box(x,.967,face*.036,.546,.07,.023,colors[2],b.WOOD,.005)
			# Recessed pulls and brass rim. Lower than a coat hook.
			b.box(.072*s,1.036,.035*face,.076,.201,.026,metal,b.METAL,.006)
			b.box(.072*s,1.036,.051*face,.048,.145,.012,"503523",b.METAL,.004)
	var parts=b.batches.decor[KEY]
	for i in range(index*3,parts.size(),3):rest.append(parts[i])
	b.layer=layer
	b.stamp=material
	b.frame=prev

func approach(b,point:Vector3):
	var x=absf(point.x-center.x)
	var z=absf(point.z-center.y)
	var amount=0.
	if x<1.62 and z<2.32 and point.y<2.3:
		amount=(1.-smoothstep(.73,2.32,z))*(1.-smoothstep(.95,1.62,x))
	if is_equal_approx(amount,travel):return
	var mesh:MultiMesh=b.shared_batches.get(bucket)
	assert(mesh!=null)
	travel=amount
	for i in rest.size():
		var offset=TRAVEL*amount*(-1. if i<rest.size()/2 else 1.)
		mesh.set_instance_transform(index+i,rest[i].translated(Vector3(offset,0.,0.)))
