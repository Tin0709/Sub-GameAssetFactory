extends RefCounted
## One 8 m repeat in survey coordinates. R retains the CP11 seeded grain,
## G records pebble relief, B the contact/colour of forest debris, A mineral
## temperature. Keep the mips signed about the neutral bed in green.
const GRAVEL=[
	["12","30"],["122","332"],["0120","2332","0330"],
	["01220","12223","23330"],["01200","12220","02223","00330"],
	["01220","12222","12223","03330"],["012220","122223","022233","003330"]]
const LITTER=[
	[".o..","yyx.",".xxd","..d."],
	[".r..","orr.","xrrd",".ddx"],
	[".y...",".oo..","ooxxd",".xxd.","..d.."],
	["..g.",".ggx","gxdd","xd.."],
	[".x....",".xx...","..x..x","..oxx.","...x..","...ox.","....xd"],
	[".....x..","...xxxd.","..xod...","x.xd....",".xd.....","x......."]]
const PAINT={"o":211,"y":228,"r":190,"g":156,"x":75,"d":30,"n":250,"t":9}
# Signed inks in B. The palest ink is reserved for the dropped needles.
const MAPLE=[
	["..r..",".ror.","rroyx",".oxd.","x.d.."],
	["..o.",".ryo","orxd","xrd.","xd.."],
	[".g...","gorr.","goyox",".xxd.","..dx."],
	["..o..","gro..","groyx",".rrd.","..xd."],
	[".x...","..x.x","..ox.","...x.","...ox","..x.."]]
const STRAW=[
	["n....",".nn..","..t.n","...n."],
	["....n",".n.n.","..n..",".t.n."],
	["n.n..",".n..t",".tnn.","..t.."],
	["nnn..","...nn",".t..."],
	["..nt..","..n...","ntn...","..nnn.","..t.tn"],
	["n...",".nn.","...t"]]
var pixels=PackedByteArray()
var rng=RandomNumberGenerator.new()

func draw(shape,x,z,turn,value,warm):
	var h=shape.size()
	var w=shape[0].length()
	for j in h:
		for i in w:
			var cell=shape[j][i]
			if cell=="0" or cell==".":continue
			var u=w-1-i if turn&1 else i
			var v=h-1-j if turn&2 else j
			var index=4*(((x+(v if turn&4 else u))&127)+128*((z+(u if turn&4 else v))&127))
			if value==0:
				pixels[index+2]=PAINT[cell]
				continue
			# Relight the top-left cut edge after mirroring a small stone.
			var above=shape[j-1][i] if j>0 else "0"
			var below=shape[j+1][i] if j+1<h else "0"
			var cap=below if turn&2 else above
			var shoe=above if turn&2 else below
			var rim=32 if cap=="0" else -41 if shoe=="0" else 0
			pixels[index+1]=clampi(value+rim,14,249)
			pixels[index+3]=warm

func bake(noise:PackedByteArray,duff:=0):
	pixels.resize(128*128*4)
	pixels.fill(128)
	for i in noise.size():pixels[i*4]=noise[i]
	rng.seed=6271996
	# Small cobbles in groups with gaps of fine alluvium.
	for i in 178:
		var x=rng.randi()&127
		var z=rng.randi()&127
		for j in rng.randi_range(3,8):
			var pick=rng.randi_range(0,6 if j<2 else 4)
			draw(GRAVEL[pick],x+rng.randi_range(-7,7),z+rng.randi_range(-7,7),
				rng.randi()&7,rng.randi_range(110,187),rng.randi_range(46,219))
	if duff:
		# Leave quiet islands. A second, denser hand is the print proof.
		for style in [MAPLE,STRAW]:
			var pine=style==STRAW
			var bunches=(82 if pine else 45) if duff==1 else 126 if pine else 72
			if duff==3:bunches=110 if pine else 48
			for i in bunches:
				var x=rng.randi()&127
				var z=rng.randi()&127
				var turn=rng.randi()&7
				for j in rng.randi_range(2,5):
					var pick=rng.randi_range(0,style.size()-1 if pine or j==0 else 3)
					draw(style[pick],x+rng.randi_range(-7,7),z+rng.randi_range(-7,7),
						turn if pine and j>0 else rng.randi()&7,0,0)
	for i in (0 if duff else 73):
		var x=rng.randi()&127
		var z=rng.randi()&127
		for j in rng.randi_range(2,5):
			draw(LITTER[rng.randi_range(0,5 if j==0 else 3)],
				x+rng.randi_range(-6,6),z+rng.randi_range(-6,6),rng.randi()&7,0,0)
	var tex=Image.create_from_data(128,128,false,Image.FORMAT_RGBA8,pixels)
	tex.generate_mipmaps()
	return ImageTexture.create_from_image(tex)
