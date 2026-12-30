extends RefCounted
## Preserve signs facing the camera. On the reverse approach cut a shallow
## section along the walk, leaving the authored room reveal in charge inside.
const START := &"cp16_entry_start"
const END := &"cp16_entry_end"
const GLASS := &"cp16_outer"
const PAGE := 24.
var _pages := {}
var _last := {}
var _enabled := false

func bind(w) -> void:
	clear()
	if not w.compact or w.mode!="World" or "--cp16-old-entry" in w.args:return
	var houses=w.street.plan.settlement.at
	for b in w.valley.layout.buildings:
		# Custom tower and the two original stores own their view transitions.
		if b.id in ["Pine-T","SF-14","SF-15"]:continue
		var u=houses[b.id]
		var depth:float=b.d*.5
		var hall:bool=b.id.begins_with("SV-")
		var half_span:float=b.w*.5 if hall or b.id=="Mill-Y" else 5.
		var center:float=0. if hall or b.id=="Mill-Y" else u.entrance
		var site:=[u,depth,half_span,center,hall,b.id=="Mill-Y"]
		var a:Vector3=u.to_global(Vector3(center-half_span-1.,0.,depth))
		var z:Vector3=u.to_global(Vector3(center+half_span+1.,0.,depth+(14. if hall else 6.5)))
		if hall:
			a=u.to_global(Vector3(-half_span-10.,0.,-depth-10.))
			z=u.to_global(Vector3(half_span+10.,0.,depth+14.))
		var lo:=_page(a.min(z))
		var hi:=_page(a.max(z))
		for x in range(lo.x,hi.x+1):
			for y in range(lo.y,hi.y+1):
				var index:=Vector2i(x,y)
				if not _pages.has(index):_pages[index]=[]
				_pages[index].append(site)

func _page(at:Vector3) -> Vector2i:
	return Vector2i(floori(at.x/PAGE),floori(at.z/PAGE))

func set_enabled(on:bool) -> void:
	_enabled=on
	if not on:_release()

func frame(w) -> void:
	if not _enabled or _pages.is_empty():return
	if w.lens_id!=0:
		_release()
		return
	var feet:Vector3=w.street.player.showcase_display_position()
	var sites:Array=_pages.get(_page(feet),[])
	if sites.is_empty():
		_release()
		return
	var camera:Camera3D=w.camera
	var view:=camera.global_transform.affine_inverse()
	var start:=view*feet
	var old:=_last
	_last={}
	for site in sites:
		var u=site[0]
		var foot:Vector3=u.to_local(feet)
		var depth:float=site[1]
		var gap:=foot.z-depth
		var hall:bool=site[4]
		if absf(foot.y)>1.1:continue
		# Retain the side elevation only if Jade and the eye are both
		# outside that plane. The opposite wall may still hide the whole view.
		if hall:
			var side_gap:float=absf(foot.x)-site[2]
			var side_dot:float=u.global_basis.x.dot(camera.global_basis.z)*signf(foot.x)
			var weight:=smoothstep(.01,.44,side_gap)*(1.-smoothstep(6.,10.,side_gap))
			weight*=smoothstep(.06,.35,side_dot)*(1.-smoothstep(depth+6.,depth+10.,absf(foot.z)))
			if weight>0.:
				_publish(u,Vector4(start.x,start.y,start.z,depth),Vector4.ZERO,weight,true,old)
				continue
		if gap<=0. or gap>=(14. if hall else 6.5):continue
		var center:float=site[3]
		var side:=absf(foot.x-center)
		if side>=site[2]+1.:continue
		# The mill has a ticket office and two open loading bays.
		if site[5]:center=u.entrance if foot.x< -4.6 else -.75 if foot.x<3.1 else 6.85
		var facing:float=u.global_basis.z.dot(camera.global_basis.z)
		# A tall hall between Jade and the camera must still clear the full
		# view. Keep the wide legacy cut for side and rear approaches.
		if hall and facing<.08 and u.mat.get_shader_parameter("industrial_height")>6.:continue
		var amount:=smoothstep(.01,.73,gap)*(1.-smoothstep(11. if hall else 3.6,14. if hall else 6.5,gap))
		amount*=1.-smoothstep(maxf(1.,site[2]-2.5),site[2]+1.,side)
		# Once the porch starts the ordinary house reveal, hand it the
		# header and beams. Industrial awnings open before the hall does.
		if not hall:amount*=1.-smoothstep(.02,.25,u.cover.amount)
		if amount<=0.:continue
		# Hold the opening close to the actual direction of travel even
		# beside an offset doorway. Do not pivot across a distant jamb.
		var x:=move_toward(foot.x,center,minf(.45,.22*gap))
		var gate:Vector3=view*u.to_global(Vector3(x,0.,depth-.36))
		if camera.projection==Camera3D.PROJECTION_PERSPECTIVE:
			gate.x*=start.z/minf(-.01,gate.z)
			gate.y*=start.z/minf(-.01,gate.z)
		var back:=1.-smoothstep(-.47,.01,facing)
		var a:=Vector4(start.x,start.y,start.z,depth)
		var z:=Vector4(gate.x,gate.y,gate.z,amount*back)
		_publish(u,a,z,amount,hall,old)
	for u in old:_restore(u)

func _publish(u,a:Vector4,z:Vector4,amount:float,hall:bool,old:Dictionary) -> void:
	var state:=[a,z,amount]
	if not old.has(u) or old[u]!=state:
		u.param(START,a)
		u.param(END,z)
		if hall:
			u.param(GLASS,amount)
			u.glass_mat.set_shader_parameter(GLASS,amount)
	_last[u]=state
	old.erase(u)

func _restore(u) -> void:
	if not is_instance_valid(u):return
	u.param(START,null)
	u.param(END,null)
	if u.get_meta("cp14_id","").begins_with("SV-"):
		u.param(GLASS,null)
		u.glass_mat.set_shader_parameter(GLASS,null)

func _release() -> void:
	for u in _last:_restore(u)
	_last.clear()

func clear() -> void:
	set_enabled(false)
	_pages.clear()
