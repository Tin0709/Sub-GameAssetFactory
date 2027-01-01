extends RefCounted
## Two park paths pass through one uninterrupted CP14 rail apiece.
## Keep both original ends and the sector/page instance counts intact.
const TownKit=preload("../cp14/town_kit.gd")
const CLEARANCE:=.40

class Cut:
	var original:CollisionShape3D
	var full:BoxShape3D
	var center:Transform3D
	var left:float
	var right:float
	var extra:CollisionShape3D

	func _init(wall:CollisionShape3D,a:float,b:float):
		original=wall
		full=wall.shape
		center=wall.transform
		left=a
		right=full.size.x-b

	func _wing(part:CollisionShape3D,length:float,side:float) -> void:
		# Include the end posts. Never scale the static body's transform.
		var box:=BoxShape3D.new()
		box.size=Vector3(length+.143,full.size.y,full.size.z)
		part.shape=box
		part.transform=center.translated_local(Vector3.RIGHT*(side*(full.size.x-length)*.5))

	func set_enabled(on:bool) -> void:
		if not is_instance_valid(original) or on==is_instance_valid(extra):return
		if on:
			_wing(original,left,-1.)
			extra=CollisionShape3D.new()
			_wing(extra,right,1.)
			original.get_parent().add_child(extra)
		else:
			original.transform=center
			original.shape=full
			extra.free()
			extra=null

static func capture(plan,first:int,survey,boxes:Array) -> Array:
	# Rebuild only the two source rails in the existing scratch kit.
	# Preserve CP14's integer post spacing when looking up its transforms.
	var kit:=TownKit.new()
	kit.a=survey
	kit.p=survey
	var cuts:=[]
	var sectors:Array=plan.sectors.keys()
	# Oak's east walk (north/south rail), then the green's north walk.
	for r in [[532.7,471,15,true,false,473.2,475.2],[475,324.3,14,false,true,481,483]]:
		var start:int=survey.pieces.size()
		kit.rail(r[0],r[1],r[2],r[3],r[4])
		var src:Array=survey.pieces.slice(start)
		var wall:CollisionShape3D=survey.solid.get_child(-1)
		var origin:float=r[1] if r[3] else r[0]
		var a:float=r[5]-origin-CLEARANCE
		var b:float=r[6]-origin+CLEARANCE
		var target:=_barrier(plan,wall)
		if not target:continue
		var edits:=_split(plan,first,sectors,src,survey.frame,a,b,r[2])
		if edits.is_empty():continue
		boxes.append_array(edits)
		cuts.append(Cut.new(target,a,b))
	return cuts

static func _barrier(plan,wall:CollisionShape3D) -> CollisionShape3D:
	for i in range(plan.get_meta("walk_first"),plan.get_meta("walk_last")):
		var part:CollisionShape3D=plan.solid.get_child(i)
		if part.transform==wall.transform and part.shape is BoxShape3D and part.shape.size==wall.shape.size:
			return part
	return null

static func _split(plan,first:int,sectors:Array,src:Array,frame:Transform3D,a:float,b:float,length:float) -> Array:
	# Each post owns a cap. Reuse one post/cap pair as the two short
	# rails. Spread the remaining posts across both sides of the gap.
	var posts:=int(src.size()/2)-1
	var spans:=posts-3
	if spans<2 or a<=0. or b>=length:return []
	var left:=clampi(roundi(spans*a/(a+length-b)),1,spans-1)
	var slots:=[]
	for t:Transform3D in src:
		var cell:=Vector3i(floori(t.origin.x/32.),0,floori(t.origin.z/32.))
		var row:Array=plan.sectors.get(cell,[])
		var j:=row.find(t)
		if j<0 or j%2!=0:return []
		slots.append([first+sectors.find(cell),j/2,t,row[j+1]])
	var edits:=[]
	for i in posts:
		if i==left+1:continue
		var u:=a*i/left if i<=left else lerpf(b,length,float(i-left-2)/(spans-left))
		for k in 2:
			var old:Array=slots[2*i+k]
			var piece:Transform3D=old[2]
			piece.origin=frame*Vector3(u,piece.origin.y,0.)
			if piece!=old[2]:edits.append([old[0],old[1],old[2],piece])
	for k in 2:
		var beam:Array=slots[2*posts+k]
		var spare:Array=slots[2*(left+1)+k]
		var t:Transform3D=beam[2]
		var short:=t.scaled_local(Vector3(a/length,1.,1.))
		short.origin-=frame.basis.x*((length-a)*.5)
		var long:=t.scaled_local(Vector3((length-b)/length,1.,1.))
		long.origin+=frame.basis.x*(b*.5)
		edits.append([spare[0],spare[1],spare[2],short,spare[3],beam[3]])
		edits.append([beam[0],beam[1],beam[2],long])
	return edits
