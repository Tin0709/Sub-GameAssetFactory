extends Node3D
## Local coordinates for plants and labels. Share district paving, contacts and physics.
var frame:=Transform3D.IDENTITY
var plan

func install(district,id):
	plan=district
	name="Yard_"+id
	transform=plan.frame
	plan.add_child(self)

func box(x,y,z,w,h,d,color,angle=0.):
	plan.frame=transform*frame
	plan.box(x,y,z,w,h,d,color,angle)

func patch(x,z,w,d,color,level):
	plan.frame=transform*frame
	plan.patch(x,z,w,d,color,level)

func wall(x,y,z,w,h,d):
	plan.frame=transform*frame
	plan.wall(x,y,z,w,h,d)

func shade(x,z,w,d,fade,strength):
	plan.frame=transform*frame
	plan.shade(x,z,w,d,fade,strength)

# The plan raster has a two-metre concrete entry down the centre of
# every lot. Erase only that paint where the garden reroutes the walk.
func restore_lawn(start,end):
	var v=plan.terrain
	for z in range(start,end):
		for x in [-.5,.5]:
			var point=transform*Vector3(x,0,z+.5)
			var i=3*v.index(point.x,point.z)
			if v.land[i]==11:v.land[i]=13

func close(trees):
	for tree in trees:
		tree[0]=transform*tree[0]
		plan.garden_trees.append(tree)
	plan.frame=transform
	plan=null
