extends RefCounted
## Price family alterations. The red gable motif returns in three pieced flowers.
const SOURCE="../../world/price_hems.gd::"
const BIND="2d5655"
const MUSLIN="f4dcaa"
const MADDER="b94530"
const BRASS="e1a545"

static func porch(k,center:float,rail:float):
	var saved=k.frame
	k.at(center,0,rail)
	k.tag_item("price_counterquilt","Chăn hoa nhà Price","decor","rail","madder",SOURCE+"porch","Hiên")
	var base=k.frame
	k.box(0,.927,0,1.872,.031,.204,BIND,k.CLOTH,.008)
	for i in [-1,0,1]:
		var x=i*.624
		var dye=MADDER if i else BIND
		# Gathers between panels hide the change of slope. The two drops
		# rest on opposite edges of the same 129 mm wooden rail.
		var drop=[.382,.454,.419][i+1]
		k.box(x,.92-drop*.5,-.081,.624,drop,.026,"d0ae81",k.CLOTH,.006)
		k.box(x,.92-drop,-.084,.624,.034,.035,BIND,k.CLOTH,.006)
		k.box(x,.991-drop,-.1,.559,.037,.014,dye,k.CLOTH)
		var lean=Basis(Vector3.RIGHT,-[.045,.084,.029][i+1])
		k.frame=base*Transform3D(lean,Vector3(0,.92,.081)-lean*Vector3(0,.92,.081))
		drop=[.675,.716,.652][i+1]
		k.box(x,.92-drop*.5,.081,.624,drop,.029,MUSLIN,k.CLOTH,.006)
		k.box(x,.92-drop,.085,.624,.04,.04,BIND,k.CLOTH,.006)
		k.box(x,.879,.101,.624,.028,.013,MADDER,k.CLOTH)
		if i:
			k.box(x+i*.295,.92-drop*.5,.101,.034,drop,.015,BIND,k.CLOTH)
		else:
			for side in [-1,1]:
				k.box(side*.312,.574,.076,.038,.699,.062,"c79d63",k.CLOTH,.009)
		k.box(x,.574,.103,.217,.217,.022,BRASS,k.CLOTH)
		for s in [-1,1]:
			k.box(x,.574+s*.163,.103,.215,.106,.022,dye,k.CLOTH)
			k.box(x+s*.162,.574,.103,.105,.214,.022,dye,k.CLOTH)
			for t in [-1,1]:
				k.box(x+s*.172,.574+t*.172,.103,.095,.095,.022,dye,k.CLOTH)
		k.box(x,.574,.118,.103,.103,.012,MUSLIN,k.CLOTH)
		k.frame=base
	k.end_item()
	k.at(center-.149,2.026,rail)
	k.tag_item("price_hems","Biển sửa gấu quần","decor","trade","hems",SOURCE+"porch","Hiên")
	for side in [-1,1]:
		k.box(.364*side,.299,0,.022,.194,.026,"433926",k.METAL)
	k.box(0,0,0,1.112,.416,.069,"8c512f",k.WOOD,.012)
	k.box(0,0,.04,1.036,.35,.025,BIND,k.WOOD,.005)
	k.word("HEMS",.127,0,.061,.029,MUSLIN,0.)
	k.box(-.343,0,.064,.138,.198,.03,MADDER,k.CLOTH)
	for side in [-1,1]:
		k.box(-.343,side*.113,.063,.206,.036,.034,BRASS,k.WOOD,.006)
	k.end_item()
	k.layer="story"
	k.box(0,0,.092,1.055,.358,.045,"552622",k.WOOD,.007)
	k.word("CLOSED",0,0,.123,.028,"fff9cf",0.)
	k.layer="outside"
	k.frame=saved
