extends RefCounted
## CP14 changes plots only. Original builders and their furniture keys stay
## in source order so the Inspector and the District streamer agree on IDs.
const Gardens=preload("garden_sites.gd")
const Lots=preload("../homestead.gd")
const Factory=preload("../lot_factory.gd")
const Home=preload("../../architecture/creek/residential.gd")
const Shop=preload("settlement_shop.gd")
const ORIGINALS=[
	Home, Home, Home, preload("../../architecture/creek/pine_hollow.gd"),
	preload("../engine_house.gd"), Shop, Shop, Shop,
	preload("../../architecture/creek/church.gd"),
	preload("../../architecture/creek/farmhouse.gd"),
	preload("../../architecture/creek/red_barn.gd"),
	preload("settlement_shed.gd"),
	preload("../../architecture/creek/mercer.gd")
]
var at:Dictionary={}

func garden_enabled(id):
	var args=OS.get_cmdline_user_args()
	return Gardens.SITES.has(id) and "--original-main-street" not in args and "--prior-gardens" not in args


func build(p,layout:Dictionary)->void:
	var plots={}
	for r in layout.buildings:
		assert(not plots.has(r.id),"Duplicate CP14 parcel "+r.id)
		plots[r.id]=r
	p.add_child(p.outbreak)
	p.outbreak.hide()
	p.market=preload("../../architecture/creek/alder.gd").new()
	p.station=preload("settlement_finch.gd").new()
	_place(p,p.market,plots["SF-14"])
	p.market.build()
	_place(p,p.station,plots["SF-15"])
	p.station.build()
	for i in ORIGINALS.size():
		var id="SF-%02d"%(i+1)
		var b=Gardens.create_home(id) if garden_enabled(id) else ORIGINALS[i].new()
		if i==3:b.county_walk=true
		if i==11:b.county_access=true
		_place(p,b,plots[id])
		b.build(i)
		p.homes.append(b)

	# Preserve the CP11 survey's alternating Mill/Laurel order without
	# acquiring the old geography, roads or old world positions.
	var ids=[]
	for i in 5:ids.append_array(["Mill-%d"%i,"Laurel-%d"%i])
	for i in 10:ids.append("Elm-%d"%i)
	for i in 8:ids.append("Ridge-%d"%i)
	for row in Lots.BLOCKS+Lots.CIVIC_SITES+[Lots.MEDICAL_SITE]:ids.append(row[0])
	var flags=OS.get_cmdline_user_args()
	var trays=not ("open_gardens" in flags or "box_rows" in flags or "box_tray" in flags)
	for id in ids:
		var b=Gardens.create_home(id) if garden_enabled(id) else Factory.create(id)
		_place(p,b,plots[id])
		b.leaf_trays=trays
		if id=="Mill-Y":b.shipping="bare_briar" not in flags
		b.build_lot(id,true)
		p.yards.append([id,Vector2(b.position.x,b.position.z),b,p.pool.size()])
		p.pool.append(b)
	p.community=at["Mill-M"]
	assert(at.size()==92 and at.size()==plots.size(),"Incomplete CP14 building catalogue")
	var edge=0. if "round_hole" in flags else .724
	for m in [p.market,p.station]:
		m.mat.set_shader_parameter("player_edge",edge)
		m.mat.set_shader_parameter("night",0.)
	for m in p.homes+p.pool:m.param("player_edge",edge)
	_fieldmaster(p)

func _place(p,b,row:Dictionary)->void:
	var x=float(row.x)-600.
	var z=float(row.z)-450.
	var yaw=deg_to_rad(float(row.yaw))
	# The 6 cm plinth clears street paint and keeps authored aprons visible.
	# Church foundations are 0.5 m below the nave floor and the front
	# steps descend to -0.5 m, all other builders use the ground datum.
	var y=p.terrain.ground(x,z)+.06+(.5 if row.id=="SF-09" else 0.)
	p.add_child(b)
	b.transform=Transform3D(Basis(Vector3.UP,yaw),Vector3(x,y,z))
	b.set_meta("cp14_id",row.id)
	b.set_meta("cp14_review","pending")
	at[row.id]=b
	p.buildings+=1
	p.map_roofs.append([Vector2(x,z),Vector2(row.w,row.d),-yaw])

func entry(id:String)->Vector3:
	var b=at[id]
	if id=="SF-14":return b.to_global(Vector3(-6.,0.,13.2))
	if id=="SF-15":return b.to_global(Vector3(0.,0.,6.7))
	var stop=b.stops[7 if id=="SF-05" else 0]
	return b.to_global(Vector3(stop[1],stop[3] if stop.size()>3 else 0.,stop[2]))

func _fieldmaster(p)->void:
	# Park by the Holloway barn clear of the tool shed door and cart lane.
	var t=preload("../../architecture/creek/farm_kit.gd").new()
	p.tractor=t
	p.add_child(t)
	var pad=at["SF-11"].position+Vector3(14.,0.,13.)
	pad.y=p.terrain.ground(pad.x,pad.z)
	t.position=pad
	t.joint_span=24
	t.joint_origin=Vector3(12,1,12)
	t.add_child(t.glass_above)
	t.begin()
	preload("../../architecture/creek/fieldmaster.gd").new().build(t)
	t.finish()
	t.mat.set_shader_parameter("tenant",6)
	t.rotation.y=.36

func paving(p,layout:Dictionary)->void:
	preload("urban.gd").new().build(p,layout,at)
