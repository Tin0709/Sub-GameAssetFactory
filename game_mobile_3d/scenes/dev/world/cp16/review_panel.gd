extends PanelContainer
## A compact review sheet in the existing World HUD. Closing keeps the
## experiment running. All comparisons use the live camera and clock.
var owner_review
var option: OptionButton
var lamp_choice:OptionButton
var moss:Button
var lip:OptionButton
var trial_button:Button
var night_button:Button
var moon_choice:OptionButton
var sky_choice:OptionButton
var tree_choice:OptionButton
var grass_choice:OptionButton
var low_wood:CheckBox
var slate_choice:OptionButton
var matrix_buttons: Array[Button]=[]
var map_button:Button
var status:Label
var switches:GridContainer
var debug:OptionButton
const VIEWS=[
	["Pine Knob",-309,-346,720],["West Pond",-289,355,720],
	["West Pond · Đêm",-289,355,1260],["Price Meadow",131,284,720],
	["Holloway",366,-96,1050],["Oak",-144,21,480],["Main Street",-142,-1,930],
	["Main Street · Đêm",-142,-1,1260],["Hemlock",428,283,1260],
	["Slate Run · D24",579.5,-268.5,720],["Slate Run · B20",365.5,-369.5,1050],["Eastlake · Cầu",243.,257.,930],
	["J11 · Công viên",-73.5,29.5,480],["O02 · Rừng dốc",-523.5,274.5,480],
	["Q15 · Rìa rừng",120.5,375.5,930],["N15 · Cây lá vàng",129.5,227.5,480],
	["C03 · Sườn đồi",-465.5,-331.5,720],["F19 · Bậc cỏ",322.5,-180.5,720],
	["P03 · Rêu rừng",-482.5,331.5,480],
	["Price Meadow · Đêm",131,284,1320],["Holloway · Đêm",366,-96,1320],
	["Pine Knob · Đêm",-309,-346,1320],["A09 · Đèn bên thác",-175.5,-414.5,1320],
	["Q07 · Gốc cây",-276.5,369.5,1050]]
const FLAGS={
	"ao":"AO địa hình","contact":"Tiếp xúc","ground":"Vật liệu nền","vegetation":"Thực vật",
	"direct":"Nắng và trời","shadows":"Bóng nắng","atmosphere":"Khí quyển","fog":"Sương",
	"night_light":"Đèn đêm","water":"Mặt nước","bloom":"Bloom","exposure":"Phơi sáng","grade":"Chỉnh màu","low_wood":"Gốc cây thấp"}
func item(parent,child):
	parent.add_child(child)
	child.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	child.focus_mode=Control.FOCUS_NONE
	child.add_theme_font_size_override("font_size",14)
	return child
func setup(review):
	owner_review=review
	var w=review.w
	name="VisualReview"
	w.get_node("Interface").add_child(self)
	position=Vector2(14,67)
	custom_minimum_size=Vector2(334,0)
	var skin=w.field()
	skin.bg_color=Color("10211ff7")
	skin.set_border_width_all(1)
	skin.border_color=Color("526e60")
	add_theme_stylebox_override("panel",skin)
	var v=item(self,VBoxContainer.new())
	v.add_theme_constant_override("separation",5)
	var top=item(v,HBoxContainer.new())
	status=item(top,Label.new())
	status.add_theme_color_override("font_color",Color("a6ebc7"))
	map_button=item(top,Button.new())
	map_button.size_flags_horizontal=0
	map_button.text="432 ô"
	map_button.tooltip_text="Bản đồ chất lượng và ảnh khảo sát"
	map_button.pressed.connect(review.open_survey)
	var close=item(top,Button.new())
	close.size_flags_horizontal=0
	close.text="Đóng   F8"
	close.flat=true
	close.pressed.connect(hide)
	var profiles=item(v,HBoxContainer.new())
	option=item(profiles,OptionButton.new())
	option.fit_to_longest_item=false
	option.clip_text=true
	trial_button=item(profiles,Button.new())
	trial_button.size_flags_horizontal=0
	trial_button.pressed.connect(review.toggle_trial)
	for tag in ["CP14   ·   Gốc","CP15   ·   Đối chiếu","CP16   ·   Reference","CP16   ·   Mobile"]:
		option.add_item(tag)
	if FileAccess.file_exists(preload("terrain_proof.gd").local_path()):
		option.add_item("CP16   ·   Reference + thềm đá  ↻",4)
		option.add_item("CP16   ·   Mobile + thềm đá  ↻",5)
		option.tooltip_text="↻  Đổi địa hình sẽ tải lại cảnh tại vị trí Jade."
	if FileAccess.file_exists(preload("terrain_proof.gd").local_path(2)):
		option.add_item("CP16   ·   Reference + sườn đồi  ↻",6)
		option.add_item("CP16   ·   Mobile + sườn đồi  ↻",7)
		option.tooltip_text="↻  Đổi địa hình sẽ tải lại cảnh tại vị trí Jade."
	if FileAccess.file_exists(preload("terrain_proof.gd").local_path(3)):
		option.add_item("CP16   ·   Reference + nếp dốc  ↻",8)
		option.add_item("CP16   ·   Mobile + nếp dốc  ↻",9)
		option.tooltip_text="↻  Đổi địa hình sẽ tải lại cảnh tại vị trí Jade."
	if FileAccess.file_exists(preload("terrain_proof.gd").local_path(4)):
		option.add_item("CP16   ·   Reference + đồi và ruộng  ↻",10)
		option.add_item("CP16   ·   Mobile + đồi và ruộng  ↻",11)
		option.tooltip_text="↻  Đổi địa hình sẽ tải lại cảnh tại vị trí Jade."
	if FileAccess.file_exists(preload("terrain_proof.gd").local_path(5)):
		option.add_item("CP16   ·   Reference + đồi, mỏ, đường  ↻",12)
		option.add_item("CP16   ·   Mobile + đồi, mỏ, đường  ↻",13)
		option.tooltip_text="↻  Đổi địa hình sẽ tải lại cảnh tại vị trí Jade."
	for study in [6,7,8]:
		if FileAccess.file_exists(preload("terrain_proof.gd").local_path(study)):
			var terrain:String="yên đồi" if study==6 else "gò rộng" if study==7 else "bờ mỏ"
			option.add_item("CP16   ·   Reference + "+terrain+"  ↻",2*study+2)
			option.add_item("CP16   ·   Mobile + "+terrain+"  ↻",2*study+3)
			option.tooltip_text="↻  Đổi địa hình sẽ tải lại cảnh tại vị trí Jade."
	option.item_selected.connect(func(i:int):review.pick(option.get_item_id(i)))
	var pair=item(v,HBoxContainer.new())
	for i in 4:
		var b:Button=item(pair,Button.new())
		b.toggle_mode=true
		b.text=["A   Gốc","B   Sáng","C   Cảnh","D   Cả hai"][i]
		b.pressed.connect(review.matrix.bind(i))
		matrix_buttons.append(b)
	var sites=item(v,HBoxContainer.new())
	var place:OptionButton=item(sites,OptionButton.new())
	place.fit_to_longest_item=false
	place.clip_text=true
	place.size_flags_stretch_ratio=1.28
	slate_choice=item(sites,OptionButton.new())
	slate_choice.add_item("Mỏ · Gốc",9)
	slate_choice.add_item("Mỏ · Tái xanh",16)
	slate_choice.add_item("Mỏ · Khe đá",17)
	if slate_choice.get_item_index(review.outcrop)<0:
		slate_choice.add_item("Mỏ · %d"%review.outcrop,review.outcrop)
	slate_choice.tooltip_text="Đá phân lớp, đá vụn và cây mọc lại ở Slate Run. Giữ nguyên đường và bờ nước."
	slate_choice.item_selected.connect(func(i:int):
		review.outcrop=slate_choice.get_item_id(i)
		review.choose(review.quality,review.landscape))
	place.add_item("Đến góc chụp…")
	for r in VIEWS:place.add_item("%s    %02d:%02d"%[r[0],r[3]/60,r[3]%60])
	place.item_selected.connect(func(i):
		if i==0:return
		var r=VIEWS[i-1]
		w.set_fixed_jade(true)
		w.teleport(r[1],r[2])
		w.set_hour(r[3])
		place.select(0)
		hide())
	var light_row=item(v,HBoxContainer.new())
	sky_choice=item(light_row,OptionButton.new())
	tree_choice=item(light_row,OptionButton.new())
	tree_choice.add_item("Tán · Gốc",130)
	tree_choice.add_item("Tán · Mở rộng",137)
	tree_choice.add_item("Tán · Theo rừng",140)
	tree_choice.add_item("Tán · Cụm lá",149)
	tree_choice.add_item("Tán · Lối rừng",168)
	tree_choice.add_item("Tán · Rìa cây",189)
	tree_choice.add_item("Tán · Giữ cành",205)
	tree_choice.add_item("Tán · Vòm lá",219)
	tree_choice.tooltip_text="Đổi cách mở tầm nhìn quanh Jade. Giữ nguyên bóng cây và va chạm."
	if tree_choice.get_item_index(review.crown.variant)<0:
		tree_choice.add_item("Tán · %d"%review.crown.variant,review.crown.variant)
	tree_choice.item_selected.connect(func(i:int):
		review.crown.variant=tree_choice.get_item_id(i)
		review.crown.window(review.active and review.light.vegetation))
	sky_choice.add_item("Nắng · Theo giờ",9)
	sky_choice.add_item("Nắng · Cân bằng",6)
	sky_choice.add_item("Nắng · Trời mát",7)
	sky_choice.add_item("Nắng · Phản xạ ấm",8)
	sky_choice.add_item("Nắng · Bóng sâu",4)
	sky_choice.add_item("Nắng · Dịu",2)
	if sky_choice.get_item_index(review.light.balance)<0:
		sky_choice.add_item("Nắng · Thử nghiệm %d"%review.light.balance,review.light.balance)
	sky_choice.item_selected.connect(func(i:int):
		review.light.balance=sky_choice.get_item_id(i)
		review.choose(review.quality,review.landscape))
	grass_choice=item(light_row,OptionButton.new())
	for label in ["Cỏ · Gốc","Cỏ · Sáng","Cỏ · Dịu","Cỏ · Xòe","Cỏ · Tầng"]:
		grass_choice.add_item(label)
	grass_choice.tooltip_text="CP16 + cảnh quan. Sáng đổi ánh hắt, Dịu giảm tương phản mây, Xòe mở lá, Tầng xen bụi thấp. Gốc khôi phục lúc mở Lab."
	grass_choice.item_selected.connect(func(i:int):
		review.grass_stage=i
		review.choose(review.quality,review.landscape))
	switches=item(v,GridContainer.new())
	switches.columns=2
	switches.add_theme_constant_override("v_separation",0)
	for id in FLAGS:
		var b:CheckBox=item(switches,CheckBox.new())
		b.text=FLAGS[id]
		if id=="low_wood":
			low_wood=b
			b.tooltip_text="Thử gốc mục trên lối đi ở Q07. Chỉ áp dụng cho CP16 có cảnh quan và thực vật."
		b.button_pressed=review.effects[id] if id in review.effects else review.light.get(id)
		b.toggled.connect(_flag.bind(id))
	lamp_choice=item(switches,OptionButton.new())
	for label in ["Đèn Jade · Gốc","Đèn Jade · Dịu","Đèn Jade · Gọn","Đèn Jade · Cỏ","Đèn Jade · Lối đi"]:
		lamp_choice.add_item(label)
	lamp_choice.tooltip_text="Độ lan và màu đèn khi trời tối. Cỏ giữ nguồn Gọn và dịu màu xanh trên nền cỏ. Lối đi mở rộng vùng sáng ở bậc đá và chân cầu thang."
	lamp_choice.item_selected.connect(func(i:int):
		review.light.lamp_profile=i
		review.choose(review.quality,review.landscape))
	var bottom=item(v,HBoxContainer.new())
	debug=item(bottom,OptionButton.new())
	debug.fit_to_longest_item=false
	debug.clip_text=true
	moon_choice=item(bottom,OptionButton.new())
	for label in ["Đêm · Gốc","Đêm · Dịu","Đêm · Đá xám","Đêm · Mát","Đêm · Trăng bạc"]:
		moon_choice.add_item(label)
	moon_choice.tooltip_text="Đổi ánh sáng nền về đêm. So sánh lúc 22 giờ, giữ nguyên đèn Jade."
	moon_choice.item_selected.connect(func(i:int):
		review.light.night_fill=i
		review.choose(review.quality,review.landscape))
	for label in ["Gameplay","AO trên địa hình","Tiếp xúc vật thể","Màu nền trước ánh sáng","Độ sâu camera · 23–49 m"]:
		debug.add_item(label)
	debug.item_selected.connect(func(i):
		review.debug=i
		review.choose(review.quality,review.landscape))
	moss=item(bottom,CheckBox.new())
	moss.text="Rêu bậc"
	moss.tooltip_text="So sánh màu cỏ, rêu và đất ở bậc nửa mét và một mét. Thử tại C03, F19 và P03."
	moss.toggle_mode=true
	moss.toggled.connect(_flag.bind("bank_moss"))
	var footer=item(v,HBoxContainer.new())
	var note=item(footer,Label.new())
	night_button=item(footer,Button.new())
	night_button.size_flags_horizontal=0
	night_button.pressed.connect(review.toggle_night)
	lip=item(footer,OptionButton.new())
	lip.add_item("Bậc · Gốc",2)
	lip.add_item("Bậc · Dịu",3)
	lip.add_item("Bậc · Rõ",4)
	if review.bed<2:lip.add_item("Bậc · %d"%review.bed,review.bed)
	lip.tooltip_text="Dịu giảm viền tối. Rõ giữ thêm bóng sát chân bậc trên đồng cỏ. So sánh ở P09 và O14."
	lip.item_selected.connect(func(i:int):
		review.bed=lip.get_item_id(i)
		review.choose(review.quality,review.landscape))
	note.add_theme_color_override("font_color",Color("b8c9bb"))
	note.text="F10  CP15 ↔ 16   ·   H  Ẩn"
	refresh()

func _flag(value:bool,id:String):
	var review=owner_review
	if id in review.effects:review.effects[id]=value
	else:review.light.set(id,value)
	if id=="low_wood":
		review.refresh_wood()
		return
	review.choose(review.quality,review.landscape)

func refresh():
	var review=owner_review
	var slot:int=(1 if review.quality>=2 else 0)+(2 if review.landscape else 0)
	status.text="THE CREEK    /    "+(["A","B","C","D"][slot] if review.quality else "14")
	var trial:=preload("terrain_proof.gd").selected(review.w.valley)
	var target:int=review.quality+2*trial if review.quality>=2 else review.quality
	option.select(option.get_item_index(target))
	var original:bool=review.before_trial.is_empty()
	trial_button.text="Thử 341" if original else "Hoàn tác"
	trial_button.disabled=original and (not review.active or not review.landscape)
	trial_button.tooltip_text="D · Rìa cây, mỏ tái xanh, rêu, dịu bóng bậc, đèn Cỏ. Giữ các công tắc hiệu ứng." if original else "Khôi phục 5 tùy chọn trước khi thử, kể cả khi bạn vừa chỉnh riêng."
	var comparing:bool=not review.before_night.is_empty()
	night_button.text="Trả đèn" if comparing else "Mát + Cỏ"
	night_button.disabled=not comparing and (review.quality<2 or not review.light.direct or not review.light.night_light)
	night_button.tooltip_text="Khôi phục ánh trời và đèn Jade trước khi thử." if comparing else "Thử Đêm Mát và đèn Cỏ. Giữ nguyên giờ và góc nhìn. Xem rõ ở 22:00."
	if comparing:
		trial_button.disabled=true
		trial_button.tooltip_text="Bấm Trả đèn trước khi đổi thử nghiệm 341."
	if trial:status.text+=[""," · Đá"," · Đồi"," · Dốc"," · Ruộng"," · Mỏ"," · Yên đồi"," · Gò rộng"," · Bờ mỏ"][trial]
	sky_choice.select(sky_choice.get_item_index(review.light.balance))
	moon_choice.select(review.light.night_fill)
	moon_choice.disabled=review.quality<2 or not review.light.direct
	slate_choice.select(slate_choice.get_item_index(review.outcrop))
	slate_choice.disabled=not review.landscape
	tree_choice.select(tree_choice.get_item_index(review.crown.variant))
	tree_choice.disabled=not review.active or not review.light.vegetation
	sky_choice.disabled=review.quality<2 or not review.light.direct
	for i in 4:matrix_buttons[i].set_pressed_no_signal(review.quality>0 and i==slot)
	for b in switches.get_children():b.disabled=review.quality<2
	low_wood.set_pressed_no_signal(review.effects.low_wood)
	low_wood.disabled=not (review.active and review.landscape and review.light.vegetation)
	grass_choice.disabled=not (review.active and review.landscape and review.light.vegetation)
	grass_choice.select(0 if grass_choice.disabled else review.grass_stage)
	lamp_choice.select(review.light.lamp_profile)
	lamp_choice.disabled=review.quality<2 or not review.light.night_light
	moss.set_pressed_no_signal(review.effects.bank_moss)
	moss.disabled=not review.active or not review.effects.ground
	lip.select(lip.get_item_index(review.bed))
	lip.disabled=moss.disabled or review.bed<2
	debug.disabled=review.quality<2
	debug.select(review.debug)
