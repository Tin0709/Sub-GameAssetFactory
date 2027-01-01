extends RefCounted
## A viewing aid for the one or two crowns between the walker and
## the lens. Reuse the stand's geometry. A veil never casts a shadow.
const Veil=preload("tree_veil.gdshader")
var mode:=0
var layers:Dictionary={}
var attached:Dictionary={}
var at:=Vector3.INF
var axis:=Vector3.ZERO
var count:=0

func bind(w,sources):
	for i in 9:
		if "cp16-veil-%d"%i in w.args:mode=i
	if mode<=0:return
	for i in sources.size():
		var mat=sources[i]
		var shell=ShaderMaterial.new()
		shell.shader=Veil
		shell.set_shader_parameter("atlas_tree",i!=0)
		shell.set_shader_parameter("mode",mode)
		var keys=[["leaf_print","leaf_print"],["leaf_fringe","spray"]] if i==0 else [
			["tips","oak_tips"],["has_tips","has_tips"],["atlas","atlas"],["lift","oak_lift"]]
		for key in keys:
			shell.set_shader_parameter(key[0],mat.get_shader_parameter(key[1]))
		layers[mat]=shell

func clear():
	for batch in attached:
		if is_instance_valid(batch) and batch.material_overlay==attached[batch]:
			batch.material_overlay=null
	attached.clear()
	count=0
	at=Vector3.INF

func visit(root:Vector3,axes:Basis)->bool:
	var d:=axes*(root-at)
	return d.z> -1.6 and absf(d.x)<3.55 and d.y<1.9 and d.y> -15.

func frame(w,enabled:bool,sun:float,crowding:float):
	if mode==0:return
	if not enabled or w.lens_id!=0 or (mode>=4 and crowding>=.78):
		if at.is_finite():clear()
		return
	var flora=w.valley.flora
	var pos:Vector3=w.street.player.global_position
	var camera:Basis=w.camera.global_basis
	var lead=flora.canopy_mat.get_shader_parameter(&"sight_lead")
	for layer in layers.values():
		layer.set_shader_parameter(&"feet",pos)
		layer.set_shader_parameter(&"motion",lead if lead is Vector3 else Vector3.ZERO)
		layer.set_shader_parameter(&"openness_sun",sun)
		layer.set_shader_parameter(&"thicket",crowding)
	if at.is_finite() and at.distance_squared_to(pos)<.49 and axis.distance_squared_to(camera.z)<.001:return
	at=pos
	axis=camera.z
	var next:Dictionary={}
	var axes:=camera.transposed()
	var center:=Vector2(pos.x,pos.z)
	var start:=Vector2i(((center-Vector2(24,24))*.02).floor())
	var end:=Vector2i(((center+Vector2(24,24))*.02).floor())
	var keys:Array[Vector2i]=[]
	for iz in range(start.y,end.y+1):
		for ix in range(start.x,end.x+1):
			var key:=Vector2i(ix,iz)*50
			keys.append(key)
			# Downtown stands are grouped by four lots around a common centre.
			if abs(key.x)>150 or abs(key.y)>200:continue
			var street:Vector2i=Vector2i((Vector2(key)*.01).floor())*100+Vector2i(25,25)
			if not keys.has(street):keys.append(street)
	for key in keys:
		var cluster=flora.active.get(key)
		if not cluster:continue
		for n in cluster.get_children():
			if not n is MultiMeshInstance3D or not n.multimesh:continue
			var mat=n.material_override
			if not mat and n.multimesh.mesh:mat=n.multimesh.mesh.surface_get_material(0)
			if not layers.has(mat) or (n.material_overlay and not attached.has(n)):continue
			var near:=false
			if flora.viewer and flora.viewer.batches_by_tree.has(n):
				for t:Transform3D in flora.viewer.batches_by_tree[n][1]:
					if visit(t.origin,axes):
						near=true
						break
			else:
				# The untracked street and orchard batches are still indexed
				# by source mesh. Do not pull an instance buffer off the GPU.
				var model:int=flora.variants.find(n.multimesh.mesh)
				if model<0:continue
				for t:Transform3D in flora.catalog.get(key,{}).get(model,[]):
					if visit(t.origin,axes):
						near=true
						break
			if near:next[n]=layers[mat]
	for n in w.daylight.review.stands._small:
		if n.mesh and n.is_visible_in_tree() and visit(n.global_position,axes) and (not n.material_overlay or attached.has(n)):
			var surface=n.get_active_material(0)
			if layers.has(surface):next[n]=layers[surface]
	for n in attached:
		if not next.has(n) and is_instance_valid(n) and n.material_overlay==attached[n]:n.material_overlay=null
	for n in next:
		if next[n]!=attached.get(n):n.material_overlay=next[n]
	attached=next
	count=next.size()
