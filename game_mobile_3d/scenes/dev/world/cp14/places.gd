extends RefCounted

const ROOT="res://scenes/dev/world/cp14/"
static func prepare_cache()->bool:
	var target=ROOT+"land.bin"
	var dirty=not FileAccess.file_exists(target) or not FileAccess.file_exists(ROOT+"land.json")
	if not dirty and OS.has_feature("editor"):
		for name in ["layout.json","bake_land.py"]:
			if FileAccess.get_modified_time(ROOT+name)>FileAccess.get_modified_time(target):dirty=true
	if dirty:
		if not OS.has_feature("editor"):return false
		return OS.execute("py",["-3",ProjectSettings.globalize_path(ROOT+"bake_land.py")])==0
	return true

static func setup(w,requested):
	var plan=w.valley.layout
	w.PLACES.clear()
	w.fronts.clear()
	w.initial="Main Street"
	w.PLACES["Main Street"]=[-142.,-1.]
	w.PLACES["Mill Road"]=[-56.,0.]
	w.PLACES["Cầu Mill"]=[167.,0.]
	w.PLACES["Pine Knob"]=[-309.,-346.]
	w.PLACES["Bờ suối"]=[46.,-236.]
	w.PLACES["Slate Run"]=[451.,-175.]
	w.PLACES["Camp Hemlock"]=[425.,256.]
	w.PLACES["West Pond"]=[-289.,355.]
	for region in plan.regions.values():
		w.PLACES[region[0]+" · Cánh đồng"]=[region[1]-600.,region[2]-450.]
	for row in plan.buildings:
		var label="%02d · %s"%[int(row.num),row.name]
		var at=w.street.plan.settlement.entry(row.id)
		w.PLACES[label]=[at.x,at.z]
		w.fronts[label]=deg_to_rad(row.yaw)
		if requested==row.id:w.initial=label
	w.cameras=[
		["Sycamore Fork",930,[-23.,102.,112.,-145.,0.,-36.]],
		["Phố chợ",720,[-80.,41.,21.,-118.,0.,-14.]],
		["Fork Field",810,[-210.,49.,-58.,-236.,0.,-101.]],
		["Red Finch",1050,[16.,17.,14.,-8.,0.,-17.]],
		["Alder Foods",940,[-190.,25.,8.,-221.,0.,-30.]],
		["Holloway · Hiên nhà",930,[408.,19.,-28.,386.,0.,-58.]],
		["Holloway · Chuồng đỏ",1030,[321.,23.,-72.,314.,1.,-124.]],
		["Finley · Vườn quả",930,[-167.,25.,257.,-199.,2.,235.]],
		["West Pond",925,[-281.,5.,402.,-289.,0.,394.]],
		["Bến Hemlock",930,[438.,7.,297.,428.,-2.,283.]],
		["Slate Run · Băng tải",930,[429.,21.,-185.,412.,5.,-219.]],
		["Main Street",1050,[-142.,-1.,.54]],
		["Sycamore Creek",480,[104.,52.,-176.,46.,4.,-236.]],
		["Holloway",930,[450.,61.,-12.,366.,1.,-96.]],
		["Slate Run",720,[544.,86.,-142.,405.,0.,-282.]],
		["Camp Hemlock",390,[500.,65.,320.,425.,0.,214.]],
		["Price Meadow",1050,[205.,66.,346.,131.,0.,284.]],
		["Finley",480,[-171.,46.,281.,-212.,0.,229.]],
		["Downtown · Tối",1260,[-86.,31.,44.,-134.,1.,-16.]]
	]
