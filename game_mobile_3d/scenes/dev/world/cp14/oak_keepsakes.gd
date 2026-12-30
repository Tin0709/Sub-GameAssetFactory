extends RefCounted
const H=preload("household.gd")

static func fit(k):
	if "--prior-oak-interior" in OS.get_cmdline_user_args():return
	var old=k.frame
	var layer=k.layer
	k.layer="decor"
	match k.address:
		"Oak-2":_hale(k)
		"Oak-3":_parrish(k)
		"Oak-4":_tyler(k)
		"Oak-5":_avery(k)
		"Oak-6":_monroe(k)
	k.frame=old
	k.layer=layer

static func _hale(k):
	# Uniform from the driveway hoop. The two bedroom door trims leave a
	# narrow pier in the hall, enough for pegs and a team jersey.
	k.at(-1.879,0.,.984,90.)
	H.hooks(k,1.214,1.962)
	for x in [-.41,0.,.41]:
		k.box(x,1.96,.12,.068,.07,.096,k.HONEY,k.WOOD)
	k.box(0,1.823,.15,.044,.216,.044,k.SILVER,k.METAL)
	k.box(0,1.743,.154,.614,.043,.036,k.HONEY,k.WOOD)
	k.box(0,1.261,.153,.686,.815,.049,"a33324",k.CLOTH)
	for s in [-1.,1.]:
		k.box(s*.197,1.723,.153,.146,.109,.049,"a33324",k.CLOTH)
		k.box(s*.291,1.255,.183,.048,.754,.011,k.LINEN,k.CLOTH)
	H.motif(k,0,1.33,.182,["#####","...##","...#.","..##.","..#..",".##..",".#..."],{"#":"ffda88"})
	k.box(0,.933,.182,.66,.045,.009,k.LINEN,k.CLOTH)
	H.cloth(k,k.entrance,3.3,1.39,2.26,"4e666b","cea067")
	# Cork strip above the dining table. Letter, class portrait, game tickets.
	k.at(1.341,0.,-3.13,90.)
	k.box(0,1.65,.04,1.48,.91,.08,"935f3c",k.WOOD)
	k.box(0,1.65,.09,1.362,.792,.02,"be8957",k.CLOTH)
	for i in 3:
		var x=(i-1)*.437
		var y=[1.73,1.61,1.68][i]
		k.box(x,y,.106,.373,.445,.012,k.LINEN,k.CLOTH)
		k.box(x,y+.188,.13,.06,.061,.036,k.WINE,k.PLASTIC)
		if i==1:
			H.motif(k,x,y,.116,["bbbb","baab","baab","bdab","bddd","dddd"],{"b":"405565","a":"dfa16d","d":"98372a"})
		else:
			for j in 3:k.box(x-.033,y+.065-.081*j,.116,.211-.032*j,.028,.008,"906a49",k.CLOTH)

static func _parrish(k):
	# Quilt aired on the hall rail. Alternate indigo and rust squares.
	k.at(-1.879,0.,(k.bedroom_door()+k.flex_door())*.5,90.)
	k.box(0,2.253,.06,1.804,.078,.12,k.HONEY,k.WOOD)
	k.box(0,1.596,.11,1.704,1.304,.056,"894538",k.CLOTH)
	for i in 4:
		for j in 3:
			var x=(i-1.5)*.389
			var y=1.596+(j-1)*.389
			k.box(x,y,.144,.388,.388,.012,"476466" if (i+j)%2 else "c77946",k.CLOTH)
			H.motif(k,x,y,.154,["..a..",".aba.","ab.ba",".aba.","..a.."],{"a":"ffe7ad","b":"813931"})
	for x in [-.674,0.,.674]:k.box(x,2.24,.139,.102,.129,.05,k.LINEN,k.CLOTH)
	H.cloth(k,-.31,2.2,1.244,4.15,"91503c","e3bd77")
	# Preserving jars get the shaded wall rather than a windowsill.
	k.at(1.341,0.,-3.552,90.)
	H.ledge(k,1.65,1.617,.265)
	for i in 5:
		var x=(i-2)*.301
		var h=[.35,.35,.27,.32,.32][i]
		k.box(x,1.617+h*.5,.141,.225,h,.206,["903637","9d4236","9d752a","727939","647239"][i],k.CHINA,.017)
		k.box(x,1.643+h,.141,.236,.052,.217,"d7aa67",k.METAL)
		k.box(x,1.761,.25,.139,.087,.012,k.LINEN,k.CLOTH)

static func _tyler(k):
	# Cast-iron skillets near the backyard grill and a mat for muddy boots.
	k.at(1.316,0.,-.53,90.)
	H.hooks(k,2.094,2.125)
	for i in 3:
		var x=[-.68,-.04,.696][i]
		var w=[.48,.59,.417][i]
		k.box(x,2.124,.122,.064,.061,.10,k.HONEY,k.METAL)
		k.box(x,1.969,.131,.106,.365,.058,k.IRON,k.METAL)
		k.box(x,1.801-w*.5,.113,w,w,.13,"3b4649",k.METAL,.053)
		k.box(x,1.801-w*.5,.187,w-.11,w-.11,.018,"242f36",k.METAL,.007)
	H.cloth(k,3.61,-4.066,2.87,.883,"465955","d9a457")
	# An unfinished reading corner upstairs above the dining room.
	k.layer="decor_up"
	k.at(3.54,k.H,.081)
	H.ledge(k,1.717,1.884)
	H.field_guides(k,-.688,1.884,["47514b","ad5441","cb9349","467480","80553b"])
	H.field_guides(k,.26,1.884,["916645","b17a4f","4e726f","704c47","c59a68"])
	k.at(-1.316,k.H,-1.54,-90.)
	H.frame(k,0,1.77,1.54,.96,"58617c")
	H.motif(k,0,1.77,.076,["..............ss....",".............ssss...","....g........ssss...","...ggg..g.....ss....","..gggggggg.....b....",".gggggggggg...bbb...","gggggggggggg.bbbbb..","ggggbbbgggggbbbbbbb.","gggbbbbbggbbbbbbbbbb","bbbbbbbbbbbbbbbbbbbb"],{"s":"ffd191","g":"799889","b":"304558"})
	H.cloth(k,3.427,2.372,1.48,1.812,"b38154","744032",k.H)

# Tyler keeps a sighting log beside the field guides. Anchor the props
# to the actual 750 mm table top. Only the spare room has this setting.
static func field_notes(k):
	k.box(-.041,.763,.05,.543,.026,.357,"386462",k.CLOTH)
	for side in [-1,1]:
		var x=-.041+side*.126
		k.box(x,.786,.05,.246,.02,.33,"f3e1bc",k.CLOTH)
		for i in (4 if side<0 else 2):
			k.box(x,.798,-.046+i*.052,.148+.027*(i%2),.004,.011,"977555",k.CLOTH)
	k.box(.31,.763,.083,.026,.026,.262,"e0a342",k.WOOD)
	k.box(.31,.763,.225,.026,.026,.022,"ac5344",k.WOOD)
	# Compact binoculars on the window side of the ledger.
	for side in [-1,1]:
		var x=-.623+side*.079
		k.box(x,.817,-.089,.129,.134,.227,"364238",k.METAL,.015)
		k.box(x,.817,-.211,.114,.114,.017,"4c7074",k.GLAZE)
		k.box(x,.817,.059,.091,.091,.069,k.IRON,k.METAL,.01)
	k.box(-.623,.821,-.053,.04,.043,.091,k.IRON,k.METAL)

static func _avery(k):
	# Field sketches face the survey desk. Tails, crests and wing patches
	# read in profile even from the entrance.
	# Keep the existing survey map clear. One sketch by the writing
	# table, its mate on the kitchen side of the wet wall.
	for i in 2:
		if i==0:k.at(-2.759,0.,k.split_z()+.081)
		else:k.at(1.341,0.,-2.951,90.)
		var x=0.
		H.frame(k,x,1.982,.925,1.028,"eddbaa")
		H.motif(k,x,2.002,.076,["......a.....","......aaa...",".....aaba...",".....aaabbc.","....aaaaa...","...adddaa...","..addddae...","..dddddee...","..addeee....",".ad..b.b....","ad..bbbbbbbb","d..........."],{"a":"b33528" if i==0 else "416a88","b":"523c2e","c":"e19733","d":"6a302a" if i==0 else "2f464f","e":"cf6141" if i==0 else "bc7744"})
	k.at(-2.759,0.,k.split_z()+.081)
	H.ledge(k,1.215,1.017)
	H.field_guides(k,-.39,1.017,["9d6036","b58b41","42726b","804635","936941"])
	H.field_guides(k,.163,1.017,["b57348","655d48","3a6b72"])
	H.cloth(k,3.17,-3.417,2.96,.844,"587667","d2ae73")

static func _monroe(k):
	# A brass little-league prize and baseballs on the kitchen side of
	# the TV partition. The bat stays outside, by the practice ground.
	k.at(4.26,0.,.081)
	H.ledge(k,1.475,1.488,.31)
	k.box(-.381,1.541,.141,.42,.106,.22,k.WALNUT,k.WOOD)
	k.box(-.381,1.687,.141,.095,.186,.106,"e8ad47",k.METAL)
	k.box(-.381,1.826,.141,.266,.092,.179,"e5a643",k.METAL)
	k.box(-.381,1.951,.141,.383,.158,.223,"ffbf4a",k.METAL,.018)
	for s in [-1.,1.]:
		k.box(-.381+.236*s,1.994,.14,.089,.052,.062,"e8ad47",k.METAL)
		k.box(-.381+.25*s,1.911,.14,.059,.114,.062,"e8ad47",k.METAL)
		k.box(-.381+.197*s,1.854,.14,.165,.043,.062,"e8ad47",k.METAL)
	H.frame(k,.327,1.944,.579,.63,"395d5c")
	H.motif(k,.327,1.944,.076,["...a...","..aba..",".abbaaa","aabbbaa",".aabaa.","..aaa..","...a..."],{"a":"eacc86","b":"99532d"})
	for x in [.19,.448]:
		k.box(x,1.579,.195,.182,.182,.178,"eee0be",k.CLOTH,.029)
		for s in [-1.,1.]:k.box(x+s*.041,1.579,.287,.015,.096,.006,k.WINE,k.CLOTH)
	H.cloth(k,.222,4.138,1.512,2.473,"8d402b","edc577")
