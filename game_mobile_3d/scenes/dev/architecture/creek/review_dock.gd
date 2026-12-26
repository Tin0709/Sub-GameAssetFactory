extends RefCounted
## Main Street review shelf. Coordinates are local to each shop, in metres.
const ALDER:=[
	["Mặt tiền",Vector3(8,1.68,25),Vector3(-2,3,10),63.],
	["Biển gỗ",Vector3(-18.6,1.41,12.1),Vector3(-16.6,2.37,9.9),63.],
	["Bồn cây",Vector3(-16.18,1.39,24.64),Vector3(-17.47,.48,22.51),70.],
	["Quầy tính tiền",Vector3(-2.,1.64,2.52),Vector3(.27,.69,9.58),67.],
	["Dãy kệ",Vector3(-2.41,1.63,5.43),Vector3(-2.41,1.3,-3.),63.],
	["Văn phòng",Vector3(2.78,1.529,-7.43),Vector3(4.21,.99,-9.1),67.],
	["Phòng vệ sinh",Vector3(8.44,1.482,-7.36),Vector3(7.85,.75,-8.94),70.],
	["Cửa kho",Vector3(-10.78,1.67,-6.78),Vector3(-10.81,.48,-10.55),63.],
]
const FINCH:=[
	["Mặt tiền",Vector3(4.,1.62,13.8),Vector3(.4,2.52,4.),61.],
	["Biển giá",Vector3(-12.08,1.88,31.54),Vector3(-8.,3.28,24.3),62.],
	["Trụ bơm",Vector3(2.42,1.606,18.94),Vector3(0,1.253,18),65.],
	["Máy bán nước",Vector3(-5.577,1.436,7.881),Vector3(-6.547,1.15,4.89),66.],
	["Quầy tính tiền",Vector3(3.91,1.56,1.9),Vector3(3.46,1.07,-.26),68.],
	["Quầy cà phê",Vector3(4.746,1.586,2.483),Vector3(7.01,1.439,1.921),70.],
	["Tủ mát",Vector3(-3.457,1.56,-.344),Vector3(-2.798,1.35,-2.931),73.],
	["Bơm hơi",Vector3(10.73,1.79,8.19),Vector3(8.16,1.523,3.2),63.],
]

enum {DETAIL, WALK, COMPARE, SUN, TIME, LAYOUT}
var tab:=DETAIL
var shot:=-1
var pair:=false
var folded:=false
var saved:Dictionary={}
var showing_a:=false

func inspect(s,i:int)->void:
	if not s.plan.station or i<0:return
	var b=s.home() if s.home() else (s.plan.station if s.at_finch else s.plan.market)
	var shots:Array=b.shots if s.home() else (FINCH if s.at_finch else ALDER)
	if i>=shots.size():return
	var preset:Array=shots[i]
	if s.home():
		var a:Array=preset
		preset=[a[0],Vector3(a[1],a[2],a[3]),Vector3(a[4],a[5],a[6]),69.]
		if not s.covered:s.command("roof")
	s.set_lens(2)
	if s.actor:s.actor.hide()
	shot=i
	s.target=b.to_global(preset[1])
	var back:Vector3=(s.target-b.to_global(preset[2])).normalized()
	s.orbit=atan2(back.x,back.z)
	s.pitch=asin(back.y)
	s.zoom=preset[3]/57.
	s.frame_view()

func settings(s)->Dictionary:
	var m=s.plan.market
	return {"edges":m.finish_mode,"leaves":m.plants.variant,"reveal":m.cover.mode,
		"circuit":s.circuit,"minutes":s.lab.lighting.minutes,"east_west":s.lab.lighting.east_west,"roof":s.covered,"age":m.aged,
		"wear":m.layers.wear.visible,"greenery":m.layers.greenery.visible,"story":m.layers.story.visible}

# Swap settings only. Camera, Jade and the simulation keep running in the same viewport.
func exchange(s)->void:
	if saved.is_empty() or not s.plan.market:return
	var now:=settings(s)
	for key in ["edges","leaves","reveal"]:
		if now[key]!=saved[key]:s.option(key,saved[key])
	if now.roof!=saved.roof:s.command("roof")
	s.circuit=saved.circuit
	s.lab.lighting.east_west=s.use_valley_sky() and saved.get("east_west",false)
	s.lab.lighting.set_minutes(saved.minutes)
	if now.age!=saved.age:s.command("age")
	else:s.lighting()
	for key in ["wear","greenery","story"]:
		if s.plan.market.layers[key].visible!=saved[key]:s.command(key)
	saved=now
	showing_a=not showing_a

func clear_pin()->void:
	saved.clear()
	showing_a=false

func action(s,key:String)->void:
	if key=="fold":folded=not folded
	elif key.begins_with("tab"):
		folded=false
		tab=key.right(1).to_int()
		if tab==WALK and s.lens!=3:s.set_lens(3)
		if tab==LAYOUT:
			s.residential=-1
			s.set_lens(0)
	elif key in ["prev","next"] and s.plan.market:
		var delta:=1 if key=="next" else -1
		if s.vista!="":s.next_stop(wrapi(s.plan.country.LOOKS.keys().find(s.vista)+delta,0,s.plan.country.LOOKS.size()))
		elif tab==WALK:s.next_stop(wrapi(s.point+delta if s.point>=0 else mini(delta,0),0,s.STOPS.size()))
		else:inspect(s,wrapi(shot+delta if shot>=0 else mini(delta,0),0,s.home().shots.size() if s.home() else (FINCH.size() if s.at_finch else ALDER.size())))
	elif key.begins_with("time"):
		s.lab.lighting.set_phase(key.right(1).to_int())
		s.lighting()
	elif s.plan.market:
		if key=="lamps":s.command("lamps")
		elif key.begins_with("shot"):inspect(s,key.trim_prefix("shot").to_int())
		elif key.begins_with("visit"):s.next_stop(key.trim_prefix("visit").to_int())
		elif key=="pin":
			if saved.is_empty():saved=settings(s)
			else:clear_pin()
		elif key=="swap":exchange(s)
		elif key in ["alder","finch"]:
			s.residential=-1
			s.at_finch=key=="finch"
			if tab==LAYOUT:tab=DETAIL
			s.set_lens(3 if tab==WALK else 1)
		elif key.begins_with("edges") or key.begins_with("leaves") or key.begins_with("reveal"):
			s.option(key.left(-1),key.right(1).to_int())

const WIDTH:=1088.
const DARK:=Color("102522f7")
const MINT:=Color("9de7c6")
const SOFT:=Color("b0c8bf")
const AMBER:=Color("ffd088")
const LINE:=Color("39514d")

func chip(p,x:float,y:float,w:float,label:String,key:String,on:=false,gold:=false)->void:
	var rect:=Rect2(x,y,w,33)
	p.targets[key]=rect
	var hover:bool=p.active==key
	var fill:=Color("426159") if hover else Color("273f3a")
	if on:fill=AMBER if gold else MINT
	p.panel(rect,fill,7)
	var ink:=DARK if on else Color("f5f8ee")
	p.draw_string(p.font,Vector2(x,y+21.5),label,HORIZONTAL_ALIGNMENT_CENTER,w,13,ink)

func rule(p,x:float,y:float)->void:
	p.draw_line(Vector2(x,y+4),Vector2(x,y+29),LINE,1.)

func row(p,x:float,y:float,w:float,labels:Array,prefix:String,selected:int)->void:
	var step:=w/labels.size()
	for i in labels.size():
		chip(p,x+i*step,y,step-5,labels[i],prefix+str(i),i==selected)

func header(p,s,x:float)->void:
	p.panel(Rect2(x,14,WIDTH,55),DARK,13)
	var y:=25.
	# A small storefront mark at the left of the review bar.
	p.draw_polyline(PackedVector2Array([Vector2(x+16,40),Vector2(x+28,30),Vector2(x+40,40)]),AMBER,2.,true)
	p.draw_polyline(PackedVector2Array([Vector2(x+19,40),Vector2(x+19,51),Vector2(x+37,51),Vector2(x+37,40)]),AMBER,2.,true)
	p.draw_rect(Rect2(x+25,42,6,9),AMBER)
	p.text(x+51,39,"THE CREEK",14,p.WHITE)
	p.text(x+51,54,"MAIN ST.   /   04",10,AMBER)
	var detailed:bool=s.plan.market!=null
	if s.home():
		row(p,x+151,y,249,["Miller","Laurel","Hawkins"],"house",-1 if pair else s.residential)
		chip(p,x+402,y,75,"Phố  Q","pair")
		if s.lens==3 and s.location!="":
			p.panel(Rect2(x,77,259,33),DARK,8)
			p.text(x+13,99,s.location,14,MINT)
	elif detailed:
		chip(p,x+154,y,102,"Red Finch","finch",s.at_finch and not pair and s.lens!=0,true)
		chip(p,x+261,y,108,"Alder Foods","alder",not s.at_finch and not pair and s.lens!=0,true)
		chip(p,x+374,y,100,"Toàn phố  Q","pair",pair or s.lens==0,true)
	else:
		p.text(x+159,47,s.Plans.TITLES[s.layout],15,AMBER)
		chip(p,x+340,y,134,"Về phố CP04","layout3")
	rule(p,x+489,y)
	row(p,x+504,y,356,s.VIEWS,"lens",s.lens if not s.eyes and shot<0 and not pair else -1)
	if detailed:chip(p,x+860,y,104,"Mắt Jade  F","pov",s.eyes)
	else:chip(p,x+860,y,104,"Điểm đến  J","stop")
	rule(p,x+979,y)
	chip(p,x+994,y,82,"Về Lab","back")
	if not s.plan.homes.is_empty():
		chip(p,x+WIDTH-117,78,117,"Khu nhà   U","block",s.home()!=null and pair,true)
		if s.home():
			chip(p,x+WIDTH-221,78,99,"Tầng 1","level0",not s.covered and (s.inspect_lower or s.residential!=2))
			if s.residential==2:chip(p,x+WIDTH-325,78,99,"Tầng 2","level1",not s.covered and not s.inspect_lower)
	if not s.player:p.text(x+10,90,"Thiếu mẫu Jade cục bộ",14,AMBER)

func draw(p,w:float,h:float)->void:
	var s=p.lab.street
	var m=s.plan.market
	var x:float=(w-WIDTH)*.5
	header(p,s,x)
	var y:=h-14.-(54. if folded else 103.)
	p.panel(Rect2(x,y,WIDTH,h-14.-y),DARK,13)
	y+=10.
	if not m and tab not in [LAYOUT,SUN]:tab=LAYOUT
	var tabs:=["Chi tiết","Đi cùng Jade","So sánh","Ánh sáng","Sau dịch","Bố cục"]
	var offset:=x+12.
	for i in tabs.size():
		if not m and i not in [SUN,LAYOUT]:continue
		var span:float=[83,114,89,96,88,79][i]
		var rect:=Rect2(offset,y,span,33)
		var key:="tab"+str(i)
		p.targets[key]=rect
		if p.active==key:p.panel(rect,Color("2d4943"),6)
		p.draw_string(p.font,rect.position+Vector2(0,21),tabs[i],HORIZONTAL_ALIGNMENT_CENTER,span,14,MINT if tab==i else SOFT)
		if tab==i:p.panel(Rect2(offset+11,y+31,span-22,2),MINT,1)
		offset+=span+4
	rule(p,x+593,y)
	chip(p,x+604,y,86,p.timestamp(p.lab.lighting.minutes)+"  L","light")
	chip(p,x+695,y,103,"Mái tự mở" if s.covered else "Đã ẩn mái","roof",not s.covered)
	if m:
		chip(p,x+809,y,86,"Ghim A" if saved.is_empty() else "Bỏ ghim","pin")
		if not saved.is_empty():
			chip(p,x+900,y,93,"A  →  B   X" if showing_a else "B  →  A   X","swap",true,true)
		else:p.text(x+912,y+21,"H   Ẩn UI",13,SOFT)
	chip(p,x+1005,y,71,"Mở" if folded else "Thu gọn","fold")
	if folded:
		hint(p)
		p.clock.hide()
		return
	y+=49.
	p.clock.visible=tab==SUN
	var left:=x+15.
	var width:=WIDTH-25.
	match tab:
		DETAIL:
			var labels:=[]
			for item in (s.home().shots if s.home() else (FINCH if s.at_finch else ALDER)):labels.append(item[0])
			row(p,left,y,width,labels,"shot",shot)
		WALK:
			var choices:Array=s.FINCH_NAMES if s.at_finch else s.NAMES
			if s.home():choices=s.home().stops.map(func(item):return item[0])
			row(p,left,y,width-109,choices,"visit",s.point)
			chip(p,x+969,y,104,"Tiếp  J  →","stop")
		COMPARE:
			p.text(left,y+21,"Cạnh  E",13,SOFT)
			row(p,x+77,y,392,["A  Gốc","B  50%","C  Vật liệu","D  Tắt"],"edges",m.finish_mode)
			rule(p,x+477,y)
			p.text(x+489,y+21,"Cây  P",13,SOFT)
			row(p,x+547,y,148,["A","B","C"],"leaves",m.plants.variant)
			rule(p,x+703,y)
			p.text(x+716,y+21,"Mở mái  O",13,SOFT)
			row(p,x+807,y,271,["A  Hạt","B  Vùng","C  Mềm"],"reveal",m.cover.mode)
		SUN:
			var t=p.lab.lighting
			var track:=Rect2(x+61,y+13,265,8)
			p.place_clock(track)
			p.clock.set_value_no_signal(t.minutes)
			p.text(left,y+21,"00h",13,SOFT)
			p.draw_texture_rect(p.gradient,track,false)
			chip(p,x+374,y,151,"I  ·  "+s.CIRCUITS[s.circuit],"lamps",s.circuit!=4,true)
			p.text(x+336,y+21,"24h",13,SOFT)
			row(p,x+534,y,544,["07:00   Sáng","12:00   Trưa","16:30   Chiều","22:00   Đêm"],"time",t.phase)
		TIME:
			chip(p,left,y,144,"Trước dịch","fresh",not m.aged,true)
			chip(p,x+165,y,144,"Sau dịch  N","aged",m.aged,true)
			rule(p,x+327,y)
			p.text(x+346,y+21,"Lớp chi tiết",14,SOFT)
			for i in 3:
				var key:String=["wear","greenery","story"][i]
				chip(p,x+461+i*206,y,200,["Bụi và lá khô","Cây dại","Dấu vết sinh tồn"][i],key,m.layers[key].visible)
		LAYOUT:
			row(p,left,y,width,s.Plans.TITLES,"layout",s.layout)
	hint(p)

const TIPS:={
	"house0":"5  ·  Miller    Nhà Ranch của người thợ máy",
	"house1":"6  ·  Laurel    Hiên gỗ và xưởng may",
	"house2":"7  ·  Hawkins    Ngôi nhà của những người ngắm sao",
	"block":"U mở khu dân cư  ·  5 / 6 / 7 chọn từng nhà",
	"finch":"Red Finch  ·  K đổi công trình",
	"alder":"Alder Foods  ·  K đổi công trình",
	"pair":"Xem cả hai công trình trong cùng khung hình",
	"lens0":"WASD di chuyển  ·  Cuộn để thu phóng",
	"lens1":"Giữ chuột phải để xoay  ·  Cuộn để thu phóng  ·  R đặt lại",
	"lens2":"WASD di chuyển  ·  Giữ chuột phải để nhìn quanh",
	"lens3":"Đi cùng Jade bằng WASD  ·  J đến điểm tiếp theo",
	"pov":"F chuyển giữa góc nhìn thứ nhất và góc gameplay",
	"tab0":"Chọn góc cận cảnh  ·  Dùng [ và ] để xem lần lượt",
	"tab1":"WASD để đi  ·  J chuyển điểm  ·  F nhìn qua mắt Jade",
	"tab2":"Đổi riêng từng hiệu ứng. Ghim A để so sánh cả nhóm.",
	"tab3":"Kéo thanh giờ hoặc chọn một trong bốn mốc sáng",
	"tab4":"Chọn trạng thái chung rồi bật riêng từng lớp chi tiết",
	"tab5":"A–C là bản bố cục sơ bộ. Đổi bố cục sẽ bỏ ghim.",
	"light":"L chuyển mốc giờ  ·  Mở Ánh sáng để kéo giờ tùy ý",
	"roof":"B chuyển giữa mái tự mở theo Jade và luôn ẩn mái",
	"pin":"Ghi lại ánh sáng, vật liệu, mái và các lớp sau dịch làm A",
	"swap":"X đổi A và B tại đúng góc nhìn hiện tại",
	"edges0":"A  ·  Điểm sáng gốc ở cạnh vát",
	"edges1":"B  ·  Giảm một nửa độ sáng cạnh",
	"edges2":"C  ·  Độ sáng cạnh thay đổi theo vật liệu",
	"edges3":"D  ·  Tắt điểm sáng cạnh, giữ nguyên hình khối",
	"leaves0":"A  ·  Lá phẳng giao nhau cho cây nền",
	"leaves1":"B  ·  Thân và lá tách riêng, mặc định thử nghiệm",
	"leaves2":"C  ·  Lá có khối cho cây trang trí",
	"reveal0":"A  ·  Mái tan dần theo hạt khi Jade đi vào",
	"reveal1":"B  ·  Mở rộng từ vị trí Jade, viền rõ",
	"reveal2":"C  ·  Mở dần từ Jade, chuyển tiếp mềm ở viền",
	"fold":"Thu gọn bảng  ·  Nhấn H để ẩn hoặc hiện toàn bộ giao diện",
}
func hint(p)->void:
	var key:String=p.active
	if not p.targets.has(key):return
	var tip:String=TIPS.get(key,"")
	if key=="pin" and not saved.is_empty():tip="Bỏ ghim và giữ cấu hình đang xem"
	if key=="fold" and folded:tip="Mở bảng điều khiển"
	if key.begins_with("shot"):tip="Xem cận cảnh  ·  [  Trước     ]  Tiếp"
	if key.begins_with("visit"):tip="Đưa Jade đến đây  ·  F nhìn qua mắt Jade"
	if tip.is_empty():return
	var rect:Rect2=p.targets[key]
	var width:float=p.font.get_string_size(tip,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x+26
	var size:Vector2=p.get_viewport_rect().size/p.ratio
	var x:=clampf(rect.get_center().x-width*.5,12.,size.x-width-12.)
	var y:=77. if rect.position.y<70. else size.y-(94. if folded else 157.)
	p.panel(Rect2(x,y,width,32),DARK,7)
	p.text(x+13,y+21,tip,13,p.WHITE)
