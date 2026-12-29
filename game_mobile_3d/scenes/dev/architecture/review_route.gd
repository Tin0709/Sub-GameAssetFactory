extends RefCounted
## Single source of destinations for the header, search and on-disk view restore.
const RURAL=preload("creek/countryside.gd")
const Plans=preload("res://scenes/dev/architecture/street_plans.gd")
const Home=preload("res://scenes/dev/architecture/creek/residential.gd")
const CountyHome=preload("../world/homestead.gd")
const CAMS:={"fly":"Bay tự do · G","top":"Từ trên xuống","orbit":"Góc ¾","front":"Mặt tiền","back":"Mặt sau","side":"Mặt bên","street":"Mặt phố","play":"Đi cùng Jade","eyes":"Góc nhìn thứ nhất"}
var lab
var angle:=""
var last_pose:=[]
var parked:={}
var directory:String

func setup(owner):
	lab=owner
	directory=lab.get_meta("review_dir","user://architecture_review")

const COUNTY_GROUPS=["Cộng đồng","Thương mại","Nông nghiệp","Hạ tầng","Nhà máy","Nhà dân"]
const VALLEY={"SV-T":"Gian máy turbine","SV-B":"Nhà lò","SV-W":"Xưởng bảo trì","SV-A":"Điều hành và nhà ăn ca"}

static func county_group(lot:String)->String:
	if CountyHome.LOTS.has(lot):return "Nhà dân"
	if VALLEY.has(lot):return "Nhà máy"
	if lot.begins_with("Farm-"):return "Nông nghiệp"
	if lot in ["Six-W","Slate-Q","Slate-P"]:return "Hạ tầng"
	if lot in ["Camp-A","Camp-W","Camp-S","Camp-H","Camp-L","Mill-M","Oak-PO","Pond-F","Pine-R","Pine-T","Gap-R","Six-P","Park-L","Park-S","Maple-H","Mill-L"]:return "Cộng đồng"
	return "Thương mại"

func entries():
	var list:={"town":["Tổng quan","Toàn thị trấn"],"pair":["Tổng quan","Khu thương mại"],"district":["Tổng quan","Khu dân cư"],
		"alder":["Thương mại","Alder Foods"],"finch":["Thương mại","Red Finch"]}
	if "--cp03" in OS.get_cmdline_user_args():list.erase("district")
	if list.has("district") and not "--cp048b" in OS.get_cmdline_user_args() and not "--meter-homes" in OS.get_cmdline_user_args():
		list.house3=["Thương mại","Pine Hollow Motel"]
		if not "--cp05" in OS.get_cmdline_user_args():list.house4=["Cộng đồng","SFVFD · Station 1"]
	if list.has("house4") and not "--cp06" in OS.get_cmdline_user_args():
		if not "--cp07" in OS.get_cmdline_user_args():list.house8=["Cộng đồng","Sycamore Fork Community Church"]
		if list.has("house8") and not "--cp08" in OS.get_cmdline_user_args():
			list.farm=["Holloway","Toàn trang trại"]
			list.house9=["Holloway","Nhà gia đình"]
			list.house10=["Holloway","Chuồng đỏ · Gác cỏ"]
			list.house11=["Holloway","Nhà máy kéo · Nông cụ"]
			if "--cp09" not in OS.get_cmdline_user_args():
				list.house12=["Đồng quê","Old Mercer Barn"]
				for key in RURAL.LOOKS:list[key]=["Đồng quê",RURAL.LOOKS[key][0]]
		list.row=["Main Street","Main Street · Cả dãy"]
		for i in 3:list["house"+str(i+5)]=["Main Street",["Miller & Sons Hardware","Hollow Creek Pharmacy","Moonlight Video"][i]]
	for i in (0 if "--cp03" in OS.get_cmdline_user_args() else Home.NAMES.size()):list["house"+str(i)]=["Nhà dân",Home.NAMES[i]]
	if list.has("house12"):
		var grouped={}
		for section in COUNTY_GROUPS:grouped[section]=[]
		for lot in CountyHome.CIVIC.keys()+CountyHome.LOTS.keys():
			if lot=="Mill-M" and not CountyHome.rebuilt():continue
			grouped[county_group(lot)].append(lot)
		for section in grouped:
			var heading="CP12 · "+section+" · Chờ duyệt"
			if section=="Cộng đồng" and CountyHome.rebuilt():heading="Cộng đồng · Chờ duyệt"
			if section=="Nhà máy":heading="CP13 · Sycamore Valley · Chờ duyệt"
			for lot in grouped[section]:
				list["cp12:"+lot]=["CP13 · Camp Hemlock · Chờ duyệt" if lot in ["Camp-L","Camp-H","Camp-A","Camp-W","Camp-S"] else "CP13 · Slate Run · Chờ duyệt" if lot in ["Slate-Q","Slate-P"] else heading,lot+" · "+VALLEY.get(lot,CountyHome.recipe(lot)[0])]
	for i in 3:list["layout"+str(i)]=["Bố cục",Plans.TITLES[i].replace("    "," · ")]
	if lab.furniture.available[lab.furniture.HEARTH] and lab.furniture.available[lab.furniture.ORIGINAL]:
		list["cottage"]=["Công trình","Nhà gỗ đồng quê"]
	for i in lab.library.available.size():
		if lab.library.available[i]:list["item"+str(i)]=["Công trình",lab.Library.ENTRIES[i].title]
	for i in lab.furniture.available.size():
		if lab.furniture.available[i]:list["set"+str(i)]=["Nội thất",lab.furniture.SETS[i].title]
	return list

# Update the active tour when Jade walks into a neighbouring lot.
func track_walker():
	var s=lab.street
	var p:Vector3=s.player.global_position
	var nearest=-1
	var distance=INF
	for i in s.plan.homes.size():
		var loc:Vector3=s.plan.homes[i].to_local(p)
		var d=loc.x*loc.x+loc.z*loc.z
		if (absf(loc.x)<8. and absf(loc.z)<11. if i>=9 else Rect2(-18.,-11.,36.,22.8).has_point(Vector2(loc.x,loc.z)) if i==8 else absf(loc.x)<5. and absf(loc.z)<10.8 if i>=5 else Rect2(-14.,-10.,32.,31.).has_point(Vector2(loc.x,loc.z)) if i==4 else Rect2(-17.,-6.,35.,22.).has_point(Vector2(loc.x,loc.z)) if i==3 else absf(loc.x)<8.4 and absf(loc.z)<9.8) and d<distance:
			nearest=i
			distance=d
	var gas:Vector3=s.plan.station.to_local(p)
	var mart:Vector3=s.plan.market.to_local(p)
	var at_gas=absf(gas.x)<13. and gas.z> -8. and gas.z<24.
	var at_mart=absf(mart.x)<17. and absf(mart.z)<14.
	if nearest<0 and not at_gas and not at_mart:return
	if nearest==s.residential and at_gas==s.at_finch:return
	s.vista=""
	s.residential=nearest
	s.at_finch=at_gas
	s.point=-1
	s.inspect_lower=false
	parked={}

func current()->String:
	var s=lab.street
	if s:
		if s.vista!="":return s.vista
		if s.layout!=3:return "layout"+str(s.layout)
		if s.review.pair and s.residential>=5:return "row"
		if s.review.pair:return "district" if s.home() else "pair"
		if s.wide_area:return "farm" if s.residential==10 else "town"
		if s.home() is CountyHome:return "cp12:"+s.home().address
		if s.home():return "house"+str(s.residential)
		return "finch" if s.at_finch else "alder"
	if lab.home:return "cottage"
	return "set"+str(lab.furniture.group) if lab.furniture.group>=0 else "item"+str(lab.building)

func stage()->String:
	var id:=current()
	if id in ["cp12:Gap-R","cp12:Pine-T","cp12:Camp-A","cp12:Camp-W","cp12:Camp-S","cp12:Camp-H","cp12:Camp-L","cp12:Mill-M","cp12:Slate-Q","cp12:Slate-P"] or id.begins_with("cp12:SV-"):return "CP13"
	if id.begins_with("cp12:"):return "CP12"
	if id.begins_with("layout"):return "Bố cục"
	if id.begins_with("set"):return "Nội thất"
	if id.begins_with("item") or id=="cottage":return "Công trình"
	if id=="alder":return "CP02"
	if id=="finch":return "CP03"
	if id=="house12" or id in RURAL.LOOKS:return "CP10"
	if id in ["farm","house9","house10","house11"]:return "CP09"
	if id=="house8":return "CP08"
	if id in ["house5","house6","house7","row"]:return "CP07"
	if id=="house4":return "CP06"
	if id=="house3":return "CP05"
	return "CP04" if id=="district" or id.begins_with("house") else "Mới nhất"

func presets():
	var opts:={"town":"Mới nhất  ·  Toàn thị trấn","layout":"Bố cục  ·  Ba phương án","alder":"CP02  ·  Alder Foods","finch":"CP03  ·  Red Finch","district":"CP04  ·  Khu dân cư","house3":"CP05  ·  Pine Hollow Motel","house4":"CP06  ·  SFVFD Station 1","row":"CP07  ·  Main Street","house8":"CP08  ·  Community Church","farm":"CP09  ·  Holloway Farm","item0":"Thư viện công trình"}
	if entries().has("rural"):opts.rural="CP10  ·  Đồng quê"
	if not entries().has("farm"):opts.erase("farm")
	if not entries().has("house8"):opts.erase("house8")
	if not entries().has("row"):opts.erase("row")
	if not entries().has("house4"):opts.erase("house4")
	if not entries().has("house3"):opts.erase("house3")
	if not entries().has("district"):opts.erase("district")
	var first:int=lab.furniture.available.find(true)
	if first>=0:opts["set"+str(first)]="Thư viện nội thất"
	return opts

func go(id:String):
	if not entries().has(id):return
	angle=""
	parked={}
	var minute:int=lab.lighting.minutes
	if lab.home and id!="cottage":lab.command("back")
	if id=="cottage" or id.begins_with("item") or id.begins_with("set"):
		if lab.street:lab.command("back")
		if id=="cottage":
			if not lab.home:lab.enter_home()
			if lab.home:lab.home.overview(false)
		elif id.begins_with("item"):lab.change_building(id.trim_prefix("item").to_int())
		else:lab.show_set(id.trim_prefix("set").to_int())
		lab.lighting.set_minutes(minute)
		return
	if not lab.street:
		lab.command("street")
		lab.lighting.set_minutes(minute)
	var s=lab.street
	var layout:int=id.trim_prefix("layout").to_int() if id.begins_with("layout") else 3
	if s.layout!=layout or (s.plan.review_pad and not id.begins_with("cp12:")):s.show_layout(layout)
	s.vista=""
	s.residential=-1
	s.inspect_lower=false
	s.at_finch=id=="finch"
	s.review.tab=s.review.DETAIL
	if not s.covered:s.command("roof")
	if id.begins_with("cp12:"):s.preview_lot(id.trim_prefix("cp12:"))
	elif id.begins_with("house"):s.select_house(id.trim_prefix("house").to_int())
	elif id in RURAL.LOOKS:
		s.vista=id
		s.set_lens(1)
	elif id=="farm":s.farm_view()
	elif id=="row":s.shop_row()
	elif id=="district":s.neighbourhood()
	elif id=="pair":s.command("pair")
	elif id=="town":town(s,1)
	else:s.set_lens(1)

func town(s,lens):
	s.set_lens(lens)
	s.wide_area=true
	s.target=Vector3.ZERO
	if lens==1:
		s.orbit=.74
		s.pitch=.58
		s.zoom=5.3
	s.frame_view()

func shots():
	var s=lab.street
	if s.home():return s.home().shots
	return s.review.FINCH if s.at_finch else s.review.ALDER

func pose()->Array:
	if lab.street:return [lab.street.lens,lab.street.orbit,lab.street.pitch,current(),lab.street.eyes]
	if lab.home:return [lab.home.walking,lab.home.yaw,lab.home.pitch]
	return [current(),lab.yaw,lab.pitch,lab.part]

func lens()->String:
	if lab.street and not lab.street.flight_return.is_empty():return "fly"
	if angle!="" and last_pose==pose():return angle
	var s=lab.street
	if s:
		if s.eyes:return "eyes"
		if s.lens==1 and s.pitch>1.32:return "top"
		return ["top","orbit","street","play"][s.lens]
	if lab.home:
		if lab.home.walking:return "eyes" if lab.home.first_person else "play"
		return "top" if lab.home.pitch>1.32 else "orbit"
	if lab.furniture.group>=0 or lab.building:return ["orbit","front","side","top"][lab.part]
	return "orbit"

func cameras():
	var ids=["top","orbit"]
	if lab.street:
		if lab.street.plan.market and current() not in RURAL.LOOKS and current() not in ["town","pair","district","row"]:ids.append_array(["front","back"])
		ids.append_array(["fly","street"])
		if lab.street.player:
			ids.append("play")
			if lab.street.plan.market:ids.append("eyes")
	elif lab.home:ids.append_array(["front","back","play","eyes"])
	else:ids.append_array(["front","back","side"])
	return ids

func actor_state(p)->Dictionary:
	return {"pos":vec(p.global_position),"yaw":p.visual.rotation.y} if p else {}

func orient(id:String):
	var s=lab.street
	var h=lab.home
	var key:=current()
	if s:
		if id=="fly":
			s.start_flight()
			return
		s.stop_flight()
		if s.lens==3 and s.player:parked=actor_state(s.player)
		var hold=parked.duplicate()
		if id in ["eyes","play"]:
			if s.lens!=3:s.set_lens(3)
			if s.eyes!=(id=="eyes"):s.pov()
			if not hold.is_empty():
				s.target=v3(hold.pos)
				s.cam_y=s.target.y
		elif id in ["top","orbit"] and key=="row":s.shop_row(id=="top")
		elif id in ["top","orbit"] and key in ["town","pair","district"]:
			go(key)
			if id=="top":
				s.pitch=PI*.5
				s.orbit=0.
				if key=="town":town(s,0)
		elif key in RURAL.LOOKS:s.set_lens({"top":0,"orbit":1,"street":2}.get(id,1))
		elif id=="top":
			s.set_lens(0)
			if s.plan.market and not s.home():
				s.target=s.plan.station.position+Vector3(0,0,10) if s.at_finch else s.plan.market.position
				s.zoom=.212
		elif id=="orbit":s.set_lens(1)
		elif id=="street":s.set_lens(2)
		else:
			s.set_lens(1)
			var b=s.home() if s.home() else (s.plan.station if s.at_finch else s.plan.market)
			s.orbit=b.rotation.y+(PI if id=="back" else 0.)
			s.target=b.position+Vector3.UP*(3.1 if s.home() else 3.7)
			s.pitch=.157 if b is CountyHome else .085
			s.zoom=.93 if s.residential>=9 else .74 if key=="house8" else .351 if s.residential>=5 else .705 if key=="house4" else .81 if key=="house3" else (.54 if s.home() else .96)
		if id in ["front","back"]:s.fit_county_lot()
		parked=hold
		if not hold.is_empty():s.player._reset_map_actor_at(v3(hold.pos),hold.yaw)
		s.frame_view()
	elif h:
		if h.walking:parked=actor_state(h.player)
		if id in ["play","eyes"]:
			if not h.walking:
				h.spawn(h.stop)
				if not parked.is_empty():
					h.player._reset_map_actor_at(v3(parked.pos),parked.yaw)
					h.floor_y=h.player.position.y
			h.first_person=id=="eyes"
		else:
			h.overview(h.plan and id=="top")
			if id!="orbit":
				h.yaw=PI if id=="back" else 0.
				h.pitch=PI*.5 if id=="top" else .13
				h.orbit()
	else:
		if lab.furniture.group>=0 or lab.building:
			lab.select({"top":3,"orbit":0,"front":1,"back":1,"side":2}[id])
			if id=="back":
				lab.yaw+=PI
				if lab.jade.visible:lab.jade.beside(lab.furniture_bounds,lab.yaw)
		else:
			lab.select(lab.part)
			if id!="orbit":
				lab.yaw={"front":0.,"top":0.,"back":PI,"side":-PI*.5}[id]
				lab.pitch=PI*.5 if id=="top" else .04
		lab.view()
	angle=id
	last_pose=pose()

func vec(p:Vector3):
	return [p.x,p.y,p.z]

func v3(p):
	return Vector3(p[0],p[1],p[2])

func snapshot()->Dictionary:
	var cam:Camera3D=lab.get_viewport().get_camera_3d()
	var row={"version":1,"destination":current(),"title":entries()[current()][1],"minutes":lab.lighting.minutes,
		"camera":lens(),"position":vec(cam.global_position),"rotation":vec(cam.global_rotation),"size":cam.size,"fov":cam.fov,
		"viewport":[lab.get_viewport().size.x,lab.get_viewport().size.y],"parked":parked}
	var s=lab.street
	var h=lab.home
	if s:
		row.merge({"target":vec(s.target),"orbit":s.orbit,"pitch":s.pitch,"zoom":s.zoom,"lens":s.lens,"eyes":s.eyes,
			"jade":actor_state(s.player),"lower":s.inspect_lower,"roof":s.covered,"point":s.point,"shot":s.review.shot,
			"visible":s.actor.visible if s.actor else false,"height":s.cam_y,"floor":floor_number(),"tab":s.review.tab})
		if s.plan.country:row.land=s.plan.country.settings()
		if s.plan.market:row.settings=s.review.settings(s)
	elif h:
		row.merge({"walk":h.walking,"eyes":h.first_person,"stop":h.stop,"jade":actor_state(h.player),"plan":h.plan,
			"profile":h.profile,"yaw":h.yaw,"pitch":h.pitch,"height":h.floor_y,"zoom":h.zoom,"lamps":h.lamps_on,"finish":h.show_finish})
	else:
		row.merge({"part":lab.part,"solo":lab.furniture.solo,"pair":not lab.furniture.pair_row.is_empty(),"mode":lab.mode,
			"yard":lab.outdoors,"scale_jade":lab.jade_enabled,"yaw":lab.yaw,"pitch":lab.pitch,"zoom":lab.size,
			"shift":vec(lab.shift),"paused":lab.mill.paused,"fan":lab.mill.fan.rotation.z,"focus":vec(lab.focus)})
	return row

func has_upper()->bool:
	var s=lab.street
	if not s or not s.home() or s.review.pair:return false
	return s.home().high_field!=null or current()=="cp12:SV-T"

func floor_number()->int:
	if not has_upper():return 0
	var s=lab.street
	var hall=current()=="cp12:SV-T"
	if s.lens==3:return 2 if s.player.position.y>(5.62 if hall else 1.85) else 1
	if s.lens==2:return 2 if s.target.y>(6. if hall else 3.2) else 1
	return 0 if s.covered else (1 if s.inspect_lower else 2)

func restore(row)->bool:
	if not row is Dictionary or row.get("version")!=1 or not entries().has(row.get("destination")):return false
	go(row.destination)
	if row.destination!=current():return false
	parked=row.get("parked",{})
	var s=lab.street
	var h=lab.home
	lab.lighting.set_minutes(row.minutes)
	if s:
		var pair:bool=s.review.pair
		if s.plan.country and row.has("land"):s.plan.country.change(row.land)
		if row.camera=="fly":s.start_flight()
		else:s.set_lens(int(row.lens))
		s.review.pair=pair
		s.wide_area=row.destination in ["town","farm"] or row.destination in RURAL.LOOKS
		if s.covered!=row.roof:s.command("roof")
		if s.plan.market:
			var saved=s.review.saved
			var showing=s.review.showing_a
			s.review.saved=row.settings
			s.review.exchange(s)
			s.review.saved=saved
			s.review.showing_a=showing
		s.inspect_lower=row.lower
		if s.eyes!=row.eyes:
			s.eyes=row.eyes
			if s.street_finish:s.lighting()
		s.orbit=row.orbit
		s.pitch=row.pitch
		s.zoom=row.zoom
		s.cam_y=row.height
		s.point=int(row.point)
		s.review.shot=int(row.shot)
		s.review.tab=int(row.tab)
		s.target=v3(row.target)
		if s.player and row.jade.has("pos"):
			s.player._reset_map_actor_at(v3(row.jade.pos),row.jade.yaw)
			s.actor.visible=row.visible
		s.frame_view()
	elif h:
		if h.profile!=int(row.profile):h.switch_profile(int(row.profile))
		if h.lamps_on!=row.lamps:lab.command("lamps")
		if h.show_finish!=row.finish:lab.command("finish")
		if row.walk:h.spawn(int(row.stop))
		else:h.overview(row.plan)
		h.first_person=row.eyes
		h.yaw=row.yaw
		h.pitch=row.pitch
		h.zoom=row.zoom
		h.floor_y=row.height
		if h.walking:
			h.player._reset_map_actor_at(v3(row.jade.pos),row.jade.yaw)
			h.follow(h.player.position,0.)
		else:h.orbit()
	else:
		lab.jade_enabled=row.scale_jade
		if lab.furniture.group>=0:lab.isolate(int(row.solo),row.pair)
		lab.select(int(row.part))
		lab.mode=int(row.mode)
		lab.outdoors=row.yard
		lab.yaw=row.yaw
		lab.pitch=row.pitch
		lab.size=row.zoom
		lab.shift=v3(row.shift)
		lab.focus=v3(row.focus)
		lab.mill.paused=row.paused
		lab.mill.fan.rotation.z=row.fan
		if lab.jade.visible:lab.jade.beside(lab.furniture_bounds,lab.yaw)
		if row.pair:lab.furniture.arrange(lab.furniture.solo,lab.mill.global_position,lab.yaw)
		lab.refresh()
	angle="" if row.camera=="fly" else row.camera
	last_pose=pose()
	return true

func load_view(path:String):
	if not FileAccess.file_exists(path):return false
	return restore(JSON.parse_string(FileAccess.get_file_as_string(path)))

func save_view(path:String,row:Dictionary)->bool:
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir())!=OK:return false
	var file=FileAccess.open(path,FileAccess.WRITE)
	if not file:return false
	file.store_string(JSON.stringify(row,"\t",true,true))
	file.flush()
	return file.get_error()==OK

func recent():
	var files=[]
	if not DirAccess.dir_exists_absolute(directory):return files
	for folder in DirAccess.get_directories_at(directory):
		var path=directory.path_join(folder).path_join("camera_state.json")
		if FileAccess.file_exists(path):files.append(path)
	files.sort()
	files.reverse()
	return files
