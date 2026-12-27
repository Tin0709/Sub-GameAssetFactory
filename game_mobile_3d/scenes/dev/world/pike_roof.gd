extends RefCounted
## Pike Tire. Fixed plant in the shop's roof layer, measured from the two
## finished deck surfaces in garage.build_roofs().
const Kit=preload("../architecture/creek/kit.gd")
const HALL:=4.6175
const OFFICE:=3.2385
const ZINC="929e9d"
const FLASH="393a36"
const SEAM="677479"

static func build(p):
	var saved:Transform3D=p.frame
	# The two returns land on the bay axes at -.53 and 6.25 m. Keep the
	# larger equipment behind the sign, with the short run over the lift.
	p.at(2.86,HALL,-1.72)
	p.box(0,.04,0,4.29,.08,2.24,FLASH,Kit.TAR)
	p.box(0,.15,0,3.64,.14,1.48,Kit.IRON,Kit.METAL)
	p.box(0,.51,0,3.76,.58,1.82,"778a8d",Kit.METAL,.032)
	for side in [-1,1]:
		p.box(side*.94,.48,.935,1.38,.36,.05,SEAM,Kit.RIB)
		p.box(side*.94,.706,.93,1.38,.066,.04,"cab67b",Kit.METAL)
		fan(p,side*.94,.28 if side<0 else -.48)
		branch(p,side)
	p.at(-7.24,OFFICE,1.79,90.)
	office_unit(p)
	p.frame=saved

static func fan(p,x,angle):
	var saved:Transform3D=p.frame
	p.frame=saved.translated_local(Vector3(x,0,0))
	# Recess the stationary impeller below an open safety grille. The
	# rolled lip carries both ends of each bar above the blade sweep.
	p.box(0,.84,0,1.62,.08,1.62,Kit.INK,Kit.METAL)
	p.surround(0,.976,0,1.62,.192,1.62,SEAM,Kit.METAL,0,0,1.36,1.36)
	p.surround(0,1.104,0,1.71,.064,1.71,Kit.SILVER,Kit.METAL,0,0,1.348,1.348)
	for j in range(-2,3):
		p.box(.252*j,1.162,0,.054,.052,1.494,Kit.IRON,Kit.METAL)
	var rotor=p.frame.rotated_local(Vector3.UP,angle)
	p.frame=rotor
	p.box(0,.989,0,.29,.218,.29,Kit.IRON,Kit.METAL)
	p.box(0,1.112,0,.219,.028,.219,"b69e70",Kit.METAL)
	for j in 4:
		p.frame=rotor.rotated_local(Vector3.UP,j*PI*.5)
		p.box(.043,.998,.372,.204,.082,.454,"97a6a1",Kit.METAL,.014)
	p.frame=saved

static func branch(p,side):
	# Split the sheet metal at each standing seam. The first piece
	# starts flush with the casing and stops at the first collar.
	var x=3.39*side
	p.box(2.15*side,.5,0,.54,.4,.68,ZINC,Kit.METAL)
	p.box(2.465*side,.5,0,.09,.46,.75,SEAM,Kit.METAL)
	p.box(2.77*side,.5,0,.52,.4,.68,ZINC,Kit.METAL)
	var run=0.
	if side>0:
		run=3.54
		p.box(x,.5,0,.72,.4,.72,Kit.SILVER,Kit.METAL,.014)
		for z in [1.04,2.5]:p.box(x,.5,z,.68,.4,1.36,ZINC,Kit.METAL)
		p.box(x,.5,1.77,.75,.46,.1,SEAM,Kit.METAL)
		p.box(x,.135,1.77,.88,.27,.23,Kit.IRON,Kit.METAL)
	p.box(x,.5,run,.72,.4,.72,Kit.SILVER,Kit.METAL,.014)
	p.box(x,.19,run,.64,.22,.64,Kit.IRON,Kit.RIB)
	p.box(x,.04,run,1.19,.08,1.19,FLASH,Kit.TAR)

static func office_unit(p):
	# A yellowed package unit, with the service cover beside the coil.
	p.box(0,.037,0,2.69,.074,1.736,"383730",Kit.TAR)
	p.box(0,.144,0,2.12,.14,1.17,"655849",Kit.METAL)
	p.box(0,.532,0,2.28,.636,1.34,"aa9d81",Kit.METAL,.028)
	p.box(-.306,.533,.696,1.438,.508,.052,"bdb399",p.ink(56,Kit.METAL))
	p.box(.752,.52,.702,.47,.47,.064,"786e59",Kit.RIB)
	p.box(0,.901,0,2.396,.102,1.425,"c5bda7",Kit.METAL,.018)
	p.box(-.436,.996,0,1.136,.088,1.111,Kit.IRON,Kit.RIB)
	p.box(-.436,1.072,0,.338,.064,.338,"958c76",Kit.METAL)
	p.box(.314,.98,0,.06,.056,1.344,"948b77",Kit.METAL)
