extends RefCounted
## County services share the east walk. Preserve the Clinic GLB, its painted
## drive, structural cutaway and collision. World axes and site heights in m.
const Cars=preload("mill_cars.gd")
const Beds=preload("mill_beds.gd")
const ASPHALT=.015
const SEAT=Vector2(-111.25,5.88)
# X = measured wheel-stop centre. Keep both blue bays, the drop ramp,
# the striped centre walk and the end bays clear. Two clinic staff cars,
# two short visits, and a work truck parked away from the main door.
const SLOTS=[
	[-170.,-1.19,179.,"466f73",1],[-162.,-1.18,0.,"84322a",0],
	[-137.,-1.18,181.,"bea675",0],[-158.,11.1,0.,"303e53",0],
	[-133.,11.06,179.,"8d4332",2]]
var p
var path=preload("main_paving.gd").new()

# Recess only the two street-facing beds by 1.24 m. Their former
# 430 mm gap to the curb was narrower than Jade. Keep the model,
# Lab, rear planters, UV margins and drainage openings independent.
# Update the sector proxy from this same geometry in county.build.
static func widen(clinic):
	var updates=[]
	for label in ["Planters - masonry coping","Planters - growing medium"]:
		var part=clinic.find_child(label,true,false)
		if not part or part.mesh.get_surface_count()!=1:return false
		var hits=part.find_children("*","CollisionShape3D",true,false)
		if hits.size()!=1:return false
		var shape=hits[0]
		var arrays=part.mesh.surface_get_arrays(0)
		var points=arrays[Mesh.ARRAY_VERTEX]
		var adjusted=0
		for i in points.size():
			var v=points[i]
			if v.z<4.47 or v.z>4.61 or absf(v.x)<11.9 or absf(v.x)>20.1:continue
			v.z-=1.24
			points[i]=v
			adjusted+=1
		if adjusted!=24:return false
		arrays[Mesh.ARRAY_VERTEX]=points
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,part.mesh.surface_get_material(0))
		var collision=mesh.create_trimesh_shape()
		collision.backface_collision=true
		updates.append([part,mesh,shape,collision])
	for row in updates:
		row[0].mesh=row[1]
		row[2].shape=row[3]
	return true

func build(plan):
	p=plan
	var save=p.frame
	p.frame=Transform3D.IDENTITY
	path.p=p
	path.mortar=.018
	path.wearing=.028
	if p.clinic or p.community:
		preload("clinic_pools.gd").bulbs(plan)
		arrivals()
		frontage()
		if "open_gardens" not in OS.get_cmdline_user_args():gardens()
	neighbour()
	p.frame=save

func arrivals():
	# Combine by parking row. Otherwise the old 32 m sector boundary
	# splits the tyre, sill and bumper of every north car across z=0.
	var original=p.sectors
	p.sectors={}
	for i in SLOTS.size():
		var car=SLOTS[i]
		p.place(car[0],car[1],car[2])
		p.frame.origin.y=ASPHALT
		p.box(0,.004,0,1.718,.008,4.05,"484649")
		p.box(0,.009,0,1.53,.01,3.83,"343136")
		for s in [-1,1]:
			for e in [-1,1]:p.box(s*.766,.009,e*1.36,.32,.018,.6,"242329")
		if car[4]==2:preload("mill_pickup.gd").pickup(p,car[3])
		else:Cars.wagon(p,car[3],car[4]==1)
		if i==2 or i==4:Cars.finish_row(p,original,Vector3i(-5,3,i/3))
	p.place(-122.26,-22.72,0.)
	p.frame.origin.y=ASPHALT
	preload("county_rescue.gd").build(p)
	Cars.finish_row(p,original,Vector3i(-4,3,-1))
	p.sectors=original
	p.frame=Transform3D.IDENTITY

func frontage():
	# Mill Road starts at z=20, one metre beyond the model edge. Keep
	# the curb ramps and vehicle openings flush at both approaches.
	path.slab(-187.,-177.5,19.,20.,"706e6b",.007)
	path.slab(-177.5,-125.,19.,20.,"a69b88",.007)
	path.slab(-125.,-116.97,19.,20.,"706e6b",.007)
	for bay in [[-177.5,-153.14],[-146.86,-125.]]:
		var l=bay[0]
		var r=bay[1]
		path.walk(l,r,17.94,19.62)
		path.slab(l,r,19.62,19.88,"978e80",.016)
		p.box((l+r)/2.,.045,19.67,r-l,.104,.153,"c9bca3")
	path.walk(-153.14,-146.86,19.,20.)
	# Observe the actual edge of the asphalt rather than the lot limit.
	path.walk(-186.45,-182.,17.94,19.62)
	path.walk(-186.45,-184.18,13.86,17.94,true)
	for opening in [[-182.,-177.5,7],[-125.,-116.97,12]]:
		var a=opening[0]
		var d=(opening[1]-a)/opening[2]
		for i in opening[2]:p.patch(a+d*(i+.5),18.76,.347,1.39,"ded6bd",.026)
	# East walkway meets the existing paving at the clinic corner.
	# Keep the planting strip and the two storm drains open.
	path.walk(-115.68,-114.02,-8.07,6.8335,true)
	path.walk(-117.,-115.68,-8.07,-6.37)
	path.walk(-128.,-126.,-8.07,-6.37)
	for i in 13:p.patch(-125.66+i*.694,-7.22,.342,1.42,"e5dbbd",.026)
	for side in [-1.,1.]:
		p.patch(-121.50,-7.22+side*.789,8.96,.083,"d1c6ae",.024)

func neighbour():
	# Replace the overgrown gap by a shared waiting niche along the
	# connection from the public desk to the patient pick-up lane.
	var land=p.terrain
	for z in range(3,20):
		for x in range(-114,-108):
			var idx=land.index(x,z)*3
			if land.land[idx]<=2:
				land.land[idx+2]=255
	path.walk(-113.79,-108.97,4.91,6.8335)
	path.walk(-115.68,-113.088,6.8335,8.4465)
	p.frame.origin=Vector3(SEAT.x,path.wearing,SEAT.y)
	preload("clinic_seat.gd").build(p)
	preload("street_stock.gd").season(p,"Forgotten satchel",38.,func():preload("clinic_bag.gd").build(p),true)
	p.frame=Transform3D.IDENTITY
	path.walk(-114.,-109.25,8.4465,19.97,true)
	path.walk(-116.97,-114.,17.93,19.97)
	if "open_gardens" in OS.get_cmdline_user_args():return
	Beds.mulch(p,-111.43,4.21,3.86,1.37)
	Beds.tree(p,-112.41,4.06,7.1,.81,3)
	for i in 5:
		var x=-113.01+i*.74
		if i!=1:Beds.plant(p,x,4.14,-2,.78+.21*sin(i*1.96),.86*i)
		Beds.tuft(p,x+.11,4.59,i*.83,1 if i%2 else -1)

func gardens():
	# Existing planter soil tops are .25 m above the lot, even in the
	# overhead mesh. Leave signs and floodlight posts in their own wells.
	for bed in [-166.5,-134.5]:
		for i in 8:
			var x=bed+(i-3.5)*.79
			self.seed(x,-8.09+.12*sin(i),.265,-2,.79+.36*cos(i*.61+bed),i*.43)
			self.seed(x+.13,-7.61,.265,-1,.73+.17*sin(i),i*1.37)
			if i in [0,1,2,5,6]:
				# Turn the first white cluster along the shortened coping.
				for j in 3:
					var yaw=PI*.5 if bed> -150 and i==0 and j==0 else i+j
					self.seed(x+j*.19-.24,-7.12+.13*cos(i+j),.265,0 if bed< -150 else 2,.61+.09*cos(i*1.29+j),yaw)
	# Keep the long axis of the white clusters along the narrow median.
	for i in 8:
		self.seed(-152.41,8.98+.61*i,.265,-1,.57+.1*cos(i),i*.66)
		if i%3!=1:self.seed(-152.41,9.18+.61*i,.265,2,.48,(i%2)*PI)
	if p.community:
		for i in 8:
			self.seed(-147.56,9.03+.613*i,.265,-2,.57+.09*cos(i),i*.89)
			if i%2:self.seed(-147.61,9.19+.613*i,.265,0,.53,i)
		for x in [-152.41,-147.56]:
			for center in [-3.09,.901]:
				for dz in [-.53,0.,.53]:
					self.seed(x,center+dz,.265,2 if dz==0 else -1,.58,center*dz)
	else:
		for z in [-3.17,.77,1.39]:self.seed(-147.56,z,.265,-1,.53,z)
	# Outer shelter belt and a pair of smaller crowns along the east walk.
	for row in [[-183.,-31.,10.7,2],[-183.,-17.,7.12,4],[-183.,-1.6,9.45,3],
			[-118.62,-39.02,8.46,2]]:
		var pos=Vector3(row[0],.265,row[1])
		p.terrain.flora.street_tree(pos,row[2],.94,false,row[3])
		p.wall(pos.x,2.,pos.z,.52,4.,.52)
	for i in 34:
		var z=-33.07+1.24*i
		if minf(absf(z+31.),minf(absf(z+17.),absf(z+1.6)))<1.:continue
		self.seed(-183.+.29*cos(i*.917),z,.265,-2 if i%4 else -1,.7+.35*cos(i*.83),i*.3)
	for row in [[-168.53,16.51,7.46,2],[-156.18,16.63,5.73,4],[-141.,16.36,8.27,3],
			[-131.1,16.6,6.48,4],[-115.51,-11.2,8.87,2],[-115.72,-25.48,6.3,4]]:
		var x=row[0]
		var z=row[1]
		Beds.mulch(p,x,z,2.33,1.58)
		Beds.tree(p,x,z,row[2],.81,row[3])
		for s in [-1,1]:
			Beds.plant(p,x+.78*s,z+.19*s,-1,.69,s)
			Beds.tuft(p,x+.69*s,z-.32*s,x,2 if s<0 else -1)

	verges()

func verges():
	# Irregular swathes follow the outside of the walkway. Low grasses at
	# each crossing, two different hedges before the ambulance canopy.
	for strip in [[-28.6,-20.2],[-17.32,-8.48],[-5.99,17.64]]:
		var start=strip[0]
		var length=strip[1]-start
		var x=-116.35 if start>-6. else -115.6
		var width=1.21 if start>-6. else 2.58
		path.slab(-117.,-116.87,start,start+length,"b1a690",.127)
		for i in ceili(length/.69):
			var z=start+.38+i*.69
			if z>start+length-.22 or absf(z+11.2)<.8 or absf(z+25.48)<.75:continue
			var turn=z*1.17
			var size=.52+.21*cos(.84*z)+.09*sin(z*3.1)
			var offset=.16*sin(turn)
			if sin(z*.66)>.17 and minf(z-start,length+start-z)>1.:
				self.seed(x+offset,z,.015,-2,size+.25,turn)
			for j in 3:
				var u=x+width*(j-1)*.31+offset*.37
				self.seed(u,z+.16*sin(turn+j),.015,-1,size*(.86+.36*cos(j+turn)),turn+j*.85)
				if j==1 and cos(z*.59)>.46:self.seed(u+.06,z-.05,.015,2 if z<0 else 0,.58,turn)
	# Turn the west return into a shaded terminus beside the small field.
	Beds.mulch(p,-184.66,12.34,2.52,2.85)
	Beds.tree(p,-184.79,12.25,8.3,.96,3)
	for i in 13:
		var x=-185.42+i*.34
		var z=14.83 if i>=6 else 13.51
		if i>=6:Beds.plant(p,x,z-.41,-2,.96+.15*sin(i),i)
		Beds.tuft(p,x,z,i,1 if i%3==0 else -1)
	for band in [[-177.56,-14.22,4],[-179.12,-33.41,5]]:
		var at=Vector3(band[0],ASPHALT,band[1])
		if p.community:
			at.x=-185.53
			at.y=.025
			Beds.mulch(p,at.x,at.z,2.61,3.42)
		p.terrain.flora.street_tree(at,10.2,.99,false,band[2])
		p.wall(at.x,2.,at.z,.54,4.,.54)
		for i in 39:
			var spin=i*2.39996
			var d=.39+sqrt(i)*.33
			if p.community:d*=.48
			self.seed(at.x+d*cos(spin),at.z+d*sin(spin),at.y,-2 if i<8 else -1,.69+.27*cos(.71*i),spin)

func seed(x,z,y,id,size,turn):
	p.terrain.flora.borders.add_bed([Vector3(x,y,z),id,size,turn])
