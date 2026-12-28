extends "res://scenes/dev/architecture/creek/firehouse.gd"
## Same house, doors and equipment as the Lab. Facing the diner leaves
## 6.536 m for the shared drive. Put the volunteers parallel to the wall.
func staff_bays():
	for j in 3:
		box(12.159,-.004,-3.56+j*6.34,2.36,.018,.091,CREAM,STONE)
	for j in 2:
		box(13.307,-.004,-.39+j*6.34,.094,.018,6.248,CREAM,STONE)
	# Wheel-side curb with two scuppers below the casement windows.
	for j in 3:
		box(10.944,.06,-1.477+j*4.291,.178,.156,3.946,SAND,STONE,.012)

func shell():
	super.shell()
	var saved=frame
	layer="roof"
	# Keep the original fan housings and place paired exhaust heads above
	# the engine hall. Small static collars tie each head into the roof.
	for j in 2:
		var x=-5.065+j*2.47
		at(x,5.738,-3.78)
		box(0,.023,0,1.63,.046,1.35,"343638",TAR)
		box(0,.25,.576,1.211,.31,.044,IRON,RIB)
		box(-.41,.385,.608,.258,.038,.035,"ddb975",METAL)
		frame=frame.translated_local(Vector3(0,.015,0)).scaled_local(Vector3.ONE*.65)
		preload("pike_roof.gd").fan(self,0.,-.28+j*.86)
		at(x,5.738,-3.78)
		box(0,.19,-1.284,.685,.341,1.51,"929d9a",METAL,.014)
		for side in [-.75,-1.62]:
			box(0,.186,side,.744,.386,.072,"627076",METAL)
		box(0,.014,-2.068,1.08,.028,.774,INK,TAR)
		box(0,.196,-2.,.768,.391,.499,"7e8988",METAL,.019)
	# Radio aerial on the dispatch wing, clear of the siren.
	at(8.85,3.24,3.96)
	box(0,.03,0,.72,.06,.72,INK,TAR)
	box(0,.204,0,.496,.296,.512,STEEL,METAL,.014)
	box(0,1.275,0,.106,1.877,.106,SILVER,METAL)
	box(0,2.96,0,.044,1.563,.044,STEEL,METAL)
	for y in [.54,2.194]:box(0,y,0,.126,.087,.132,IRON,METAL)
	for side in [-1.,1.]:
		box(.29*side,2.03,0,.557,.05,.06,STEEL,METAL)
		box(.54*side,2.03,0,.047,.856,.051,"9da6a1",METAL)
	frame=saved
	layer="walls"
