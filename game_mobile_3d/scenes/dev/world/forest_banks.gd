extends RefCounted
## A fixed map of low pockets between trees and along the county water.
## Only the nearest intersecting lobe of each type enters the WorldMap volume.
const Night=preload("res://assets/graphics/worldmap_night_cliff_mist.tres")
const Day=preload("res://assets/graphics/worldmap_cliff_mist.tres")
const Glade=preload("res://assets/graphics/worldmap_local_mist.tres")
var bank=Night.duplicate()
var pool=Glade.duplicate()
var bins={}
var main=[]
var edge=[]
var last=Vector2.INF
var current=Vector2.INF
var mix=0.
var last_scatter=Vector3.INF
var valley
# F5 lantern air uses a 12 m cube of half-height solid voxels. The
# county height samples are continuous solid columns up to the soil.
# Rebuild only on a metre crossing. Leave vegetation to the shadow map.
var header=Vector4.INF
var occupied=PackedByteArray()
func blockers(source:Vector3,strength:float)->PackedByteArray:
	if strength<=0. or not source.is_finite() or not is_finite(strength):return PackedByteArray()
	var first=Vector3i(source.round())-Vector3i(6,6,6)
	var stamp=Vector4(first.x,first.y,first.z,minf(1.,strength))
	if stamp==header:return occupied
	var next=PackedByteArray()
	next.resize(16+144*4)
	for k in 4:next.encode_float(4*k,stamp[k])
	for z in 12:
		for x in 12:
			var top=valley.ground(first.x+x+.5,first.z+z+.5)
			var halves=clampi(roundi((top-first.y)*2.),0,24)
			next.encode_u32(16+4*(z*12+x),(1<<halves)-1)
	header=stamp
	occupied=next
	return occupied

var stronger=false
var regular=true

func setup(v,args):
	valley=v
	stronger="wet_floor" in args
	regular="empty_banks" not in args
	# Reserve the natural hollows first. Keep the remainder off settlement
	# plots, cultivated soil, exposed roads and bridge decks.
	for p in [Vector2(326,-70),Vector2(-429,-517),Vector2(-464,201),Vector2(-215,-425),Vector2(679,388),Vector2(256,-137)]:
		place(p,true)
	var rng=RandomNumberGenerator.new()
	rng.seed=512888
	for z in range(-733,748,32):
		for x in range(-882,1094,32):
			var p=Vector2(x+rng.randi_range(-6,6),z+rng.randi_range(-6,6))
			select(p)
			if p.distance_squared_to(current)<28.*28.:continue
			place(p,false)

func place(p:Vector2,hero):
	var tag=valley.kind(p.x,p.y)
	if tag not in [1,3,4,15] and not hero:return
	var y=valley.ground(p.x,p.y)
	var low=Vector2.ZERO
	var floor_y=y
	for d in [Vector2(-4,1),Vector2(1,4),Vector2(4,1),Vector2(1,-4)]:
		var height=valley.ground(p.x+d.x,p.y+d.y)
		if height<floor_y:
			low=d
			floor_y=height
	if not hero and y-floor_y>3.5:return
	var cell=Vector2i((p/32.).floor())
	if not bins.has(cell):bins[cell]=[]
	bins[cell].append(main.size())
	main.append(Vector3(p.x,y+1.42,p.y))
	var side=p+(low if low!=Vector2.ZERO else Vector2(-4,-3))
	edge.append(Vector3(side.x,floor_y+1.17,side.y))

func select(p:Vector2):
	var distance=INF
	var selected=-1
	var cell=Vector2i((p/32.).floor())
	for x in range(cell.x-1,cell.x+2):
		for z in range(cell.y-1,cell.y+2):
			var key=Vector2i(x,z)
			if not bins.has(key):continue
			for i in bins[key]:
				var pos=Vector2(main[i].x,main[i].z)
				var d=pos.distance_squared_to(p)
				if d<distance:
					distance=d
					selected=i
	current=Vector2.INF
	if selected<0:return
	bank.center_m=main[selected]
	pool.center_m=edge[selected]
	current=Vector2(bank.center_m.x,bank.center_m.z)

func follow(p:Vector2,volume,row,force:bool):
	if not regular:return
	if force or last.distance_squared_to(p)>.09:
		select(p)
		last=p
	var d=p.distance_to(current)
	if row.scatter>0.:
		# The bins are sparse, but opacity must change continuously even when
		# the camera is traversing a level road without a height update.
		var scatter=Vector3.ZERO
		if d<13.8:scatter=Vector3(current.x,current.y,row.scatter*(1.-smoothstep(10.8,13.8,d)))
		if force or scatter!=last_scatter:
			last_scatter=scatter
			volume._profile.near_scatter=scatter
	var strength=1.-smoothstep(9.4,12.9,d)
	if force or mix!=strength:
		mix=strength
		var source=Night if row.night else Day
		bank.extinction_per_meter=source.extinction_per_meter
		bank.scatter_multiplier=source.scatter_multiplier
		if stronger and row.night:
			bank.extinction_per_meter=.043
			bank.scatter_multiplier=Vector3(1.66,2.26,2.44)
			bank.radii_m=Vector3(8.8,2.6,9.6)
		else:bank.radii_m=source.radii_m
		volume.set_local_region(pool,mix*row.regions.x)
		volume.set_additional_local_region(bank,mix*row.regions.z)
