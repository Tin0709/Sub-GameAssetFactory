extends RefCounted
## Single source of destinations for the header, search and on-disk view restore.
const Plans=preload("res://scenes/dev/architecture/street_plans.gd")
const Home=preload("res://scenes/dev/architecture/creek/residential.gd")
const CAMS:={"top":"Từ trên xuống","orbit":"Góc ¾","front":"Mặt tiền","back":"Mặt sau","side":"Mặt bên","street":"Mặt phố","play":"Đi cùng Jade","eyes":"Góc nhìn thứ nhất"}
var lab
var angle:=""
var last_pose:=[]
var parked:={}
var directory:String

func setup(owner):
	lab=owner
	directory=lab.get_meta("review_dir","user://architecture_review")

func entries():
	var list:={"town":["Tổng quan","Toàn thị trấn"],"pair":["Tổng quan","Khu thương mại"],"district":["Tổng quan","Khu dân cư"],
		"alder":["Thương mại","Alder Foods"],"finch":["Thương mại","Red Finch"]}
	for i in Home.NAMES.size():list["house"+str(i)]=["Nhà dân",Home.NAMES[i]]
	for i in 3:list["layout"+str(i)]=["Bố cục",Plans.TITLES[i].replace("    "," · ")]
	if lab.furniture.available[lab.furniture.HEARTH] and lab.furniture.available[lab.furniture.ORIGINAL]:
		list["cottage"]=["Công trình","Nhà gỗ đồng quê"]
	for i in lab.library.available.size():
		if lab.library.available[i]:list["item"+str(i)]=["Công trình",lab.Library.ENTRIES[i].title]
	for i in lab.furniture.available.size():
		if lab.furniture.available[i]:list["set"+str(i)]=["Nội thất",lab.furniture.SETS[i].title]
	return list

func current()->String:
	var s=lab.street
	if s:
		if s.layout!=3:return "layout"+str(s.layout)
		if s.review.pair:return "district" if s.home() else "pair"
		if s.wide_area:return "town"
		if s.home():return "house"+str(s.residential)
		return "finch" if s.at_finch else "alder"
	if lab.home:return "cottage"
	return "set"+str(lab.furniture.group) if lab.furniture.group>=0 else "item"+str(lab.building)

func stage()->String:
	var id:=current()
	if id.begins_with("layout"):return "Bố cục"
	if id.begins_with("set"):return "Nội thất"
	if id.begins_with("item") or id=="cottage":return "Công trình"
	if id=="alder":return "CP02"
	if id=="finch":return "CP03"
	return "CP04" if id=="district" or id.begins_with("house") else "Mới nhất"

func presets():
	var opts:={"town":"Mới nhất  ·  Toàn thị trấn","layout":"Bố cục  ·  Ba phương án","alder":"CP02  ·  Alder Foods","finch":"CP03  ·  Red Finch","district":"CP04  ·  Khu dân cư","item0":"Thư viện công trình"}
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
	if s.layout!=layout:s.show_layout(layout)
	s.residential=-1
	s.inspect_lower=false
	s.at_finch=id=="finch"
	s.review.tab=s.review.DETAIL
	if not s.covered:s.command("roof")
	if id.begins_with("house"):s.select_house(id.trim_prefix("house").to_int())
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
		if lab.street.plan.market and current() not in ["town","pair","district"]:ids.append_array(["front","back"])
		ids.append("street")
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
		if s.lens==3 and s.player:parked=actor_state(s.player)
		var hold=parked.duplicate()
		if id in ["eyes","play"]:
			if s.lens!=3:s.set_lens(3)
			if s.eyes!=(id=="eyes"):s.pov()
			if not hold.is_empty():
				s.target=v3(hold.pos)
				s.cam_y=s.target.y
		elif id in ["top","orbit"] and key in ["town","pair","district"]:
			go(key)
			if id=="top":
				s.pitch=PI*.5
				s.orbit=0.
				if key=="town":town(s,0)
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
			s.pitch=.085
			s.zoom=.54 if s.home() else .96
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
			h.overview(h.plan)
			if id!="orbit":
				h.yaw=PI if id=="back" else 0.
				h.pitch=PI*.5 if id=="top" else .13
				h.orbit()
	else:
		if lab.furniture.group>=0 or lab.building:
			lab.select({"top":3,"orbit":0,"front":1,"back":1,"side":2}[id])
			if id=="back":lab.yaw+=PI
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
