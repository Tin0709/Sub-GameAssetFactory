extends RefCounted
## Small fixed dressing in the streamed decor batch. Keep all interactive
## furniture owned by its existing Inspector slot. Local +Z faces the street.
static func fit(k):
	var old=k.frame
	var layer=k.layer
	k.layer="decor"
	# The seed exchange begins at the front door. A shallow tray below
	# the letter sorter keeps the wet boots out of the writing alcove.
	k.at(-1.292,0.,k.depth-.1655,180.)
	k.box(0,.026,.412,.945,.048,.547,"54443b",k.PLASTIC,.008)
	for x in [-.148,.148]:k.boot(x,.05,.412,.233,.438,.406,"536449")
	k.hit(0,.243,.412,.604,.486,.428)
	k.box(0,1.572,.036,.997,.676,.072,k.WALNUT,k.WOOD,.009)
	k.box(0,1.361,.176,1.062,.099,.352,k.HONEY,k.WOOD,.011)
	for i in 3:
		var x=(i-1)*.287
		var h=[.298,.349,.269][i]
		k.box(x,1.4105+h*.5,.16,.249,h,.124,["8a492d","d09a48","58705c"][i],k.print_face(43,k.CLOTH,k.Faces.COVER))
		k.box(x,1.41+h*.72,.227,.166,.061,.01,k.LINEN,k.CLOTH)
	k.box(0,1.474,.267,.994,.127,.067,k.CEDAR,k.WOOD,.008)
	# Pine-green woven mat and the narrow bedside runner.
	mat(k,.22,4.791,1.514,.87,"3e6657")
	mat(k,-2.846,-3.231,.972,2.462,"4d7282")
	# A propagated cutting by the west end of the living-room window.
	k.at(1.827,.002,-5.031)
	k.earthen(0,0,0,.574,.521)
	k.hit(0,.25,0,.467,.5,.467)
	for i in 6:
		var a=TAU*i/6.
		var h=[.628,.428,.719,.471,.572,.36][i]
		k.at(1.827,.401,-5.031,rad_to_deg(a))
		k.box(0,h*.5,.077,.034,h,.037,"496037",k.WOOD)
		k.frame=k.frame.translated_local(Vector3(0,h,.077)).rotated_local(Vector3.RIGHT,1.06)
		k.sculpt(k.Form.LEAF,0,.149,0,.205,.359,.042,["759342","4f7239","9caa46"][i%3],k.print_face(45,k.CLOTH,k.Faces.PAIR))
	# A wash towel on two brass brackets, clear of the pocket door.
	k.at(1.179,0.,-3.634,-90.)
	for side in [-1.,1.]:k.box(side*.381,1.395,.081,.055,.08,.162,k.HONEY,k.METAL)
	k.box(0,1.395,.185,.882,.055,.046,k.SILVER,k.METAL)
	k.box(.046,1.096,.23,.476,.664,.044,"648a8b",k.CLOTH,.012)
	k.box(.046,.849,.256,.476,.052,.008,k.LINEN,k.CLOTH)
	k.frame=old
	k.layer=layer

static func mat(k,x,z,w,d,tone):
	k.at(x,.011,z)
	k.box(0,0,0,w,.018,d,tone,k.print_face(35,k.CLOTH,k.Faces.TOP))
	for side in [-1.,1.]:
		k.box(0,.011,side*(d*.5-.091),w-.066,.004,.046,k.LINEN,k.CLOTH)
