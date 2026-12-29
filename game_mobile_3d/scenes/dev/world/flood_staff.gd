extends RefCounted
## The caller sets the frame at normal pool level, +Z facing the trail.
const FOOT=.3048
const OXIDE="ad4735"
const BLUE_BLACK="243b41"

static func build(k):
	# Wet timber below the splash line and a folded galvanized rain cap.
	k.box(0.,-.949,0.,.222,2.102,.208,"534c39",k.WOOD,.009,0.,true)
	k.box(0.,.791,0.,.222,1.378,.208,"846448",k.WOOD,.009,0.,true)
	k.box(0.,1.478,0.,.267,.046,.249,"697675",k.METAL,.007)
	k.box(0.,1.51,0.,.224,.02,.206,"afb5a9",k.METAL,.005)
	for y in [.19,1.335]:
		k.box(0.,y,0.,.244,.064,.224,"515957",k.METAL,.005)
		k.box(0.,y,-.122,.058,.044,.028,"8c9286",k.METAL,.004)
	k.box(0.,.665,.125,.26,1.49,.031,OXIDE,k.METAL,.005)
	k.box(0.,.658,.144,.231,1.443,.009,"f3e7bc",k.METAL)
	# One graduation per two inches. The red rule denotes each full foot.
	for i in range(27):
		var major=i%6==0
		var length=.119 if major else .084 if i%3==0 else .049
		k.box(-.115+length*.5,i*FOOT/6.,.151,length,.027 if major else .014,.007,OXIDE if major else BLUE_BLACK)
	for n in range(1,5):
		k.word(str(n),.061,n*FOOT,.155,.018,BLUE_BLACK,0.)
	k.hit(0.,-.24,.022,.26,3.52,.27)
