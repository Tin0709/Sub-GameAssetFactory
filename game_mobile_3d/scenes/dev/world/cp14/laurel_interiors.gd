extends RefCounted
## Laurel Lane. The furniture is fitted to the finished wall face, outside
## the baseboard. Each floor piece has one hull and one stable Studio slot.
const H=preload("household.gd")
const SOURCE="../../world/cp14/laurel_interiors.gd::"

static func enabled():
	return "--prior-laurel-interior" not in OS.get_cmdline_user_args()

static func fit(k):
	if not enabled():return
	var previous=k.frame
	var layer=k.layer
	k.layer="decor"
	match k.address:
		"Laurel-0":_lowe(k)
		"Laurel-1":_norton(k)
		"Laurel-2":_spence(k)
		"Laurel-3":_holt(k)
		"Laurel-4":_reed(k)
	k.frame=previous
	k.layer=layer

static func _pier(k):
	k.at(-1.879,0.,(k.bedroom_door()+k.flex_door())*.5,90.)

static func _lowe(k):
	# Low shelves for children, returns slot and date stamp above. The
	# library cart out on the sidewalk uses the same blue-green enamel.
	_pier(k)
	k.tag_item("lending_case","Tủ sách luân chuyển","living","library","lowe",SOURCE+"_lowe","Hành lang")
	k.hit(0,.72,.249,1.71,1.44,.422)
	k.box(0,.065,.23,1.536,.13,.354,"25444c",k.WOOD)
	k.box(0,.728,.071,1.565,1.225,.066,"244752",k.WOOD)
	for s in [-1.,1.]:
		k.box(.81*s,.747,.235,.085,1.263,.402,"42696a",k.WOOD,.012,0.,true)
	for y in [.147,.575,1.006]:
		k.box(0,y,.254,1.535,.069,.319,"4f817b",k.WOOD)
	k.box(0,1.398,.243,1.772,.095,.448,k.HONEY,k.WOOD,.018)
	k.part_name="Sách và ngăn trả"
	# Stagger groups, leaving a few gaps for books still on loan.
	for j in 2:
		var y=.182+j*.428
		for i in 9:
			var a=(i-4)*.157
			if (i+j*6)%7==0:continue
			var h=.239+.029*((i*3+j)%4)
			k.box(a,y+h*.5,.247,.137,h,.267,["be6240","ddab54","633939","658780","384865","be9269"][(i+j*3)%6],k.CLOTH)
			k.box(a,y+.075,.385,.095,.055,.01,k.LINEN,k.CLOTH)
			if i%3:k.box(a,y+h-.056,.385,.129,.024,.01,"dfb075",k.CLOTH)
	k.box(0,1.205,.25,1.53,.33,.325,k.CEDAR,k.WOOD)
	k.box(0,1.223,.419,1.127,.154,.024,k.WALNUT,k.WOOD)
	k.box(0,1.225,.435,.967,.089,.008,"231e23",k.METAL)
	k.box(0,1.147,.454,1.109,.044,.084,"d29e56",k.METAL)
	k.part_name="Dấu ngày và phiếu mượn"
	k.box(.519,1.481,.227,.318,.065,.221,k.IRON,k.METAL)
	k.box(.519,1.545,.227,.226,.066,.163,k.CEDAR,k.WOOD)
	k.box(.519,1.647,.227,.089,.146,.095,k.WALNUT,k.WOOD)
	k.box(.519,1.717,.227,.168,.09,.138,k.WALNUT,k.WOOD,.018)
	for i in 3:
		k.box(-.395+i*.028,1.48+i*.063,.234,.396,.062,.279,k.LINEN,k.CLOTH)
	k.end_item()
	# A print of the library's night owl hangs over the return slot.
	H.frame(k,0,2.165,1.086,.877,"254452")
	H.motif(k,0,2.164,.076,[".a.......a...ss",".aa.....aa...ss",".aaaaaaaaa.....",".ayyyayyya.....",".aydyaydya.....",".ayyyayyya.....","..aaasaaa......","..awwawwa......","..aawwwaa......","...aaaaa.......","====s=s======.."],{"a":"b57b46","y":"fadd98","s":"eda943","d":"241d23","w":"e8c090","=":"966034"})
	H.cloth(k,-.355,1.495,1.114,2.97,"477374","f4c881")
	# At the bedroom end of the partition, a place to read after hours.
	k.at(-3.21,0.,k.split_z()-.081,180.)
	H.ledge(k,1.41,1.219,.243)
	H.field_guides(k,-.498,1.219,["815341","cb973a","8c4330","324766","3f785f"])
	for j in 2:k.box(.357,1.269+j*.10,.125,.439,.1,.21,[k.WINE,k.DENIM][j],k.CLOTH)

static func _norton(k):
	# A restored floor radio lives on the lounge side of the dining wall.
	k.at(5.856,0.,.081)
	k.tag_item("console_radio","Radio tủ gỗ","living","receiver","walnut",SOURCE+"_norton","Phòng khách")
	k.hit(0,.576,.298,1.373,1.152,.522)
	for side in [-1.,1.]:
		k.box(side*.523,.118,.292,.154,.228,.394,k.WALNUT,k.WOOD,.012)
	k.box(0,.671,.288,1.35,.936,.496,k.WALNUT,k.WOOD,.021)
	k.box(0,1.146,.292,1.411,.088,.539,k.CEDAR,k.WOOD,.013)
	k.part_name="Lưới loa"
	k.box(0,.532,.545,1.206,.518,.027,"9e744d",k.CLOTH)
	for i in 9:k.box((i-4)*.134,.529,.572,.038,.524,.027,k.WALNUT,k.WOOD)
	k.part_name="Kim dò đài"
	k.box(0,.965,.555,.785,.213,.038,"dec07e",k.METAL)
	k.box(0,.965,.58,.742,.159,.015,"223636",k.GLAZE)
	for i in 9:k.box((i-4)*.078,.992,.593,.013,.035+(.029 if i%2==0 else 0.),.012,"ead7a4",k.CLOTH)
	k.box(-.115,.959,.609,.024,.138,.018,"e07940",k.METAL)
	for side in [-1.,1.]:
		k.box(side*.508,.96,.575,.158,.16,.086,k.IRON,k.PLASTIC,.037)
		k.box(side*.508,.96,.627,.091,.09,.024,"dda967",k.METAL)
	k.end_item()
	# Two spare croquet mallets live by the entrance, not on the lawn.
	_pier(k)
	H.hooks(k,1.391,1.498)
	for i in 2:
		var x=(i-.5)*.707
		var c=["9b3931","306568"][i]
		for s in [-1.,1.]:k.box(x+.154*s,1.505,.136,.079,.089,.226,k.HONEY,k.WOOD)
		k.box(x,1.641,.143,.49,.184,.174,k.CEDAR,k.WOOD,.016)
		for s in [-1.,1.]:k.box(x+.166*s,1.641,.143,.064,.193,.183,c,k.CLOTH)
		k.box(x,1.097,.143,.068,.91,.068,k.HONEY,k.WOOD)
		k.box(x,.722,.143,.087,.239,.087,c,k.CLOTH)
	# Braided rush mat in the same warm shades as the brick path.
	k.at(-.123,0.,4.136)
	k.box(0,.011,0,1.566,.018,.861,"8d5c36",k.CLOTH)
	for j in 5:
		k.box(0,.022,(j-2)*.157,1.43,.006,.117,"c69557" if j%2 else "b58043",k.CLOTH)
	# Handwritten score, with clips in the two wicket colours.
	k.at(1.341,0.,-2.662,90.)
	k.box(0,1.687,.035,1.07,.924,.07,"446657",k.WOOD)
	for s in [-1.,1.]:
		k.box(.24*s,1.688,.078,.433,.681,.019,k.LINEN,k.CLOTH)
		k.box(.24*s,2.013,.112,.191,.126,.06,"9b3931" if s<0 else "306568",k.METAL)
		for j in 4:k.box(.24*s-.032,1.809-j*.105,.091,.251-fmod(j+s+1.,3.)*.042,.032,.008,k.WALNUT,k.CLOTH)

static func _spence(k):
	# Air the dye samples in the sewing room. The rack has broad feet,
	# not a floating towel bar. Colours follow the three garden beds.
	k.at(-2.041,0.,4.664,-90.)
	k.tag_item("dye_horse","Giá hong vải nhuộm","decor","swatch","maple",SOURCE+"_spence","Phòng may")
	k.hit(0,.762,.264,1.284,1.524,.438)
	for s in [-1.,1.]:
		k.box(s*.557,.076,.274,.161,.152,.461,k.CEDAR,k.WOOD,.011)
		k.box(s*.557,.819,.274,.088,1.485,.095,k.HONEY,k.WOOD,.011,0.,true)
		k.box(s*.558,1.435,.333,.056,.056,.027,k.IRON,k.METAL)
	k.box(0,.242,.274,1.045,.088,.096,k.CEDAR,k.WOOD)
	k.box(0,1.437,.273,1.065,.077,.077,k.CEDAR,k.WOOD)
	k.part_name="Ba dải màu"
	for i in 3:
		var x=(i-1)*.324
		var h=[.874,1.057,.763][i]
		var c=["995272","db9835","69817e"][i]
		k.box(x,1.439,.272,.282,.116,.142,c,k.CLOTH,.013)
		k.box(x,1.395-h*.5,.318,.282,h,.041,c,k.CLOTH)
		k.box(x,1.395-h*.26,.223,.282,h*.52,.041,c,k.CLOTH)
		for y in [.083,.169]:k.box(x,1.395-h+y,.343,.281,.041,.011,k.LINEN,k.CLOTH)
	k.end_item()
	# Cross-stitched star and narrow runner connect the porch to the studio.
	_pier(k)
	if "--prior-rod" not in OS.get_cmdline_user_args():
		for s in [-1.,1.]:
			k.box(s*.688,2.238,.018,.088,.146,.036,k.IRON,k.METAL)
			k.box(s*.688,2.208,.086,.069,.036,.107,k.IRON,k.METAL)
	k.box(0,2.262,.074,1.561,.073,.089,k.WALNUT,k.WOOD)
	k.box(0,1.573,.098,1.264,1.242,.036,"386065",k.CLOTH)
	for x in [-.519,0.,.519]:k.box(x,2.199,.102,.114,.194,.065,k.HONEY,k.CLOTH)
	for s in [-1.,1.]:k.box(0,1.569+.537*s,.124,1.263,.055,.014,"e5b474",k.CLOTH)
	H.motif(k,0,1.572,.12,["...q...q...","...qq.qq...","...qqqqq...","rrrqqyqqrrr",".rrqywyqrr.","..qywwwyq..",".rrqywyqrr.","rrrqqyqqrrr","...qqqqq...","...qq.qq...","...q...q..."],{"r":"b65a44","q":"edaa4b","y":"ffe4a6","w":"fff2cf"})
	for i in 8:k.box((i-3.5)*.151,.904,.096,.079,.094,.036,k.LINEN,k.CLOTH)
	H.cloth(k,-.372,2.745,1.52,4.513,"94463b","d5a249")

static func _holt(k):
	# Sprout the seedlings under the east sash. Keep seed envelopes in the drawers.
	# Leave the end of the fridge and the path to the rear wood store clear.
	k.at(k.width-.192,0.,-2.316,-90.)
	k.tag_item("seed_press","Tủ ngăn kéo đựng hạt giống","kitchen","packets","sage",SOURCE+"_holt","Bếp")
	k.hit(0,.485,.264,1.222,.97,.442)
	k.box(0,.068,.242,1.076,.132,.371,"37433a",k.WOOD)
	k.box(0,.506,.225,1.193,.768,.375,"455c50",k.WOOD)
	k.box(0,.942,.269,1.261,.104,.475,k.HONEY,k.WOOD,.016)
	k.part_name="Ngăn hạt và thẻ giấy"
	for i in 3:
		for j in 3:
			var x=(i-1)*.383
			var y=.265+j*.238
			k.box(x,y,.432,.358,.212,.046,"7a896b" if (i+j)%3 else "6e7863",k.WOOD)
			k.box(x,y+.026,.468,.183,.096,.027,"c09350",k.METAL)
			k.box(x,y+.035,.487,.131,.05,.011,"fff1cc",k.CLOTH)
			k.box(x,y-.035,.489,.127,.034,.064,k.WALNUT,k.METAL)
	k.part_name="Cây giống và khay gỗ"
	k.box(-.184,1.035,.262,.704,.082,.302,k.CEDAR,k.WOOD)
	for i in 3:
		var x=-.184+(i-1)*.213
		k.box(x,1.17,.255,.182,.189,.183,"a35436",k.CHINA)
		k.box(x,1.254,.255,.201,.059,.207,"d57a52",k.CHINA)
		k.box(x,1.284,.255,.161,.016,.163,"503931",k.WOOD)
		var h=.124+.071*i
		k.box(x,1.29+h*.5,.255,.046,h,.051,"49663a",k.CLOTH)
		for s in [-1.,1.]:
			var high=s if i%2 else -s
			k.box(x+.047*s,1.257+h+high*.048,.255,.117,.059,.094,"79954d" if high>0 else "538045",k.CLOTH)
			k.box(x+.083*s,1.302+h+high*.048,.255,.067,.047,.073,"a6ba56" if high>0 else "73913c",k.CLOTH)
	for i in 3:k.box(.351+i*.012,1.02+.052*i,.245,.276,.051,.231,["a88156","dfcc8b","e7dca7"][i],k.CLOTH)
	k.end_item()
	# Gather the day's herbs next to the typewriter before noting the harvest.
	_pier(k)
	H.hooks(k,1.337,1.803)
	for i in 3:
		var x=(i-1)*.413
		k.box(x,1.801,.129,.082,.091,.142,k.HONEY,k.WOOD)
		k.box(x,1.584,.158,.046,.422,.04,"986640",k.WOOD)
		k.box(x,1.427,.158,.135,.166,.115,"597139",k.CLOTH)
		for j in 3:
			var h=.302+.072*((i+j*2)%3)
			var c=["708450","9a924c","527160"][i]
			k.box(x+(j-1)*.072,1.379-h*.5,.147+.042*(j%2),.079,h,.101,c,k.CLOTH)
			for side in [-1.,1.]:
				k.box(x+(j-1)*.096,1.392-h*.8+side*.078,.207+.04*(j%2),.112,.103,.064,Color(c).lightened(.09 if side>0. else .015),k.CLOTH)
		k.box(x,1.476,.158,.158,.057,.127,k.LINEN,k.CLOTH)
	# Striped garden mat. The corner clears the arm of the sofa.
	k.at(.089,0.,3.971)
	k.box(0,.011,0,1.652,.018,.94,"44563c",k.CLOTH)
	for i in 9:
		k.box((i-4)*.169,.023,0,.103,.006,.804,"708457" if i%3 else "ae9c5b",k.CLOTH)

static func add_place(k,family:="reed",cloth:="486076",cup_color:="52779a",seat_id:="seat-c",room:="Bếp"):
	var slot=k.furnishing_slot
	var table=k.frame
	k.furnishing_slot=seat_id
	k.tag_item("plate","Đĩa nhỏ","kitchen",seat_id,family,SOURCE+"add_place",room)
	k.box(.542,.801,-.204,.333,.014,.385,cloth,k.print_face(35,k.CLOTH,k.Faces.TOP))
	k.sculpt(k.Form.PLATE,.526,.834,-.205,.273,.052,.273,k.MILK,k.print_face(36,k.CHINA,k.Faces.COVER))
	k.end_item()
	k.mug(.228,.795,-.27,cup_color)
	k.frame=table.translated_local(Vector3(1.132,0.,-.082)).rotated_local(Vector3.UP,PI*.5)
	k.chair(0.,0.)
	k.frame=table
	k.furnishing_slot=slot

static func _reed(k):
	# A low shoe bench near the door. Put the muddy cleats below the seat.
	k.at(-1.879,0.,4.819,90.)
	k.tag_item("changing_bench","Ghế thay giày đá bóng","living","boots","reed",SOURCE+"_reed","Sảnh")
	k.hit(0,.265,.329,1.692,.53,.565)
	for s in [-1.,1.]:
		k.box(.739*s,.249,.324,.113,.494,.473,"42616a",k.WOOD,.011)
	k.box(0,.108,.324,1.368,.068,.434,k.CEDAR,k.WOOD)
	k.box(0,.478,.328,1.705,.102,.579,k.HONEY,k.WOOD,.019)
	k.part_name="Giày thể thao"
	for i in 4:
		var x=[-.478,-.243,.212,.424][i]
		var c="413836" if i<2 else "993c31"
		k.box(x,.166,.341,.186,.05,.386,k.LINEN,k.PLASTIC)
		k.box(x,.239,.341,.184,.102,.361,c,k.CLOTH,.016)
		k.box(x,.314,.229,.173,.095,.141,c,k.CLOTH)
		k.box(x,.297,.367,.12,.026,.062,k.LINEN,k.CLOTH)
	k.part_name="Áo tập"
	for i in 2:
		k.box(-.448,.576+.095*i,.309,.533,.093,.366,["32536c","467894"][i],k.CLOTH,.012)
		k.box(-.321,.576+.095*i,.497,.055,.085,.011,"ffd8a0",k.CLOTH)
	k.end_item()
	H.hooks(k,1.667,1.896)
	for x in [-.501,-.085,.429]:k.box(x,1.901,.13,.076,.079,.116,k.HONEY,k.WOOD)
	k.box(.429,1.476,.147,.341,.914,.048,"923938",k.CLOTH)
	for i in 5:k.box(.429,1.074+i*.185,.176,.341,.073,.012,"efc885",k.CLOTH)
	# Ribbed rubber tray by the bench drains muddy boots.
	k.at(-.177,0.,4.842)
	k.box(0,.012,0,1.551,.02,1.181,"29393c",k.PLASTIC)
	for i in 9:k.box((i-4)*.156,.028,0,.068,.012,1.072,"46585e",k.PLASTIC)
	# Game schedule with the colours of the away and home strips.
	_pier(k)
	k.box(0,1.623,.042,1.375,1.031,.084,k.CEDAR,k.WOOD)
	k.box(0,1.625,.091,1.204,.881,.014,k.LINEN,k.CLOTH)
	for i in 3:
		var y=1.871-.247*i
		k.box(-.387,y,.107,.186,.157,.018,k.WINE if i!=1 else k.DENIM,k.CLOTH)
		k.box(.088,y,.107,.613-.104*i,.051,.018,k.CORD,k.CLOTH)
		k.box(.451,y,.107,.117,.123,.018,"dba243",k.CLOTH)
	# Number 9 sketched over the child's bed, across from the play field.
	k.at(-2.041,0.,-4.739,-90.)
	H.frame(k,0,1.634,1.251,1.074,"923938")
	H.motif(k,0,1.628,.076,[".wwwwww.","ww....ww","ww....ww","ww....ww",".wwwwwww","......ww","......ww",".....ww.",".wwwww.."],{"w":"ffe4ab"})
	for s in [-1.,1.]:k.box(s*.479,1.638,.077,.073,.993,.011,"e1b75e",k.CLOTH)
