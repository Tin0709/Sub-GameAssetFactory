extends RefCounted
## Lockbox and return envelopes for the overnight shift at Pike.
## Outside only, no change to the reference garage or cutaway roof.
const Sign=preload("derby_board.gd")
const MARINE="255464"
const BRICK="a03d2c"
const BONE="efe1bf"
const GOLD="efb548"
const DARK="32373a"
const TIN="87918e"

static func build(p):
	p.place(87.76,-9.7,180.)
	p.box(0,1.35,.165,.778,1.069,.082,DARK)
	p.box(0,1.356,.273,.721,1.015,.176,MARINE)
	p.box(0,1.048,.375,.576,.271,.029,"386c77")
	p.box(0,1.032,.399,.063,.093,.031,GOLD)
	p.box(0,1.014,.418,.016,.045,.011,DARK)
	p.box(0,1.368,.375,.562,.117,.033,"192e32")
	p.box(0,1.431,.402,.618,.047,.098,"c49e60")
	p.box(0,1.455,.446,.624,.02,.021,BONE)
	Sign.paint(p,"KEYS",0.,1.662,.37,.024,BONE)
	p.box(0,1.914,.324,.925,.10,.405,BRICK)
	p.box(0,1.96,.314,.949,.032,.432,"c7583f")
	p.wall(0,1.346,.252,.726,1.03,.232)
	# A wall-mounted sleeve of blank service envelopes.
	preload("street_stock.gd").fresh(p,"Pike slips",28.,slips.bind(p))
	p.place(82.,-9.7,180.)
	for x in [-1.097,1.097]:
		p.box(x,2.44,.198,.104,.247,.153,MARINE)
		p.box(x,2.49,.674,.093,.123,1.064,MARINE)
		p.box(x,2.422,.426,.077,.018,.464,DARK)
	p.box(0,2.638,1.421,1.08,.275,.045,MARINE)
	Sign.paint(p,"STAFF",0.,2.638,1.452,.026,BONE)
	# Service riser tucked into the masonry at the break in roof levels.
	p.place(75.35,-9.7,180.)
	p.box(0,1.158,.219,.487,.864,.207,"646e70")
	p.box(0,1.15,.328,.433,.797,.036,"97a09c")
	p.box(0,1.618,.241,.53,.056,.242,TIN)
	p.box(0,1.221,.356,.31,.036,.024,DARK)
	p.box(.129,1.036,.378,.038,.126,.079,"535d5c")
	p.box(0,1.397,.366,.179,.093,.032,GOLD)
	for x in [-.14,.126]:
		p.box(x,.351,.22,.063,.802,.065,TIN)
		p.box(x,.239,.204,.102,.068,.152,DARK)
	p.box(0,1.873,.207,.086,.48,.087,TIN)
	for angle in [0.,PI*.25]:
		var wall=p.frame
		p.frame=wall.translated_local(Vector3(0,2.11,.228)).rotated_local(Vector3.BACK,angle)
		for s in [-1.,1.]:
			p.box(s*.125,0,0,.116,.152,.199,DARK)
			p.box(s*.099,0,.109,.112,.126,.056,"bbcabf")
		p.frame=wall
	p.box(0,2.11,.228,.15,.15,.186,DARK)
	p.box(0,2.11,.335,.132,.132,.047,"bbcabf")
	p.box(0,2.11,.374,.085,.027,.038,DARK)
	p.box(0,2.599,.198,.085,.668,.095,TIN)
	p.box(0,2.939,.174,.146,.121,.135,DARK)

static func slips(p):
	p.box(.458,1.308,.193,.196,.291,.135,"637375")
	p.box(.458,1.409,.275,.17,.211,.038,"e9ce95")
	p.box(.484,1.467,.294,.101,.027,.007,BRICK)
	p.box(.458,1.296,.302,.19,.125,.03,TIN)
	p.box(.458,1.359,.3,.207,.017,.053,"bac0b0")
