extends RefCounted
const CountyHome=preload("../world/homestead.gd")
## Only allocated while browsing. Positions and draw ranges refer to the original building.
const CATEGORIES={"bedroom":"Phòng ngủ","living":"Phòng khách","kitchen":"Bếp","bath":"Phòng tắm","office":"Văn phòng","light":"Chiếu sáng","decor":"Trang trí","utility":"Gara & kỹ thuật","shop":"Thương mại","market":"Siêu thị","gas":"Trạm xăng"}
const UNIT=AABB(-Vector3.ONE*.5,Vector3.ONE)
var items={}
var ordered=[]
var uses={}
var data={"recent":[],"stars":[],"reviews":{},"captures":{}}
var directory
var nav
var buildings={}
var surfaces={}
var load_error=false

func setup(route,s):
	nav=route
	directory=nav.directory.path_join("furniture")
	var file=directory.path_join("reviews.json")
	if FileAccess.file_exists(file):
		var loaded=JSON.parse_string(FileAccess.get_file_as_string(file))
		if loaded is Dictionary and loaded.get("reviews") is Dictionary:data.merge(loaded,true)
		else:load_error=true
	buildings={"alder":s.plan.market,"finch":s.plan.station}
	for i in s.plan.homes.size():
		var obj=s.plan.homes[i]
		var key="cp12:"+obj.address if obj is CountyHome else "house"+str(i)
		buildings[key]=obj
	var names=nav.entries()
	for place in buildings:
		var b=buildings[place]
		for item in b.furniture_rows:
			var r=item.duplicate()
			r.b=b
			r.place=place
			r.building=names[place][1]
			r.uid=place+"/"+r.id+"/"+r.slot
			assert(not items.has(r.uid),r.uid)
			r.parts=[]
			r.boxes=[]
			var local_box
			var inverse=r.frame.affine_inverse()
			for span in r.bins.values():
				var mm=b.batch_nodes[span[4]].multimesh
				if span[5]!="" and not span[5] in r.parts:r.parts.append(span[5])
				for i in range(span[0],span[1]):
					var t=mm.get_instance_transform(i)
					r.boxes.append([t.affine_inverse(),span[3]])
					var a=inverse*t*UNIT
					local_box=a if local_box==null else local_box.merge(a)
			for pane in r.glass:
				local_box=local_box.merge(inverse*pane.transform*pane.get_aabb())
			r.bounds=local_box
			r.center=r.frame*local_box.get_center()
			# Floor is presentation metadata. Keep the original feedback key
			# even when the same furniture appears on two different storeys.
			if place=="cp12:SV-T":
				# A tall casing belongs to the machine floor even if its
				# centre sits several metres above the observation bridge.
				var above=r.bins.values().any(func(span):return span[3] in ["decor_up","story_shift","up"])
				r.floor=2 if above else 1
			else:r.floor=2 if has_upper(place) and r.center.y>=3.2 else 1
			if r.room=="":r.room=room_at(place,r.center,r.floor)
			if place=="alder" and r.id=="creek.cooler":r.room="Gian hàng"
			if place=="house0" and r.slot in ["seat-a","seat-b"]:r.room="Bếp"
			r.search=nav.lab.workbench.folded(" ".join([r.title,r.uid,r.variant,r.room,r.building,CATEGORIES[r.category],r.category]))
			items[r.uid]=r
			if not uses.has(r.id):uses[r.id]=[]
			uses[r.id].append(r.uid)
	ordered=items.keys()
	ordered.sort_custom(func(a,b):return order(a)<order(b))

func has_upper(place):
	var b=buildings[place]
	return place=="cp12:SV-T" or b.get("high_field")!=null

func level_anchor(place,level):
	if place=="cp12:SV-T" and level==2:return Vector3(0.,6.,11.6)
	return Vector3(0.,3.2*(level-1),0.)

func level_extent(place,level):
	if place=="cp12:SV-T" and level==2:return 13.
	if place.begins_with("cp12:SV-") or place=="cp12:Mill-M":
		var b=buildings[place]
		return maxf(b.width*1.86,b.depth*2.85)
	return {"alder":26.,"finch":14.}.get(place,15.)

func order(uid):
	var a=items[uid]
	var site="rural%02d"%int(a.place.trim_prefix("house")) if a.place in ["house9","house10","house11","house12"] else a.place
	return str(site,a.floor,int(a.category=="light"),a.room,a.title,uid)

func room_at(place,p,level):
	if place.begins_with("house") or place.begins_with("cp12:"):
		var b=buildings[place]
		var old=b.floor_index
		b.floor_index=level-1
		var title=b.room(p)
		b.floor_index=old
		return title
	if place=="finch":
		if p.z>4:return "Sân bơm" if p.z>10 else "Sân trước"
		if p.z< -4:return "Sân sau"
		if p.z< -1 and p.x>4.5:return "Phòng tắm"
		return "Cửa hàng"
	if p.z>=10:return "Sân trước"
	if p.z> -4.4:return "Gian hàng"
	if p.x< -6:return "Kho"
	if p.x<1.4:return "Nhân viên"
	if p.x<6.2:return "Văn phòng"
	return "Phòng tắm" if p.x<10 else "Kỹ thuật"

func save():
	if load_error:return false
	var path=directory.path_join("reviews.json")
	if not nav.save_view(path+".tmp",data):return false
	return DirAccess.rename_absolute(path+".tmp",path)==OK

func visit(r):
	data.recent.erase(r.uid)
	data.recent.push_front(r.uid)
	if data.recent.size()>20:data.recent.pop_back()

func key(r,target):
	return ["model/"+r.id,"variant/"+r.id+"/"+r.variant,"instance/"+r.uid,"layout/"+r.uid][target]

func review(r,target):
	return data.reviews.get(key(r,target),{"note":"","status":0,"target":target,"uid":r.uid})

func status(r):
	var result=0
	for i in 4:result=maxi(result,int(review(r,i).status))
	return result

func hit(camera,pos,place,level):
	var b=buildings[place]
	var a=b.to_local(camera.project_ray_origin(pos))
	var d=b.global_basis.inverse()*camera.project_ray_normal(pos)
	var best=INF
	var picked=""
	for r in items.values():
		if r.place!=place or r.floor!=level:continue
		var f=r.frame.affine_inverse()
		if r.bounds.intersects_ray(f*a,f.basis*d)==null:continue
		for box in r.boxes:
			if not b.layers[box[1]].visible:continue
			if box[1] in ["roof","ceiling"] and b.cover.hidden:continue
			if box[1]=="canopy" and b.canopy.hidden:continue
			if box[1]=="up" and level==1 and b.low:continue
			var t=box[0]
			var p=t*a
			var v=t.basis*d
			var point=UNIT.intersects_ray(p,v)
			if point==null:continue
			var dist=(point-p).length_squared()/v.length_squared()
			if dist<best:
				best=dist
				picked=r.uid
	return picked

func mesh_for(b,span):
	return [b.cube,b.chamfer,b.card][span[2]] if span[2]<3 else b.shape(span[2])

func stats(r):
	var b=r.b
	var materials=[]
	var counts=[0,0]
	var locs=[]
	var textures={}
	for uid in uses[r.id]:
		var site=items[uid].building
		if not site in locs:locs.append(site)
	for span in r.bins.values():
		var node=b.batch_nodes[span[4]]
		var mat=node.material_override
		if not mat in materials:materials.append(mat)
		for tex in ["patterns","plates","stitch"]:
			var atlas=mat.get_shader_parameter(tex)
			if atlas:textures[tex]=str(atlas.get_width()," × ",atlas.get_height())
		add_mesh(mesh_for(b,span),span[1]-span[0],counts)
	for glass in r.glass:
		if not glass.material_override in materials:materials.append(glass.material_override)
		add_mesh(glass.mesh,1,counts)
	var collider=[]
	for i in range(r.first,r.last):collider.append(b.solid.get_child(i).shape.get_class())
	return {"id":r.id,"instance":r.uid,"variant":r.variant,"title":r.title,"category":r.category,"building":r.building,
		"floor":r.floor,"room":r.room,"source":r.source,"dimensions_m":nav.vec(r.get("measured",r.bounds).size),"center_world":nav.vec(b.to_global(r.frame*r.get("measured",r.bounds).get_center())),
		"triangles":counts[0],"vertices":counts[1],"materials":materials.size(),"bindings":textures,"collision":collider,
		"lod":"Chi tiết · khối xa" if r.place.begins_with("house") or r.place.begins_with("cp12:") else "Chi tiết","uses":uses[r.id].size(),"sites":locs,
		"components":r.parts,"submitted":"assembly / full detail, before visibility filters"}

func add_mesh(mesh,count,counts):
	if not surfaces.has(mesh):
		var arr=mesh.surface_get_arrays(0)
		surfaces[mesh]=[(arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX]!=null else arr[Mesh.ARRAY_VERTEX].size())/3,arr[Mesh.ARRAY_VERTEX].size()]
	for j in 2:counts[j]+=surfaces[mesh][j]*count
