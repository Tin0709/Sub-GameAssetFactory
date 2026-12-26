extends RefCounted
# H-72 utility tractor. Front at +Z, 2.22 m between axles.
const GREEN="557341"
const DARK="364f38"
const GOLD="e2ac48"
const RUBBER="232329"
const METAL=4
const BLACK="35383b"

func build(k):
	k.layer="machine"
	var root=k.frame
	k.tag_item("fieldmaster","Holloway · Fieldmaster H-72","utility","tractor","olive","fieldmaster.gd::build","Sân máy")
	k.part_name="Khung gầm"
	k.hit(0,1.02,0,2.269,2.036,4.191)
	k.box(0,.688,.227,.912,.493,3.284,DARK,METAL)
	for side in [-1,1]:
		for rear in [true,false]:
			var z=-1.12 if rear else 1.1
			var r=.872 if rear else .566
			var w=.479 if rear else .344
			k.part_name="Bánh sau" if rear else "Bánh trước"
			k.part_name+=" trái" if side<0 else " phải"
			k.frame=root.translated_local(Vector3(.921*side,r,z)).rotated_local(Vector3.BACK,-PI*.5*side)
			k.round_piece(0,0,0,2*r,w,RUBBER,14)
			k.round_piece(0,w*.49,0,r*1.246,.103,GOLD)
			k.round_piece(0,w*.59,0,r*.943,.059,"ac6529")
			k.round_piece(0,w*.672,0,r*.491,.072,"dcb75c")
			k.frame=root
			k.box(.621*side,r,z,.696,.177,.206,BLACK,METAL)
		k.part_name="Dè và bậc trái" if side<0 else "Dè và bậc phải"
		k.box(side*.683,1.325,-1.138,.075,.971,1.31,DARK,METAL)
		k.box(side*.884,1.811,-1.138,.568,.106,1.457,GREEN,METAL,.029)
		k.box(side*.822,1.809,-1.895,.184,.101,.086,"b03e2c",15)
		k.box(side*.719,.61,-.02,.069,.511,.457,BLACK,METAL)
		for j in 2:k.box(side*(.843-.066*j),.342+j*.266,-.031,.396,.072,.452,"999786",9)
		k.box(side*.553,1.992,-1.447,.119,1.961,.127,BLACK,METAL)
	k.box(0,2.965,-1.447,1.222,.124,.13,BLACK,METAL)
	k.part_name="Động cơ"
	k.box(0,1.327,.922,1.112,.911,2.012,GREEN,METAL,.063)
	k.box(0,1.827,.945,1.051,.119,1.891,"6d884c",METAL,.034)
	for side in [-1,1]:
		k.frame=root.rotated_local(Vector3.UP,PI*.5*side)
		k.box(-side*.961,1.469,.562,1.772,.514,.031,GREEN,362*32+METAL)
		k.frame=root
		k.box(.377*side,1.669,1.961,.206,.165,.106,"ffebb5",15,.023,.25)
	k.box(0,1.28,1.949,.878,.598,.064,BLACK,363*32+METAL)
	k.box(0,.745,1.996,1.219,.199,.251,BLACK,METAL)
	k.round_piece(.294,2.242,1.088,.168,.887,BLACK)
	k.round_piece(.294,2.758,1.088,.094,.263,BLACK)
	k.box(.294,2.91,1.088,.188,.044,.212,BLACK,METAL)
	k.part_name="Ghế và tay lái"
	k.box(0,1.018,-.862,.358,.441,.352,BLACK,METAL)
	k.box(0,1.308,-.889,.76,.192,.67,"49392b",11,.071)
	k.box(0,1.594,-1.211,.75,.473,.169,"49392b",11,.046)
	k.beam(Vector3(0,1.066,-.043),Vector3(0,1.821,-.366),.084,BLACK,METAL)
	for j in 8:
		var a=TAU*j/8.
		var b=TAU*(j+1)/8.
		var v=Vector3(.284*cos(a),1.826+.13*sin(a),-.367+.253*sin(a))
		k.beam(v,Vector3(.284*cos(b),1.826+.13*sin(b),-.367+.253*sin(b)),.046,BLACK,METAL)
		if j%4==0:k.beam(v,Vector3(0,1.823,-.367),.041,BLACK,METAL)
	k.part_name="Móc kéo"
	for s in [-1,1]:k.beam(Vector3(s*.421,.723,-1.21),Vector3(.195*s,.396,-2.031),.113,BLACK,METAL)
	k.box(0,.412,-2.039,.546,.129,.208,"847c66",METAL)
	k.box(0,.52,-2.121,.123,.189,.124,GOLD,METAL)
	k.end_item()
