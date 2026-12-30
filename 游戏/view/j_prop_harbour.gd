extends "res://view/j_prop_mesh.gd"
## Waterline geometry is in local metres. Its planked deck matches the moving
## platform in Courier.deck. Bow, knees, transom and strakes share the same lines.
const ROPES=Color("bf9b67")
const PITCH=Color("472b21")
const RIM=Color("b48655")
const DECK=Color("a77c53")
const DESK=Color("734634")

func install(lib):
	if lib.has("jp_boat"):return
	hardware(lib)
	for large in [false,true]:
		hull(large)
		lib["jp_junk" if large else "jp_boat"]=mesh(lib.jp_linen)
	canopy()
	lib.jp_canopy=mesh(lib.jp_linen)
	sail()
	lib.jp_sail=mesh(lib.jp_linen)
	canvas()
	lib.jp_cloth=mesh(lib.jp_linen)
	loft([[-.225,.016,.016,0.],[-.216,.061,.061,0.],[-.187,.13,.13,0.],
		[-.146,.164,.164,0.],[-.082,.188,.188,0.],[0.,.192,.192,0.],
		[.082,.188,.188,0.],[.146,.164,.164,0.],[.187,.13,.13,0.],
		[.216,.061,.061,0.],[.225,.014,.014,0.]],Color.WHITE,false,24,Vector2(3.,1.4))
	for i in range(v.size()):
		var c=Color("922219") if i%25%3==0 else Color("ff8a47")
		var fade=absf(v[i].y)*4.
		cols[i]=c.lerp(Color("c32415"),fade)
	lib.jp_lamp=mesh(lib.jp_paper)
	loft([[-.26,.03,.03,0.],[-.14,.43,.47,.0,Color("ec6211")],[.0,.49,.50,.07,Color("ffc756")],
		[.17,.39,.32,.035,Color("ffe677")],[.373,.19,.14,-.155,Color("ff8017")],
		[.5,.104,.078,-.18,Color("ed471b")],[.62,.001,.001,-.015,Color("ffca50")]],Color("b62917"),false,12)
	lib.jp_flame=mesh(lib.shine)
	loft([[-.175,.006,.006,0.],[-.164,.091,.091,0.],[-.121,.139,.139,0.],[-.064,.157,.157,0.],
		[.062,.157,.157,0.],[.121,.139,.139,0.],[.164,.091,.091,0.],[.175,.006,.006,0.]],Color.WHITE,false,14)
	lib.jp_deadlamp=mesh(lib.jp_linen)
	var umber=Color("4c291b")
	loft([[-.218,.001,.001,0.],[-.218,.137,.137,0.],[-.207,.151,.151,0.],[-.088,.198,.198,0.],
		[.042,.217,.217,0.],[.117,.20,.20,0.],[.174,.161,.161,0.],[.19,.1,.1,0.],[.25,.108,.108,0.]],umber,false,22)
	lib.jp_jar=mesh(lib.jp_pottery)
	loft([[-.079,.001,.001,0.],[-.079,.055,.055,0.],[-.071,.057,.057,0.,Color("2a5490")],
		[-.058,.055,.055,0.],[-.043,.073,.073,0.],[.012,.109,.109,0.],[.035,.117,.117,0.,Color("235687")],
		[.047,.119,.119,0.,Color("235687")],[.059,.126,.126,0.],[.067,.119,.119,0.],[.023,.108,.108,0.],
		[.021,.106,.106,0.,Color("823f1c")],[.02,.001,.001,0.,Color("ba6531")]],Color("f9f5e5"),false,24)
	lib.jp_bowl=mesh(lib.jp_pottery)
	var saffron=Color("f8c15b")
	var bamboo=Color("986532")
	for j in range(17):
		for i in range(49):
			var a=TAU*i/48.
			var r=.303+j*.004+.005*sin(a*24.+PI*j)
			if j in [1,15,16]:r+=.01
			var c=saffron if (i+j)%2==0 else bamboo
			if j==1 or j==15:c=Color("784422")
			vert(Vector3(cos(a)*r,j*.014,sin(a)*r),Vector3(cos(a),-.2,sin(a)),Vector2(i/12.,j/12.),c)
			if i<48 and j<16:patch(j*49+i,49,true)
	loft([[.010,.001,.001,0.],[.010,.301,.301,0.],[.12,.324,.324,0.],[.121,.001,.001,0.]],bamboo,false,22)
	lib.jp_basket=mesh(lib.jp_linen)
	loft([[-.163,.001,.001,0.],[-.162,.092,.092,0.],[-.118,.177,.177,.001],
		[-.052,.21,.212,.0],[.033,.196,.199,.0],[.093,.165,.161,.0],[.164,.079,.081,.0],
		[.173,.07,.07,.0],[.238,.116,.116,.0],[.24,.013,.013,.0]],Color.WHITE,false,32,Vector2(4.,2.))
	for i in range(v.size()):
		var fac=.975+.048*sin((i%33)*TAU/4.)*(1.+v[i].y*2.)
		v[i]*=fac
		cols[i]=Color("6b7fa9") if fac>.92 else Color("4d5877")
	lib.jp_sack=mesh(lib.jp_linen)

func hull(large):
	var h=.98 if large else .65
	var width=1.61 if large else 1.17
	var half=3.56 if large else 2.23
	# A continuous cross section from gunwale to gunwale. Bow aft curve rises
	# outside the collision footprint, keeping the existing flat gangway traversable.
	var ribs=[[-1.15,.018,.38],[-1.097,.305,.244],[-1.05,.643,.106],
		[-1.,.858,.016],[-.84,.95,.0],[-.63,.989,.0],[-.31,1.,.0],
		[0.,1.,.0],[.31,1.,.0],[.7,.979,.0],[.97,.889,.0],[1.,.84,.012],
		[1.082,.675,.117],[1.13,.614,.154]]
	var bands=[[.99,.0,RIM],[1.,-.035,RIM],[1.,-.065,PITCH],[.994,-.168,DESK],[.983,-.183,PITCH],
		[.977,-.196,DESK],[.952,-.327,Color("855233")],[.941,-.342,PITCH],[.934,-.372,DESK],
		[.891,-.527,Color("74452e")],[.873,-.539,PITCH],[.858,-.557,DESK],[.797,-.704,DESK],
		[.731,-.818,PITCH],[.6,-.97,PITCH],[.366,-1.12,PITCH],[.02,-1.27,PITCH]]
	for side in [-1.,1.]:
		var off=v.size()
		for j in range(ribs.size()):
			var row=ribs[j]
			for i in range(bands.size()):
				var band=bands[i]
				var r=band[0]*row[1]*width
				var a=Vector3(r*side,h*(1.+band[1])+row[2],row[0]*half*(1.+band[1]*.092))
				vert(a,Vector3(side,band[1]*1.07,row[0]*pow(absf(row[0]),7.)*.69),Vector2(i*.128,j*.46),band[2])
				if i<bands.size()-1 and j<ribs.size()-1:patch(off+j*bands.size()+i,bands.size(),side>0.)
	var start=v.size()
	for j in range(ribs.size()):
		var row=ribs[j]
		for i in range(15):
			var x=(i-7)/7.
			vert(Vector3(x*width*row[1],h+row[2],half*row[0]),UP,Vector2(i*.23,j*.31),DECK if i%2==0 else RIM)
			if i<14 and j<ribs.size()-1:patch(start+j*15+i,15,true)
	for i in range(1,14):
		var x=(i-7)/7.
		prism(Vector3(x*width,h+.004,0.),Vector3(.011,.009,half*1.88),PITCH)
	# Narrow brass gunwale cap keeps the hull silhouette bright at a distance.
	for side in [-1.,1.]:
		for j in range(1,ribs.size()):
			var a=ribs[j-1]
			var b=ribs[j]
			var start_pt=Vector3(width*a[1]*side,h+a[2]+.039,a[0]*half)
			var end_pt=Vector3(width*b[1]*side,h+b[2]+.039,b[0]*half)
			var dir=end_pt-start_pt
			var lateral=dir.cross(UP).normalized()
			var b1=Basis(lateral,dir.normalized(),lateral.cross(dir.normalized()))
			prism((start_pt+end_pt)*.5,Vector3(.091,dir.length()+.012,.096),RIM,b1)
	prism(Vector3(0.,h*.595+.154,half*1.066),Vector3(width*1.199,h*.881,.081),DESK,Basis(X,.27))

func canopy():
	# Arched indigo canvas. Circumferential warp follows the curved bows.
	for j in range(37):
		var t=float(j)/36.
		for i in range(29):
			var a=i*PI/28.
			var r=.97+.022*cos(8.*PI*t)+.01*sin(a*31.-8.*t)
			var x=cos(a)*r
			var y=sin(a)*r
			var tint=Color("c4a577") if i in [1,27] or j in [1,35] else Color("ffffff")
			if j%9==0:tint=Color("775839")
			if i in [0,28] or j in [0,36]:tint=Color("e4ca90")
			vert(Vector3(x,y,t*2.-1.),Vector3(cos(a),sin(a),.04*sin(8.*PI*t)),Vector2(i/4.,j/6.),tint)
			if i<28 and j<36:patch(j*29+i,29)
func sail():
	for j in range(33):
		var k=float(j)/32.
		for i in range(25):
			var u=i/24.
			var x=(2.*u-1.)*(1.57-.27*k)+k*.29
			var y=1.04+3.72*k+.349*u*k
			var z=-.08-.433*sin(u*PI)-.048*sin(k*PI*8.)-.034*cos(u*38.)
			var tint=Color("eed9ad") if j%4 else Color("ad7e51")
			if i in [0,24]:tint=Color("996136")
			vert(Vector3(x,y,z),Vector3(.41*cos(u*PI),.09*cos(k*PI*8.),1.),Vector2(u*9.,k*10.),tint)
			if i<24 and j<32:patch(j*25+i,25)
	# The eight curved battens and their lashings.
	for i in range(9):
		var row=i*25*4
		for j in range(0,24,4):
			var a=v[row+j]
			var b=v[row+j+4]
			var x=(b-a).normalized()
			var z=x.cross(UP).normalized()
			prism((a+b)*.5+Z*.021,Vector3(a.distance_to(b)+.04,.038,.042),Color("875634"),Basis(x,z.cross(x),z))
func canvas():
	# Local anchor edge is at z=0. The moving edge follows the stall's retract clock.
	for j in range(21):
		var k=j*.05
		for i in range(57):
			var u=i/56.
			var a=sin(u*PI*7.)
			var y=.11*a*a-.15*sin(k*PI)+.09*sin(u*PI*3.)*k
			var col=Color("eacda3") if (i/8)%2==0 else Color("d7ae7a")
			if j==19 or j==1:col=Color("a6794b")
			vert(Vector3(u-.5,y,-k),Vector3(-.27*sin(u*TAU*7.),1.,-.22*cos(k*PI)),Vector2(u*12.,k*6.),col)
			if i<56 and j<20:patch(j*57+i,57)
	var off=v.size()
	for j in range(2):
		for i in range(57):
			var q=v[20*57+i]-UP*j*(.125+.046*cos(i*.79))
			vert(q,-Z,Vector2(i*.17,j*.52),Color("d2ae89") if not j else Color("a2734a"))
			if i<56 and j==0:patch(off+i,57)
