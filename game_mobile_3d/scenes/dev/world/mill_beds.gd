extends RefCounted
## Plant the two curb islands in main_paving.gd. Keep some sod exposed at
## the noses, and turn the border away from moving traffic at both ends.
const SOIL=.049
const SHRUB=-2
const GRASS=-1

static func build(p):
	if not p.street_canopy.is_valid() or "open_gardens" in OS.get_cmdline_user_args():return
	var saved=p.frame
	p.frame=Transform3D.IDENTITY
	# Behind the phone span at z=29.25. The nearest crossarm wire is farther
	# south at z=30.23, above the narrow crown. The west tip stays low.
	mulch(p,-69.42,31.81,2.02,1.52)
	mulch(p,-68.06,32.13,.70,1.21)
	mulch(p,-67.22,31.81,.98,.88)
	tree(p,-68.55,32.32,6.56,.83,4)
	plant(p,-69.78,31.77,SHRUB,.91,.23)
	plant(p,-69.10,31.95,SHRUB,.69,1.38)
	plant(p,-67.32,31.84,SHRUB,.74,2.21)
	tuft(p,-70.20,31.54,1.18)
	tuft(p,-68.67,31.51,-.61,1)
	tuft(p,-67.88,32.43,2.13)
	tuft(p,-67.01,31.69,-1.56,1)

	# Leave the Alder sign visible from the opposite sidewalk. Two short
	# plantings flank a break in the mulch instead of a continuous hedge.
	mulch(p,-32.17,16.93,3.64,.81)
	mulch(p,-28.87,17.04,1.76,.82)
	mulch(p,-27.47,16.96,1.04,1.03)
	mulch(p,-26.16,16.92,1.58,.73)
	tree(p,-27.85,16.97,7.52,.74,3)
	plant(p,-33.07,16.92,SHRUB,.71,1.35)
	plant(p,-32.39,16.88,SHRUB,.89,.16)
	plant(p,-31.78,17.04,SHRUB,.59,2.85)
	plant(p,-29.24,17.01,SHRUB,.75,1.03)
	plant(p,-28.63,17.10,SHRUB,.65,1.81)
	plant(p,-26.74,16.90,SHRUB,.79,.56)
	tuft(p,-33.67,16.99,2.31)
	tuft(p,-31.16,17.03,-.35,0)
	tuft(p,-30.68,16.88,1.64)
	tuft(p,-27.31,17.16,-2.28)
	tuft(p,-26.10,16.91,.91,0)
	tuft(p,-25.68,16.99,2.81)
	for garden in [[-27.21,12.67,3],[-5.,12.84,5],[-4.48,16.95,4]]:
		var x=garden[0]
		var z=garden[1]
		mulch(p,x,z,garden[2]*.68,.74)
		for i in garden[2]:
			var u=x+(i-(garden[2]-1)*.5)*.68
			plant(p,u,z+.085*sin(u),SHRUB,.68+.19*cos(i+z),u)
			if i%2==0:tuft(p,u+.16,z+.235,sin(x),i%3)
	p.frame=saved

static func mulch(p,x,z,w,d):
	p.patch(x,z,w,d,"82613f",SOIL)

static func tree(p,x,z,height,spread,species,soil:=SOIL):
	# Match Grove's streamed street trees and keep the trunk body fixed
	# inside the planting recess. No district RNG consumption.
	p.terrain.flora.street_tree(Vector3(x,soil,z),height,spread,false,species)
	p.wall(x,2.,z,.42,4.,.42)
	p.shade(x,z,.39,.39,1.12,.87)

static func plant(p,x,z,role,size,yaw,soil:=SOIL):
	var cells=p.terrain.flora.borders.cells
	var key=Vector2i(floori(x/50.),floori(z/50.))*50
	if not cells.has(key):cells[key]=[]
	var point=[Vector3(x,soil,z),role,size,yaw]
	if role==SHRUB:
		point.append(size*.71)
		p.shade(x,z,size*.52,size*.52,size*.56,.64)
	cells[key].append(point)

static func tuft(p,x,z,turn,flower:=-1,soil:=SOIL):
	for i in 3:
		var yaw=turn+i*TAU/3.
		plant(p,x+.16*cos(yaw),z+.14*sin(yaw),GRASS,.31+.051*i,yaw,soil)
	if flower>=0:
		plant(p,x,z,flower,.48,turn,soil)
		plant(p,x+.106,z-.073,flower,.36,turn+1.3,soil)
