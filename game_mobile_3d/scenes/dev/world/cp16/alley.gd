extends RefCounted
## Market Square • retain the authored 32 m batches, shapes and light circuit.
## The service lane runs between the two shop entrances and the public green.
const SLOT := &"_cp16_alley"
const Gates = preload("walk_gates.gd")
const POST := Vector2(-175.77,-31.)
const VERGE := Vector2(-174.62,-34.52)
const FREIGHT := -2.34
const LAMP_ARM := Vector3(-2.43,5.91,0.)
var _plan
var _on := false
var _items := []
var _nodes := []
var _gates := []
var _registry := []
var _lamp_index := -1
var _sheets := []

# Reuse the town's own construction routines as a short transform list.
# Rebuilding the two spans here preserves their original sag and all three
# conductor offsets. Nothing from either temporary kit enters the tree.
class Survey:
	extends "res://scenes/dev/architecture/street_kit.gd"
	const Line = preload("../pole_line.gd")
	const Delivery = preload("../main_delivery.gd")
	var pieces := []
	func batch(t: Transform3D, _color: Color) -> void:
		pieces.append(t)
	func _fixture(x,z,y,heading=0.) -> void:
		frame=Transform3D(Basis(Vector3.UP,deg_to_rad(heading)),Vector3(x-600.,y,z-450.))
	func draw(post: Vector2, freight: float, bins: bool, moved: bool) -> void:
		add_child(solid)
		Line.new().place(self,[Vector2(POST.x,-55.),post,Vector2(POST.x,-10.)])
		frame=Transform3D(Basis(Vector3.UP,-PI*.5),Vector3(post.x,0,post.y))
		box(0.,6.24,1.22,.105,.119,2.51,"727776")
		box(0.,6.14,2.43,.59,.241,1.04,"49595a")
		box(0.,5.99,2.43,.495,.139,.84,Color(1.,.904,.676,.79))
		box(0.,6.15,0.,.31,.42,.306,"465152")
		if bins:
			var walk = preload("../cp14/town_kit.gd").new()
			walk.a=self
			walk.p=self
			if moved:
				walk.dumpster(491.65,426.03,180,.014,"566052")
				walk.bin_at(493.45,425.89,.014)
			else:
				walk.dumpster(489,423.54,180,.014,"566052")
				walk.bin_at(486.8,423.36,.014)
		# Keep the unloading crew's pallet, hand truck and van together.
		_fixture(459.24+freight,424.47,.014,90.)
		Delivery.chassis(self)
		Delivery.cab(self)
		Delivery.freight_box(self)
		_fixture(454.11+freight,423.37,.014,-4.)
		Delivery.pallet(self)
		_fixture(454.63+freight,425.96,.014,118.)
		Delivery.hand_truck(self)

static func capture(plan, first: int) -> void:
	if not plan.pole_positions.has(POST):return
	var bins:bool=plan.has_meta("walk_first")
	var before:=Survey.new()
	var after:=Survey.new()
	before.draw(POST,0.,bins,false)
	if bins:
		# The old dumpster overlaps the west texel of the local contact
		# field. Clear only its own footprint, including the clamped edge.
		after.contacts=plan.contacts.duplicate()
		var mask:=before.contacts
		# 4 texels/m, centre (4,342.16) and .46 m penumbra.
		var rect:=Rect2i(0,337,11,11)
		for z in range(rect.position.y,rect.end.y):
			for x in range(rect.position.x,rect.end.x):
				if after.contacts.get_pixel(x,z).r<=mask.get_pixel(x,z).r:
					after.contacts.set_pixel(x,z,Color.BLACK)
	after.draw(VERGE,FREIGHT,bins,true)
	var edits:={}
	for i in before.pieces.size():
		var src:Transform3D=before.pieces[i]
		if src!=after.pieces[i]:edits[src]=after.pieces[i]
	var solids:={}
	for i in before.solid.get_child_count():
		var src:Transform3D=before.solid.get_child(i).transform
		var dst:Transform3D=after.solid.get_child(i).transform
		if src!=dst:solids[src]=dst
	var shade:Image=after.contacts if bins else null
	after.free()
	# finish() adds exactly one MultiMesh per sector in insertion order,
	# then releases all CPU arrays. Save only the changed indices.
	var boxes:=[]
	var walls:=[]
	var slot:=first
	for cell in plan.sectors:
		if cell.y==0 and cell.x>=-6 and cell.x<=-4 and cell.z>=-2 and cell.z<=-1:
			var row:Array=plan.sectors[cell]
			for j in range(0,row.size(),2):
				var t:Transform3D=row[j]
				if edits.has(t):boxes.append([slot,j/2,t,edits[t]])
		slot+=1
	for body in plan.solid.get_children():
		if solids.has(body.transform):walls.append([body,body.transform,solids[body.transform]])
	if boxes.size()!=edits.size() or walls.size()!=solids.size():
		before.free()
		push_warning("Street layout changed. Retaining its original fixtures (%d/%d boxes, %d/%d walls)."%[boxes.size(),edits.size(),walls.size(),solids.size()])
		return
	var gates:=Gates.capture(plan,first,before,boxes) if bins and plan.has_meta("walk_last") else []
	before.free()
	plan.set_meta(SLOT,{"boxes":boxes,"walls":walls,"shade":shade,"gates":gates})

func bind(w) -> void:
	clear()
	if not w.compact or w.mode!="World":return
	var p=w.street.plan
	if not p.has_meta(SLOT):return
	var source:Dictionary=p.get_meta(SLOT)
	for i in p.streetlamps.size():
		if p.streetlamps[i].position.is_equal_approx(Vector3(POST.x,0,POST.y)+LAMP_ARM):
			_lamp_index=i
	if _lamp_index<0:return
	_plan=p
	_gates=source.gates.duplicate()
	for edit in source.boxes:
		var node=p.get_child(edit[0])
		_bind_box(node.multimesh,edit,0)
		# Optional distant page copies retain the same child order.
		if p.street_pages:
			for group in p.street_pages.groups:
				var offset:=0
				for member in group[3]:
					if member==node:_bind_box(group[2].multimesh,edit,offset)
					offset+=member.multimesh.instance_count
	_nodes=source.walls.duplicate()
	var spill=p.get_node_or_null("Miller interrupted delivery")
	if spill:_nodes.append([spill,spill.transform,spill.transform.translated(Vector3.RIGHT*FREIGHT)])
	var lamp=p.streetlamps[_lamp_index]
	var shift:=Vector3(VERGE.x-POST.x,0.,VERGE.y-POST.y)
	_nodes.append([lamp,lamp.transform,lamp.transform.translated(shift)])
	var halo:=Transform3D(Basis.IDENTITY,lamp.position+Vector3.UP*.19)
	_items.append([p.lamps.multimesh,_lamp_index,halo,halo.translated(shift)])
	var poles:Dictionary=p.pole_positions.duplicate()
	poles.erase(POST)
	poles[VERGE]=true
	var arms:Dictionary=p.arm_axes.duplicate()
	arms.erase(Vector3(POST.x,POST.y,1.))
	arms[Vector3(VERGE.x,VERGE.y,1.)]=true
	var spans:Array=p.utility.spans.duplicate(true)
	for span in spans:
		for i in 2:
			if span[i]==POST:span[i]=VERGE
	var lots:Array=p.exclusions.duplicate()
	for i in lots.size():
		if lots[i].get_center().is_equal_approx(POST):lots[i].position+=Vector2(shift.x,shift.z)
	_registry=[[p.pole_positions,p.arm_axes,p.utility.spans,p.exclusions],[poles,arms,spans,lots]]
	var contact=p.clay.get_shader_parameter("contacts")
	if source.shade is Image:source.shade=ImageTexture.create_from_image(source.shade)
	_sheets=[[contact,p.clay.get_shader_parameter("fixture_grid")],[source.shade if source.shade else contact,_fixtures(p,shift)]]

func _bind_box(mesh:MultiMesh,edit:Array,offset:int) -> void:
	var item:=[mesh,offset+edit[1],edit[2],edit[3]]
	if edit.size()==6:item.append_array([edit[4],edit[5]])
	_items.append(item)

# Compact World owns just the 38 street fixtures. As in lamps.gd, encode
# displacement to the light, including the last writer at overlapping cells.
func _fixtures(p,shift:Vector3) -> ImageTexture:
	var grid:=Image.create_empty(128,64,false,Image.FORMAT_RG8)
	for i in p.streetlamps.size():
		var at:Vector3=p.streetlamps[i].position
		if i==_lamp_index:at+=shift
		var center:=Vector2(at.x+352.,at.z+64.)*.25
		var base:=Vector2i(center)
		for z in range(base.y-3,base.y+4):
			for x in range(base.x-3,base.x+4):
				var offset:=(Vector2(x+.5,z+.5)-center)*32.
				grid.set_pixel(x,z,Color((128.+roundf(offset.x))/255.,(128.+roundf(offset.y))/255.,0.))
	return ImageTexture.create_from_image(grid)

func set_enabled(on:bool) -> void:
	if on==_on or not is_instance_valid(_plan):return
	_on=on
	var index:=int(on)
	for item in _items:
		item[0].set_instance_transform(item[1],item[2+index])
		if item.size()==6:item[0].set_instance_color(item[1],item[4+index])
	for gate in _gates:gate.set_enabled(on)
	for node in _nodes:
		if is_instance_valid(node[0]):node[0].transform=node[1+index]
	var records:Array=_registry[index]
	_plan.pole_positions=records[0]
	_plan.arm_axes=records[1]
	_plan.utility.spans=records[2]
	_plan.exclusions=records[3]
	_plan.clay.set_shader_parameter("contacts",_sheets[index][0])
	if is_instance_valid(_plan.lamps):
		for mat in _plan.lamps.receivers:mat.set_shader_parameter("fixture_grid",_sheets[index][1])

func frame(_w) -> void:
	pass

func clear() -> void:
	set_enabled(false)
	_on=false
	_plan=null
	_items.clear()
	_nodes.clear()
	_gates.clear()
	_registry.clear()
	_sheets.clear()
	_lamp_index=-1
