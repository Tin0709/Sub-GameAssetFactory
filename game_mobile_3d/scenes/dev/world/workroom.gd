extends RefCounted
## One machine, three work flows. Facing the front light, side sash or pin board.
const SOURCE="../../world/workroom.gd::"
const ROOMS={
	"Mill-0":["side",1.72,"46736b","c39a59","834742","binding"],
	"Mill-4":["front",2.46,"d9cbab","374d62","b27b4b","drape"],
	"Laurel-2":["board",2.03,"507275","a34535","d9c194","star"],
	"Elm-1":["board",2.32,"dbd0ab","387669","c98946","binding"],
	"Elm-4":["side",2.23,"352f26","aa4b40","49716e","star"],
	"Elm-7":["front",2.65,"a96042","bb8656","375369","binding"],
	"Ridge-3":["front",1.94,"4b6968","496979","daa055","star"],
	"Ridge-5":["side",3.12,"ddd0b7","6a844b","b06043","drape"],
	"Oak-3":["board",1.78,"373438","9a6643","4f695c","drape"],
	"Park-3":["side",2.54,"b3bbb1","bc7756","555975","binding"],
	"Six-3":["board",2.04,"3f6155","b45f48","e3b866","star"]}

static func dress(k):
	var row=ROOMS[k.address]
	var left=-k.width
	var back=k.split_z()
	var front=k.depth
	var x=left+row[1]
	if row[0]=="side":k.at(left+.732,0,back+row[1],90.)
	elif row[0]=="front":k.at(x,0,front-.771,180.)
	else:k.at(x,0,back+.712)
	k.table(2.424,.964,.791)
	k.chair(.049,1.011)
	k.needlework("sew",row[2],row[2],row[4],row[3],row[4])
	k.books(.844,.792,-.239,4)
	var desk=k.frame
	k.frame=desk.translated_local(Vector3(.911,0,.278))
	supplies(k,row)
	if row[0]=="front":k.at(left+1.47,0,back+.523)
	elif row[0]=="board":k.at(left+.613,0,front-1.285,90.)
	else:k.at(left+2.432,0,front-.614,180.)
	k.chest(1.764)
	var origin=k.frame
	k.frame=origin.translated_local(Vector3(.44,0,0))
	k.lamp(.934)
	k.frame=origin
	k.tag_item("bolt","Vải xếp","decor","sew",row[4],SOURCE+"dress")
	for i in 3:
		k.box(-.349,.978+.086*i,.0,.749,.085,.473,[row[3],row[4],k.LINEN][i],k.print_face(43,k.CLOTH,k.Faces.COVER),.018)
	k.end_item()
	k.at(left+(2.08 if row[0]=="board" else 1.59),0,back+.094)
	sample_panel(k,row)

static func supplies(k,row):
	k.tag_item("bobbins","Khay chỉ","decor","sew",row[3],SOURCE+"supplies")
	k.box(0,.827,0,.509,.071,.224,k.WALNUT,k.WOOD,.012)
	for j in 4:
		var x=(j-1.5)*.116
		k.box(x,.948,0,.091,.151,.096,[row[3],row[4],k.LINEN,k.DENIM][j],k.print_face(63,k.CLOTH,k.Faces.COVER),.01)
		k.box(x,1.024,0,.111,.024,.11,k.HONEY,k.WOOD)
	k.end_item()

static func sample_panel(k,row):
	# Reside on the interior partition so the sash stays clear.
	k.tag_item("wall_sampler","Mẫu chăn ghép","decor","sew",row[5],SOURCE+"sample_panel")
	k.box(0,2.349,.052,1.836,.073,.078,k.OAK,k.WOOD,.015)
	k.box(0,1.81,.072,1.45,1.103,.047,row[3],k.CLOTH,.009)
	for j in 3:
		for i in 5:
			var color=k.LINEN if (i+j)%2==0 else row[4]
			if row[5]=="star" and (i==2 or j==1):color=row[4] if i==2 and j==1 else k.LINEN
			if row[5]=="drape":color=k.LINEN if i==1 or i==3 else row[4]
			k.box((i-2)*.255,1.81+(j-1)*.294,.102,.243,.281,.023,color,k.PATCHWORK if row[5]=="binding" else k.CLOTH)
	for side in [-1,1]:k.box(side*.61,2.327,.115,.104,.156,.071,k.CEDAR,k.WOOD,.007)
	k.end_item()

# The Parrish family uses the broad sill to lay out a quilt block in daylight.
static func window_quilt(k):
	k.at(-4.02,.88,k.depth+1.086,180.)
	k.tag_item("star_top","Chăn ghép sao đang may","decor","bay","maple",SOURCE+"window_quilt","Phòng may")
	k.box(0.,.051,0.,2.982,.101,1.756,"65807b",k.CLOTH,.027)
	k.box(.045,.123,.047,2.765,.051,1.596,k.LINEN,k.CLOTH,.011)
	for i in 3:
		for j in 5:
			var x=(j-2)*.49
			var z=(i-1)*.49
			if j==4 and i>0:continue
			var c="af573c" if (i+j)%2==0 else "ce9958"
			k.box(x,.153,z,.442,.013,.442,c,k.CLOTH)
			var old=k.frame
			k.frame=old.translated_local(Vector3(x,.165,z)).rotated_local(Vector3.UP,PI*.25)
			k.box(0.,0.,0.,.284,.009,.284,k.LINEN,k.CLOTH)
			k.frame=old
			k.box(x,.173,z,.139,.009,.139,"446460",k.CLOTH)
	for j in 3:k.box(1.13,.179+j*.051,.319,.375,.052,.396,[k.LINEN,"af573c","446460"][j],k.CLOTH,.008)
	k.end_item()
