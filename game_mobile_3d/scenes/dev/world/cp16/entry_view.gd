extends RefCounted
## Clear only scenery crossing Jade in the follow camera. Inside the
## building the authored room and storey reveals retain control.
const START := &"cp16_entry_start"
const END := &"cp16_entry_end"
const EAVE := &"cp16_entry_eave"
const GLASS := &"cp16_outer"
const PANE := &"cp16_hall_pane"
const House := preload("res://scenes/dev/world/homestead.gd")
# An unfitted hall can have a null upper material until streaming.
const TwoFloors := preload("res://scenes/dev/world/hall_house.gd")
const PAGE := 24.
const HALL_REACH := 26.
const REACH := 7.5
var _pages := {}
var _last := {}
var _porch := {}
var _fronts:Dictionary={}
var _aperture:=0
var _turbine
var _hall_pane:=0
var _door_study:=0
var _focus:=0
var _edges:Dictionary={}
# Left/right ends, overhang and trim height in the builder's local frame.
# The loading shed has no door leaf. Its standing seam roof spans three bays.
const FRONT_EDGES:={
	"SF-12":Vector4(-7.67,7.67,.56,4.27),
	"Mill-Y":Vector4(-10.96,-4.24,2.24,2.97),
	"Mill-L":Vector4(-4.46,4.46,2.44,3.54),
	"SV-A":Vector4(-3.6,3.6,2.84,3.49),
	"Farm-S":Vector4(-3.92,3.92,1.47,3.29),
	"SF-04":Vector4(-16.02,7.5,2.91,3.39),
	"SF-02":Vector4(-5.68,5.68,2.58,2.80)
}
const CANOPIES:={
	# Half span, extent of the letter board, lowest trim.
	"Mill-M":Vector3(4.83,4.80,2.59),
	"Mill-L":Vector3(4.51,2.41,2.58),
	"Mill-B":Vector3(3.41,2.27,2.39)
}
var _bays:Dictionary={}
# Measured projecting galleries whose authored cover includes the apron.
const VERANDAS:={"SF-04":2.97,"SF-02":2.71,"SF-10":2.74,"SV-A":2.84}
var _enabled := false

func bind(w) -> void:
	clear()
	if not w.compact or w.mode!="World" or "--cp16-old-entry" in w.args:return
	_aperture=18
	_focus=7
	for mode in [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15]:
		if "cp16-focus-%d"%mode in w.args:_focus=mode
	# Bay 21 is the normal SV-T window. Older comparisons keep the
	# original industrial aisle. Bay 23 also opens the masonry sill.
	_hall_pane=2 if "cp16-bay23" in w.args else 1
	for trial in range(19):
		if "cp16-bay%d"%trial in w.args:
			_aperture=trial
			_hall_pane=0
	if _aperture==18 and _hall_pane==1 and "cp16-early-roof" not in w.args:
		_door_study=7
		for trial in [0,1,2,5,6]:
			if "cp16-door-study-%d"%trial in w.args:_door_study=trial
		# The existing hall switch belongs only to SV-T. Reuse its normal
		# on/off and teardown path. Keep the original pane on demand.
		if "cp16-glass-0" not in w.args and "cp16-bay21" not in w.args:_hall_pane=5
		for trial in [1,2,3,4]:
			if "cp16-glass-%d"%trial in w.args:_hall_pane=2+trial
	var houses=w.street.plan.settlement.at
	for b in w.valley.layout.buildings:
		# Custom tower and the two original stores own their view transitions.
		if b.id in ["Pine-T","SF-14","SF-15"]:continue
		var u=houses[b.id]
		var depth:float=b.d*.5
		var hall:bool=b.id.begins_with("SV-")
		var half_span:float=b.w*.5
		var porch:float=u.spec[6][2] if not hall and u is House and u.upper==null else 0.
		if b.id in VERANDAS and not "cp16-early-roof" in w.args:
			porch=VERANDAS[b.id]
			_fronts[u]=depth
		if b.id in CANOPIES:_bays[u]=CANOPIES[b.id]
		if _aperture>=14 and (u is TwoFloors or _bays.has(u)):
			_fronts[u]=depth
			if u is TwoFloors:porch=0.
		if _hall_pane and b.id=="SV-T":_turbine=u
		if _door_study:
			if FRONT_EDGES.has(b.id):_edges[u]=FRONT_EDGES[b.id]
			elif u is House and not u is TwoFloors and b.id in House.LOTS:
				var deck:Array=u.spec[6]
				_edges[u]=Vector4(-deck[0]-.28,deck[1]+.28,deck[2]+.25,2.81)
		var site:=[u,depth,half_span,hall,porch]
		var margin:=HALL_REACH if hall else REACH
		var a:Vector3=u.to_global(Vector3(-half_span-margin,0.,-depth-margin))
		var z:Vector3=u.to_global(Vector3(half_span+margin,0.,depth+margin))
		var lo:=_page(a.min(z))
		var hi:=_page(a.max(z))
		for x in range(lo.x,hi.x+1):
			for y in range(lo.y,hi.y+1):
				var index:=Vector2i(x,y)
				if not _pages.has(index):_pages[index]=[]
				_pages[index].append(site)

func _page(at:Vector3) -> Vector2i:
	return Vector2i(floori(at.x/PAGE),floori(at.z/PAGE))

static func _on_plane(point:Vector3,feet:Vector3,perspective:bool) -> Vector2:
	var scale:=feet.z/minf(-.01,point.z) if perspective else 1.
	return Vector2(point.x*scale-feet.x,point.y*scale-feet.y)

func _edge_projection(u,foot:Vector3,gap:float,axes:Basis,start:Vector3,perspective:bool) -> Vector3:
	# Project the *line* along the lip onto the plane through the feet.
	# The shortest exit is perpendicular to that line in the image.
	var lip:Vector4=_edges[u]
	var id:String=u.get_meta("cp14_id","")
	var main:=Vector2(.51,3.16)
	if id=="Mill-Y":main=Vector2(.65,4.48)
	elif id=="SV-A":main=Vector2(.22,4.39)
	elif id=="SF-04":main=Vector2(3.43,4.82)
	var ray_x:=foot.x+axes.x.z*(lip.w-foot.y)/maxf(.2,axes.y.z)
	var margin:=minf(ray_x-lip.x,lip.y-ray_x)
	var trim:=main.lerp(Vector2(lip.z,lip.w),smoothstep(-.84,.44,margin))
	var point:=start+axes.z*(trim.x-gap)+axes.y*(trim.y-foot.y)
	var edge:=_on_plane(point,start,perspective)
	var tangent:=_on_plane(point+axes.x,start,perspective)-edge
	var normal:=tangent.orthogonal().normalized()
	if normal.dot(Vector2(axes.z.x,axes.z.y))<0.:normal=-normal
	return Vector3(normal.x,normal.y,edge.dot(normal))

func _hall_crossing(foot:Vector3,eye:Vector3,width:float,depth:float) -> float:
	# Clip the sightline to the four walls. A rear approach can still
	# miss the entire building when looking past its nearest corner.
	var ray:=Vector2(eye.x-foot.x,eye.z-foot.z)
	var distance:=ray.length()
	ray=ray.normalized()
	if absf(ray.x)<.0001:ray.x=.0001
	if absf(ray.y)<.0001:ray.y=.0001
	var center:=-Vector2(foot.x,foot.z)/ray
	var span:=Vector2(width,depth)/ray.abs()
	var enter:=maxf(0.,maxf(center.x-span.x,center.y-span.y))
	var leave:=minf(distance,minf(center.x+span.x,center.y+span.y))
	return smoothstep(-4.8,.8,leave-enter)

func set_enabled(on:bool) -> void:
	if on!=_enabled:
		if is_instance_valid(_turbine):
			_turbine.mat.set_shader_parameter(PANE,_hall_pane if on else null)
		for u in _fronts:
			if is_instance_valid(u):u.porch_sill=_fronts[u]+.09 if on else INF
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
		var hall:bool=site[3]
		if absf(foot.y)>1.1:continue
		var side_gap:float=absf(foot.x)-site[2]
		var end_gap:=absf(foot.z)-depth
		var outside:=maxf(side_gap,end_gap)
		var front:=gap>=side_gap and foot.z>0.
		var porch:float=site[4]
		var gallery:bool=hall and porch>0. and front
		var hold:=0.
		var amount:=0.
		if hall and not gallery:
			amount=smoothstep(.01,.57,outside)*(1.-smoothstep(21.,HALL_REACH,outside))
		else:
			if outside>=REACH:continue
			if porch>.1 and gap>-.91 and side_gap<.0:
				hold=smoothstep(-.91,.05,gap)*smoothstep(0.,.5,-side_gap)
				if _aperture>=6 and u is House and u.upper==null and (_aperture<14 or not _bays.has(u)):
					# Restore the roof from the rear of the home towards its
					# drip line while someone crosses the open porch.
					hold*=smoothstep(-.35,porch+.39,gap) if _aperture<8 else smoothstep(-.15,porch+.17,gap)
				elif _aperture>=16 and _bays.has(u):
					hold=smoothstep(-.73,1.02,gap) if _aperture==16 else smoothstep(-.37,1.83,gap)
					if _aperture==18:hold=smoothstep(-.67,1.82,gap)*smoothstep(.0,.53,-side_gap)
			amount=maxf(hold,smoothstep(.01,.41,outside))*(1.-smoothstep(5.,REACH,outside))
		if amount<=0.:continue
		# Open toward the nearest edge on reverse approaches, or when
		# standing under a projecting porch on the camera side.
		var side:=side_gap>end_gap
		var axis:Vector3=u.global_basis.x*signf(foot.x) if side else u.global_basis.z*signf(foot.z)
		var projected:Vector3=view.basis*axis
		var across:=1.-smoothstep(-.45,.01,projected.z)
		var out:=Vector2(projected.x*.78,projected.y).normalized()
		var reach:=across*(1.-smoothstep(2.5,4.8,outside))*2.5
		var covered:=0.
		if hall and not gallery:
			reach=-across*_hall_crossing(foot,u.to_local(camera.global_position),site[2],depth)
			covered=-reach*(1.-smoothstep(.74,2.7,outside))
		else:
			# Leave room to read the ground when under a deep overhang.
			# Taper back to the silhouette where only a toe crosses the edge.
			var lip:=maxf(.55,porch) if front else .55
			covered=across*(1.-smoothstep(2.+lip,2.6+lip,outside))
			if front and hold>0.:
				var under:=smoothstep(.18,1.21,porch-gap)*hold
				reach=maxf(reach,2.24*under)
				covered=maxf(covered,under)
		if _aperture>0 and not hall and projected.z>0. and (porch<.1 or gap>porch-.41):reach=0.
		if _aperture>=12 and front and porch>.1 and u is House and u.upper==null:
			# The roof needs an escape route, but the planting behind
			# the last post belongs below it once Jade reaches the path.
			var clear:=smoothstep(porch-.06,porch+1.63,gap)
			covered*=1.-clear*(.69 if _aperture==12 else .94)
		if _aperture==15 and front and porch>.1 and u is House and not _bays.has(u):
			# A tall porch viewed from behind can hide the step even
			# as the actor walks beyond it. Keep a longer open throat.
			var far_side:=smoothstep(.28,.73,across)
			var walk:=1.-smoothstep(porch+.68,porch+2.85,gap)
			covered=maxf(covered,.62*far_side*walk)
			reach=maxf(reach,far_side*walk*2.6)
		var drip:=Vector4.ZERO
		var study_lens:=0
		if _door_study and front and gap>0. and side_gap<0. and projected.z<-.05 and _edges.has(u):
			# A reverse view can hide the pavement even when the doorway
			# is off to one side. Keep the ground-level posts and vehicles.
			var axes:Basis=view.basis*u.global_basis
			var lip:=_edge_projection(u,foot,gap,axes,start,camera.projection==Camera3D.PROJECTION_PERSPECTIVE)
			var shade:=smoothstep(-.5,.88,lip.z)
			var cross:=across*smoothstep(.0,.82,-side_gap)*smoothstep(.0,.52,gap)
			if _door_study>=5:
				# Wide service aprons can expose both supports as a unit.
				# Keep the shorter notch for domestic porches and marquees.
				var broad:=_door_study==5 or (_door_study==7 and (hall or (porch<=.1 and not _bays.has(u))))
				var edge:=smoothstep(-1.48,.18,lip.z)
				if _focus==1 or _focus>=3:edge=smoothstep(-.18,.55,lip.z)
				if _focus==2:edge=smoothstep(-.42,.24,lip.z)
				drip=Vector4(lip.x,lip.y,-1. if broad else 1.,cross*edge)
			else:
				out=out.lerp(Vector2(lip.x,lip.y),cross).normalized()
				# The material stretches the opening by 1.48 in this plane.
				reach=lerpf(reach,clampf((lip.z+.28)/1.48,0.,2.48),cross)
				covered=lerpf(covered,shade*.92,cross)
				study_lens=11 if _door_study==1 else 10
		var eave:=Vector4(out.x,out.y,reach,hold)
		var a:=Vector4(start.x,start.y,start.z,depth)
		var z:=Vector4(foot.x,covered,foot.z,amount*(1.-across) if front else 0.)
		_publish(u,a,z,eave,amount,hall,old,study_lens,drip)
	for u in old:_restore(u)

func _publish(u,a:Vector4,z:Vector4,eave:Vector4,amount:float,hall:bool,old:Dictionary,study_lens:int,drip:Vector4) -> void:
	var state:=[a,z,eave,amount]
	if _door_study:state.append(study_lens)
	if _door_study>=5:state.append(drip)
	if not old.has(u) or old[u]!=state:
		if _door_study>=5:u.param("cp16_drip",drip)
		u.param(START,a)
		u.param(END,z)
		u.param(EAVE,eave)
		var lens:=_aperture
		if lens>=5:
			if _bays.has(u):lens=18 if _aperture==18 else 5
			elif not u is House or lens==5 or u.upper!=null:lens=2
		if _aperture:u.param("cp16_bay",study_lens if study_lens else lens)
		if _aperture>=3 and _bays.has(u):
			var span:Vector3=_bays[u]
			var gap:=z.z-a.w
			var crossing:=1.-smoothstep(span.x-.42,span.x+1.51,absf(z.x))
			var apron:=smoothstep(-.6,.18,gap)*(1.-smoothstep(span.y+.48,span.y+2.16,gap))
			if _aperture>=4:
				# A west-facing portico can obscure an actor just beyond
				# the fascia. Carry the reveal a little past the threshold.
				apron=smoothstep(-.57,.46,gap)*(1.-smoothstep(span.y+1.2,span.y+2.4,gap))
			if _aperture==18:
				var offset:=.49 if z.w>.1 else -.54
				apron*=1.-smoothstep(span.y-offset-.39,span.y-offset+.34,gap)
			elif _aperture>=16 and eave.z<.01:
				apron*=1.-smoothstep(span.y-.73,span.y+.12,gap)
			u.param("cp16_canopy",Vector4(span.x,span.y,span.z,apron*crossing))
		if hall:
			if _focus:u.param("cp16_focus",_focus)
			u.param(GLASS,amount)
			var pane_reach:=eave.z*.54 if u==_turbine and z.z < -a.w else eave.z
			if _focus>=3 and z.z < -a.w:
				var rear:=smoothstep(.16,.94,-eave.z)*smoothstep(.02,.91,-a.w-z.z)
				if _focus>=7:rear=smoothstep(.04,.52,-eave.z)*smoothstep(.0,.19,-a.w-z.z)
				pane_reach=lerpf(pane_reach,-2. if _focus>=5 else 0.,rear)
			u.glass_mat.set_shader_parameter(GLASS,amount*minf(1.,1.+pane_reach))
	if eave.w>0. and u.cover.hidden:
		if not _porch.has(u):
			# The porch activates the room controller before Jade passes
			# through the door. Draw its existing casters until that point.
			for batch in u.cover.batches:batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			_porch[u]=true
	else:_release_roof(u)
	_last[u]=state
	old.erase(u)

func _release_roof(u) -> void:
	if not _porch.erase(u) or not is_instance_valid(u) or not u.cover.hidden:return
	for batch in u.cover.batches:batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

func _restore(u) -> void:
	_release_roof(u)
	if not is_instance_valid(u):return
	u.param(START,null)
	u.param(END,null)
	u.param(EAVE,null)
	if _door_study>=5:u.param("cp16_drip",null)
	if _aperture:u.param("cp16_bay",null)
	if _bays.has(u):u.param("cp16_canopy",null)
	if u.get_meta("cp14_id","").begins_with("SV-"):
		if _focus:u.param("cp16_focus",null)
		u.param(GLASS,null)
		u.glass_mat.set_shader_parameter(GLASS,null)

func _release() -> void:
	for u in _last:_restore(u)
	_last.clear()

func clear() -> void:
	set_enabled(false)
	_door_study=0
	_edges.clear()
	_turbine=null
	_fronts.clear()
	_bays.clear()
	_pages.clear()
