extends RefCounted
const FORD=[
	Vector2(665.5,390.5),Vector2(675.5,390.5),Vector2(682.5,390.5),
	Vector2(688.5,391.5),Vector2(691.5,391.5),Vector2(697.5,391.5)]
const END_X=826

static func soil_line(v):
	# The narrow walking path is absent from survey.lanes. Take the last
	# row above the wide ford apron, then follow the actual raster. Where
	# the shoulder widens, aim halfway between the two grass edges.
	var path=[FORD.back(),Vector2(700.5,393.5),Vector2(701.5,393.5)]
	for x in range(702,END_X+1):
		var rows=[]
		for z in range(394,435):
			if v.kind(x,z)==9:rows.append(z)
		if rows.is_empty() or rows.size()>3 or rows.back()-rows.front()+1!=rows.size():
			print("HEMLOCK missing or split dirt at x ",x," rows ",rows)
			return []
		# A shoulder can widen on the outside of a turn. Keep walking
		# on dry soil instead of following the new edge out and back.
		var mid=(rows.front()+rows.back()+1)*.5
		var prev=path.back().y
		var next=Vector2(x+.5,clampf(mid,prev-1.,prev+1.))
		if next.y<rows.front()+.5 or next.y>rows.back()+.5:
			print("HEMLOCK lost trail ",path.back()," to ",next)
			return []
		path.append(next)
	for p in path:
		if v.kind(p.x,p.y)!=9:
			print("HEMLOCK missing dry approach ",p)
			return []
	return path

static func to_gate(v,trail):
	for x in range(827,841):
		for z in range(426,434):
			if v.kind(x,z)==9:
				trail.append(Vector2(x+.5,z+.5))
				break

# Construct once per map, using the same approach as Jade's traversal test.
static func routes(v):
	if not v.survey.has("camp_trail"):return []
	var trail=soil_line(v)
	if trail.is_empty():return []
	to_gate(v,trail)
	var spine=PackedVector2Array(FORD.slice(0,-1)+trail)
	for p in v.survey.camp_trail:spine.append(Vector2(p[0],p[1]))
	var tracks=[spine]
	if not v.survey.has("canoe_trail"):return tracks
	var pier=PackedVector2Array([spine[-1],Vector2(830.,511.5)])
	for p in v.survey.canoe_trail:pier.append(Vector2(p[0],p[1]))
	pier.append(Vector2(696.5,455.5))
	tracks.append(pier)
	if v.redbud:
		var approach=PackedVector2Array()
		for p in preload("swing.gd").PATH:approach.append(Vector2(p[0],p[1]))
		approach.append(Vector2(805.5,499.))
		tracks.append(approach)
	return tracks
