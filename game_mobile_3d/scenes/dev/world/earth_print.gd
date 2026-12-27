extends RefCounted
## Original four-ink plate, periodic in both axes. One fetch for all three
## surfaces plus a fringe profile. 128 texels = 8 m (4 m at proof density).
## Signed midtones survive mips. No lighting or shadow direction is baked in.
const W=128
const CLASSIC=[
	["222","122"],["12","22","21"],["1121","1222","0110"],
	["111","220"],["112","012","011"]]
const CLOVER=[
	["0001100","0012211","1122221","1222110","0111000"],
	["00110000","11221100","12222211","01112221","00001110"],
	["000110","001221","112221","122110","011000"],
	["01100","12211","11221","00110"],
	["00111000","01122110","12222221","01222110","00111000"]]
const WISPS=[
	["003000","102030","021220","001100"],
	["00003","03021","12110","01100"],
	["0300","0203","0121","0010"],
	["0003000","0302003","0212120","0011100"]]
const DABS=[
	["000001110","001122210","112221100","011100000"],
	["000111","011220","122100","010000"],
	["0011110000","0112221110","1222112221","0110000110"],
	["0110","1221","0011"]]
const LOAM=[
	["011000","122110","112221","011110"],
	["00011100","01122211","12222221","01111100"],
	["01110","12221","11210"],["0110","1221","1110"]]
const ROOT=[
	["1000000000","0100111000","0111000100","0010000011","0001100000"],
	["000000010","110001100","001110000","000010000","000001100"]]
const SLABS=[
	["000001111111000","000112222222110","011222222222221","122222222221110","111122211110000","000011100000000"],
	["000111111100","011222222211","122222222221","122222222110","011222221000","000111110000"],
	["001111110000000","012222221111100","122222222222211","111122222222221","000011111111110"],
	["00111100","01222211","12222221","01111110"]]
const SPLITS=[
	["000000100000000","000001000000000","000010000000000","011110000000000","100001111100000","000000000011100","000000000000011"],
	["0000000000001000","0000000000010000","0000001111100000","0000110000010000","1111000000001100","0000000000000011"]]
var ink:=PackedByteArray()
var rng:=RandomNumberGenerator.new()

func stamp(channel:int,form:Array,x:int,y:int,delta:int,flip:int,carved:=false):
	var width:int=form[0].length()
	for row in form.size():
		var line:String=form[row]
		var v:int=(y+row)&127
		for col in width:
			var weight=line.unicode_at(col)-48
			if weight==0:continue
			var u:int=(x+((width-1-col) if flip else col))&127
			var at=(v*W+u)*4+channel
			var value=delta if weight==2 else delta*2 if weight==3 else delta*2/3
			if carved:
				if row==0 or form[row-1][col]=="0":value+=21
				elif row+1==form.size() or form[row+1][col]=="0":value-=27
			ink[at]=clampi(128+value,12,245)

func scatter(c:int,stamps:Array,count:int,span:int,shade:int,glint:int,pack:int,carved:=false):
	for i in count:
		var x=rng.randi()&127
		var z=rng.randi()&127
		var tone=rng.randi_range(shade,glint)
		for j in rng.randi_range(1,pack):
			var shape=stamps[rng.randi()%stamps.size()]
			stamp(c,shape,x+rng.randi_range(-span,span),z+rng.randi_range(-span,span),
				tone+rng.randi_range(-10,10),rng.randi()&1,carved)

func bake(style:int,sprigs:=0,mown:=true)->Texture2DArray:
	ink.resize(W*W*4)
	ink.fill(128)
	var before_sprouts=PackedByteArray()
	rng.seed=19960930
	# A square tesserae, B broad lobes, C broken diagonal strokes, D soft islands.
	match style:
		1:
			for ch in 3:scatter(ch,CLASSIC,578,3,-55,51,3)
		2:
			scatter(0,CLOVER,251,5,-49,50,4)
			scatter(0,WISPS,36,3,37,52,2)
		3:
			scatter(0,CLOVER,200,5,-56,34,4)
			scatter(0,DABS,214,6,-44,67,4)
			scatter(0,WISPS,61,3,33,55,3)
		5:
			scatter(0,CLOVER,214,6,-46,39,4)
			scatter(0,DABS,97,5,-40,43,4)
			if sprigs:before_sprouts=ink.duplicate()
			scatter(0,WISPS,39,3,33,54,3)
		4:
			scatter(0,CLOVER,211,4,-37,36,5)
			scatter(0,WISPS,22,4,24,43,3)
	if style!=1:
		scatter(1,LOAM,320,5,-49,46,4)
		scatter(1,CLASSIC,66,4,-25,55,3,true)
		scatter(1,ROOT,8,4,-104,-65,1)
		scatter(2,SLABS,141,8,-46,44,4,true)
		scatter(2,SPLITS,18,4,-111,-91,1)
		if style==3:
			scatter(1,DABS,154,4,-38,54,3)
			scatter(2,DABS,83,5,-58,47,4,true)
	# Tufts flow over the ledge. The alpha at a fixed world height is read
	# across the cut, independently of how many half blocks are exposed.
	scatter(3,CLOVER,327,3,-46,50,3)
	scatter(3,WISPS,48,5,30,52,2)
	# Keep the red channel that also shapes moss, trail edges and harvest
	# furrows intact. Both layers use the same repeat and mip chain.
	var pages:Array[Image]=[sheet()]
	if not before_sprouts.is_empty():
		# The horizontal plate replaces the older scattered glints. Preserve
		# the wider pigment clusters and reserve contrast for grouped blades.
		for i in range(0,ink.size(),4):
			ink[i]=roundi(128.+.84*(before_sprouts[i]-128))
		meadow_tips(sprigs)
		if mown:mown_tips()
		pages.append(sheet())
	var atlas=Texture2DArray.new()
	var error=atlas.create_from_images(pages)
	if error!=OK:push_error("Terrain plates: "+error_string(error))
	return atlas

# B is shale on the wall sheet and free on the horizontal meadow sheet.
# Use that channel for split blades, small rosettes and rare seed heads.
# G (soil), R (meadow) and A (bank) are left byte-identical.
const CUTS=[
	[".p.r..","phr.h.","..lrpp","..rhl.","..hr.."],
	["...p.","h.pl.","lhll.",".rlph","..lr."],
	[".pp..","..lh.","phrrp",".lhr.","..h.."],
	["p.h.","hllp",".rl.","..r."],
	["...h..","phrl.p",".hlrhl","..lrl.","...r.."],
	["..h...",".pPl..",".hpl.h","..rlph","..lrl.","...r.."]]
func mown_tips():
	var random=RandomNumberGenerator.new()
	random.seed=6141996
	for slot in range(2,ink.size(),4):ink[slot]=128
	for clump in 52:
		var x=random.randi()&127
		var z=random.randi()&127
		for sprig in random.randi_range(1,3):
			var form=CUTS[random.randi()%CUTS.size()]
			var turn=random.randi()&7
			var u=x+random.randi_range(-6,6)
			var v=z+random.randi_range(-6,6)
			for row in form.size():
				for col in form[row].length():
					var code=form[row][col]
					if code==".":continue
					var a=col if turn&1 else -col
					var b=row if turn&2 else -row
					var at=((u+(b if turn&4 else a))&127)+W*((v+(a if turn&4 else b))&127)
					ink[4*at+2]=PENS[code]

func sheet()->Image:
	var tile=Image.create_from_data(W,W,false,Image.FORMAT_RGBA8,ink)
	tile.generate_mipmaps()
	return tile

# A column profile rather than a painted elevation. Two adjacent cuts can
# be different heights but their mats must still hang from the top pixel.
# Each digit is one column at 16 px/m, grouped by growth or a bare notch.
# RGBA = length, blade stroke, fine root and dry tips. 16 KiB shared.
const FRINGES=[
	"2223334443332","3344433323","333344454433","223332221122",
	"3444332233","233444334332","333223333","233343332",
	"3334445543333","322211222","23323333222","333443333222"]
static func edge_strip():
	var pixels=PackedByteArray()
	var rand=RandomNumberGenerator.new()
	rand.seed=47935
	for row in 32:
		var x=0
		while x<W:
			var run:String=FRINGES[rand.randi_range(0,FRINGES.size()-1)]
			if rand.randi()%2:run=run.reverse()
			var hot=rand.randi_range(1,run.length()-3)
			var tap=rand.randi_range(1,run.length()-2) if rand.randf()<.31 else -1
			var age=rand.randi_range(-30,30)
			for i in run.length():
				if x>=W:break
				var drop=run.unicode_at(i)-48
				var streak=62 if i==hot else 33 if i==hot+1 else -46 if i==hot-1 else 0
				pixels.append(32*drop)
				pixels.append(128+age+streak)
				pixels.append(rand.randi_range(1,3)*80 if i==tap else 0)
				pixels.append(rand.randi_range(65,198))
				x+=1
	return ImageTexture.create_from_image(Image.create_from_data(W,32,false,Image.FORMAT_RGBA8,pixels))

# Paired light tips and shaded leaf bases. Stamped in small drifts, separate
# from the seeded colour wash and from the tree contact survey.
const SPROUTS=[
	["...P....","p..h..P.",".hlh.hp.","..llhl..","...rr..."],
	[".p...P",".hp.hp","..llh.","...r.."],
	["...P...","...p...","p..h..p","hl.llh.",".rrr..."],
	[".p..","lh.p",".rlh","..r."],
	[".....p","p.hlh.",".llr..","..r..."]]
const MEADOW=[
	[".......p..","...P.phh..","..phhlr..p","..hlrlphhl","...rlhhlr.",".....rr..."],
	["..hhl..","phllr..",".lr..ph","...phlr","....rr."],
	["..Pp..","h.hl..","llr.ph",".r.hlr","....r."],
	["...pp...","..phl.hp","..hlr.hl","...rlhr.","....rr.."],
	["..pp.","phhl.","llrr.",".r..h"]]
const PENS={"P":246,"p":215,"h":177,"l":89,"r":40}
func meadow_tips(style:int):
	var rand=RandomNumberGenerator.new()
	rand.seed=954301
	for group in (81 if style==1 else 53):
		var forms=SPROUTS if rand.randf()<.79 else MEADOW
		var x=rand.randi()&127
		var z=rand.randi()&127
		var light=rand.randf_range(.4,.73)
		var turn=rand.randi()&7
		for tuft in rand.randi_range(1,3):
			var form=forms[rand.randi()%forms.size()]
			var u=x+rand.randi_range(-6,6)
			var v=z+rand.randi_range(-6,6)
			for y in form.size():
				var line:String=form[y]
				for j in line.length():
					var key=line[j]
					if key==".":continue
					var a=j if turn&1 else line.length()-1-j
					var b=y if turn&2 else form.size()-1-y
					var at=((u+(b if turn&4 else a))&127)+W*((v+(a if turn&4 else b))&127)
					var tone=(PENS[key]-128)*light
					ink[at*4]=clampi(roundi(128.+tone+(ink[at*4]-128)*.68),12,245)
