extends "res://view/ink.gd"
const Mount=preload("res://view/j_prop_mount.gd")
const Harbour=preload("res://view/j_prop_harbour.gd")
const CORD=Color("c09b69")
const DARK=Color("402b22")
const BRASS=Color("cf9b44")
const RIM=Color("af8657")
var g
var s
var p
var land
var t
func update(game):
	if not library.has("jp_boat"):Harbour.new().install(library)
	g=game
	p=g.p
	s=g.s
	t=s.time
	land=g.land
	begin()
	breakables()
	wine_house()
	if s.act==19:ridge_lamps()
	for key in land.mutable:
		var b=land.named[key]
		if not b.on or b.pos.distance_squared_to(p.pos)>115.*115.:continue
		match b.kind:
			"door":
				gate(b,key=="palace_door")
			"bars":
				for i in range(11):cyl(Vector3(137.55+i*.29,1.72,15),.098,3.44,GRAPH)
				for h in [.32,1.52,2.94]:box(139,h,15,3.04,.152,.233,SLATE)
				box(139,1.46,14.83,.315,.347,.184,GOLD)
			"wood":
				for j in range(26):box(54.59+j*.433,-.127,-16,.417,.255,4.2,PALE if j%3 else Color("a69e96"),ID,"plank")
				for side in [-1.,1.]:box(60,-.18,-16+side*1.94,11.23,.44,.21,WOOD,ID,"timber")
			"shoal":cube(b.pos,Vector3(b.w,.72,b.d),PALE)
	if s.flood:
		for xx in [54.46,65.54]:
			for zz in [-17.81,-14.19]:
				box(xx,.72,zz,.087,1.46,.087,WOOD)
				box(xx,1.23,zz,.114,.38,.474,WINE)
				box(xx,1.25,zz,.151,.07,.32,WHITE)
	if not s.broken:stall()
	elif p.pos.distance_squared_to(Vector3(40,0,-36))<3600.:
		for i in range(5):
			box(40.+cos(i)*.334,.069+.095*absf(sin(i)),-36.69+.327*i,3.15+.38*sin(i*2.),.084,.253,WOOD if i%2 else RIM,Basis(UP,.18*cos(i))*Basis(Vector3.RIGHT,.084*i),"plank")
		for i in [-1.,1.]:
			append("jp_basket",Vector3(40+i*1.742,.396,-36.+i*.779),Vector3.ONE,Color.WHITE,Basis(Vector3.BACK,i*1.192))
			beam(Vector3(40.+i*1.81,.272,-36.109),Vector3(40+i*2.64,.055,-37.676),.097,CORD)
		for i in range(29):
			orb(Vector3(40+sin(i*2.45)*2.35,.11,-36.+cos(i*4.23)*1.68),.212,GOLD if i%2 else RED)
	if s.bag.status!="done":
		signet(g.cargo.receipt_point()+UP*1.23,CYAN,.15)
	if not s.cart.gone:
		wagon(s.cart.pos,s.cart.dir,s.cart.t*3.2,"cart")
		if not s.cart.arrived:signet(s.cart.pos+UP*2.52,GOLD,.23)
	if not s.truck.gone:wagon(s.truck.pos,s.truck.dir,s.cart.t*4.,"truck")
	if s.scene!=1:wagon(s.block.pos,Vector3.FORWARD,s.block.pos.z*2.8,"block")
	if s.help_cart:wagon(s.cart_help,Vector3.FORWARD,0.,"cart")
	if s.bag.status!="done":
		var q=s.bag.pos
		if s.bag.status=="hand" and s.bag.owner=="hero":
			q=p.pos+Vector3(-p.face.z,0,p.face.x)*.425+p.face*.22+UP*.87
		if s.bag.owner=="hero" and p.aim>.01:q=p.pos+Vector3(-p.face.z,0,p.face.x)*.356+p.face*(-.32)+UP*1.45
		sack(q)
		if s.bag.status not in ["sealed","hand"]:signet(q+UP*.52,GOLD,.147)
	if not s.ledger_taken:
		box(151,.998,-90,.384,.041,.476,Color("edd6ac"))
		for y in [.976,1.021]:box(151,y,-90,.405,.008,.495,Color("303a57"))
		box(151.116,1.026,-90.094,.064,.006,.224,Color("ffdda5"))
		for i in range(4):
			box(150.821,1.001,-90.194+i*.129,.057,.058,.01,CORD)
			box(151.116,1.031,-90.17+i*.046,.031,.005,.026,BROWN)
		box(150.977,1.03,-89.858,.043,.006,.043,WINE)
		signet(Vector3(151,1.62,-90),GOLD,.178)
	if not s.key:
		var q=g.story.KEY
		beam(q+UP*.08,q+UP*.59,.02,GRAPH)
		append("hoop",q,Vector3.ONE*.26,GOLD,Basis(Vector3.RIGHT,PI*.5))
		beam(q,q-UP*.38,.062,GOLD)
		for dy in [.243,.288,.351]:cube(q+Vector3(.046,-dy,0.),Vector3(.131,.028,.042),BRASS)
		for dy in [.086,.139]:cyl(q-UP*dy,.11,.025,BRASS)
	for i in range(g.story.HERBS.size()):
		if i in s.gathered:continue
		var q=g.story.HERBS[i]
		for j in range(5):
			ball(q+Vector3(.135*cos(j*1.26),.196,.135*sin(j*1.26)),Vector3(.105,.46,.126),SAGE,Basis(UP,j*1.26)*Basis(Vector3.BACK,j*.41-.8))
		orb(q+UP*.46,.114,GOLD)
	if s.snow==1:
		for i in range(land.tracks.size()):
			var q=land.tracks[i]
			ball(q+Vector3(.113 if i%2 else -.113,0.,0.),Vector3(.148,.036,.305),SLATE,Basis(UP,.74),"low")
			if i==9:beam(q,q+Vector3(-.69,.032,-.31),.065,WOOD)
	for v in s.tracks:
		var q=v[0]
		if q.distance_squared_to(p.pos)>1050.:continue
		ball(q+UP*.024,Vector3(.14,.025,.29),SOFT,Basis(UP,-atan2(v[1].x,-v[1].z)),"low")
	if -p.pos.z>46. or p.pos.y>4.:
		ship(s.ferry.pos,s.ferry.dir,true)
		if s.passage.on:ship(s.passage.pos,Vector3.LEFT if s.passage.west else Vector3.RIGHT,false)
		ship(s.skiff.pos,s.skiff.dir,false)
		if s.fire!=3:ship(s.fire_pos,Vector3.FORWARD,false,true)
		if s.fire!=3:fire()
	if g.config.detail or p.pos.distance_to(Vector3(60.,0,-40.))<40.:
		for n0 in [7.,29.,68.,86.,168.]:ship(Vector3(59,0,-n0),Vector3.FORWARD,false,false,.65)
	if p.pos.z>60.:
		for a in [[36.,153.,.78],[49.,178.,1.],[74.,146.,.92],[99.,184.,.84],[7.,181.,1.],[0.,145.,.78],[59.,91.,.76],[143.,141.,1.]]:
			ship(Vector3(a[0],0,a[1]),Vector3(sin(a[0]),0,cos(a[0])),a[2]==1.,false,a[2])
	if s.mini=="fish":
		var q=Vector3(56.15,land.water_h+(.09 if s.bite<=0. else -.038)+sin(t*9.)*.053,-74.)
		orb(q,.165,RED,"bead")
		beam(p.pos+UP,Vector3(55.71,1.45,-74.),.05,WOOD)
		beam(Vector3(55.71,1.45,-74.),q,.013,WHITE)
		if s.bite>0.:append("ring",q+UP*.099,Vector3(.9,.081,.9),WHITE)
	# Objects with a deliberately restrained cue. A unique color stays visible with the map hidden.
	for a in land.lanterns:
		if a[0].distance_squared_to(p.pos)>82.*82.:continue
		lamp(a[0],a[1] not in s.disabled_lamps)
	for deco in land.decorations:
		if deco[0]!="flag" or deco[1].distance_squared_to(p.pos)>56.*56.:continue
		var pivot=deco[1]+UP*3.67*deco[3]
		var prev=pivot
		var gust=maxf(.2,s.wind)+.19*sin(t*2.+pivot.x)
		for k in range(5):
			var u=(k+1)*.2
			var q=pivot+Vector3(u*.24,-u*(.81-.62*gust)+sin(t*6.+u*4.+pivot.x)*.097*u,-u*(.35+1.38*gust))
			beam(prev,q,.084,CYAN if deco[4]=="teal" else HONEY,"box",.035)
			prev=q
	if s.heat>=4:
		for dx in [-1.,1.]:
			var q=Vector3(55,.6,-40+dx*2.03)
			for j in [-.66,.66]:beam(q+Vector3(0,-.53,j),q+Vector3(.21,.66,j),.123,BROWN)
			cube(q,Vector3(.182,.2,1.94),WINE)
	for i in range(3):
		var q=Vector3(108.+i*6.,1.68,-116)
		var h=sin(s.bamboo[i]*17.)*s.bamboo[i]*.12
		for side in [-1.,1.]:
			var a=q+Vector3(.0,.0,1.11*side)
			beam(a+Vector3(-1.72,.045,.0),a+Vector3(1.72,.04+h,0),.092,Color("609788"))
	if s.scene==1:
		for x in [9,17,22]:
			var q=Vector3(x,3.12,-19.66)
			signet(q,CYAN,.17)
	if s.tour in [1,2]:
		for i in range(1,4):
			var target=g.course.TARGETS[i]
			var color=HONEY if i==s.run_pad else (CYAN if i>s.run_pad else SAGE)
			var floor_h=land.named[g.course.TILES[i-1]].level(target)
			var q=Vector3(target.x,floor_h+.065,target.z)
			for dx in [-1.87,1.87]:
				beam(q+Vector3(dx,0.,0),q+Vector3(dx,.65,0),.054,color,"mark")
				orb(q+Vector3(dx,.67,0),.119,color,"bead")
		for j in [12.9,15.3,17.7]:signet(Vector3(j,6.6,-91.18),CYAN,.21)
		# The dotted line is the player's own fastest recorded route, sampled every 50 ms.
		if g.config.trail and s.ghost.size()>1:
			var ix=clampi(floori(s.run_t/3.),0,s.ghost.size()-1)
			for k in range(0,s.ghost.size(),2):orb(s.ghost[k]+UP*.125,.08,PALE,"bead")
			orb(s.ghost[ix]+UP*.49,.196,HONEY,"bead")
	if p.aim>.18 and g.bag_held():
		var points=g.cargo.predict()
		for i in range(points.size()):
			if i>0:orb(points[i],.075 if i<points.size()-1 else .165,HONEY,"bead")
		if points.size()>1:append("ring",points[-1]+UP*.03,Vector3(.54,.075,.54),HONEY)
	flush()
func signet(q,tint,size):
	var a=Basis(UP,-p.yaw)*Basis(Vector3.BACK,PI/4.)
	q.y+=.065*sin(t*3.6)
	cube(q,Vector3(size,size,size*.24),tint,a,"mark")
	cube(q,Vector3(size*.52,size*.52,size*.28),GRAPH,a,"mark")
func gate(b,imperial):
	var paint=Color("ab3d2b") if imperial else Color("885032")
	var nearby=b.pos.distance_squared_to(p.pos)<24.*24.
	origin(b.pos)
	var rot=Basis(Vector3.RIGHT,PI*.5)
	for side in [-1.,1.]:
		var x=side*b.w*.25
		box(x,0,0,b.w*.494,b.h,b.d,paint,ID,"plank")
		for i in [-1.,1.]:
			box(x+i*(b.w*.25-.071),0,0,.114,b.h,b.d+.046,DARK if not imperial else WINE,ID,"timber")
		for height in [-.461,-.246,.18,.461]:
			box(x,b.h*height,0,b.w*.495,.113,b.d+.061,BRASS if imperial else DARK)
			if nearby:
				for k in range(5):
					cyl(Vector3(x+(k-2)*b.w*.093,b.h*height,0),.048,b.d+.091,BRASS,rot)
		var h=1.306-b.pos.y
		for front in [-1.,1.]:
			var loc=Vector3(side*.209,h,front*(b.d*.5+.026))
			cyl(loc,.269,.057,BRASS,rot)
			cyl(loc+Vector3.BACK*front*.023,.199,.034,DARK,rot)
			orb(loc+Vector3.BACK*front*.082,.119,BRASS)
			append("hoop",loc+Vector3(0,-.113,front*.091),Vector3.ONE*.248,BRASS,rot)
	reset()
func lamp(q,lit,size=1.):
	var near=p.pos.distance_squared_to(q)<29.*29.
	origin(q,0.,size)
	var swing=.058*s.wind*sin(t*2.4+q.z*.65+q.x)
	var axis=Basis(Vector3.BACK,swing)
	cyl(UP*.327,.019,.28,DARK)
	if lit:
		append("jp_lamp",Vector3.ZERO,Vector3.ONE,Color.WHITE,axis)
		if near:
			for h in [-.14,-.07,.0,.07,.14]:
				var w=.339 if absf(h)>.12 else (.372 if h!=0. else .38)
				cyl(axis*UP*h,w,.008,Color("ff9247"),axis,"disc")
	else:append("jp_deadlamp",Vector3.ZERO,Vector3.ONE*1.18,Color("4a302c"),axis)
	for h in [-.207,.207]:
		cyl(axis*UP*h,.207,.058,DARK,axis)
		if near:cyl(axis*UP*h,.22,.021,BRASS,axis)
	if near:
		orb(axis*UP*-.26,.069,BRASS)
		beam(axis*UP*-.271,axis*UP*-.442,.049,RED,"taper")
		for i in [-1.,1.]:
			beam(axis*UP*-.277,axis*Vector3(.034*i,-.417,swing),.014,Color("fd963b"))
	reset()

func stall():
	if p.pos.distance_squared_to(Vector3(40,0,-36))>90.*90.:return
	for x in [37.55,42.45]:
		for z in [-35.23,-36.78]:
			cyl(Vector3(x,1.083,z),.093,2.166,Color("9b6d42"))
			for y in [.08,.889,1.992,2.047]:cyl(Vector3(x,y,z),.107,.046,CORD)
		box(x,2.,-36,.119,.13,1.92,BROWN,ID,"timber")
	for side in [-1.,1.]:
		box(40,1.982,-36+side*.829,5.35,.121,.09,WOOD,ID,"timber")
		box(40,.794,-36+side*.537,4.29,.145,.086,BROWN,ID,"timber")
		for i in [-1.,0.,1.]:
			box(40+i*1.991,.431,-36+side*.525,.123,.87,.131,BROWN,ID,"timber")
	box(40,.905,-36,4.48,.109,1.36,PALE,ID,"plank")
	box(40,.211,-36,4.18,.082,1.12,WOOD,ID,"plank")
	var d=1.86*(1.-s.roof_clock)+.14
	append("jp_cloth",Vector3(40.,2.085,-35.12),Vector3(5.36,1.,d),Color.WHITE)
	var close=p.pos.distance_squared_to(Vector3(40,1,-36))<27.*27.
	if close:
		beam(Vector3(37.32,2.083,-35.12-d),Vector3(42.68,2.083,-35.12-d),.047,CORD)
		for side in [-1.,1.]:
			for z in [-35.23,-36.76]:
				beam(Vector3(40.+side*2.45,1.548,z),Vector3(40.+side*2.018,2.,z),.059,BROWN)
		# A linen cloth over the counter, two baskets below and five displays of produce.
		box(39.12,.756,-36.687,.746,.432,.024,Color("e8d6b3"))
		for z in [-36.701,-35.299]:
			box(39.12,.58,z,.747,.019,.014,INDIGO)
		for x in [38.47,41.31]:
			append("jp_basket",Vector3(x,.257,-36.113),Vector3(1.,1.72,1.),Color.WHITE)
		var fan=Vector3(37.547,1.502,-35.131)
		beam(fan+UP*.438,fan-UP*.377,.021,CORD)
		ball(fan,Vector3(.334,.431,.062),Color("d0a460"))
		for j in range(-2,3):beam(fan-UP*.186,fan+Vector3(.05*j,.12,.026),.013,PALE)
	var base=[Color("b73225"),Color("eb8124"),Color("e5bd48"),Color("df926a"),Color("93af44")]
	for i in range(5):
		var q=Vector3(38.33+.836*i,.962,-36.137+.074*sin(i*2.))
		append("jp_basket",q,Vector3.ONE,Color.WHITE)
		if close:
			for j in range(13):
				var u=j*TAU/8.
				var r=.244 if j<8 else (.137 if j<12 else .0)
				var height=.203 if j<8 else (.297 if j<12 else .387)
				var loc=q+Vector3(sin(u)*r,height+.014*cos(j*1.4),cos(u)*r)
				ball(loc,Vector3(.171,.17+.016*(i%3),.171),base[i].lightened(.026*(j%4)),ID,"ball")
				if j in [1,4,8,10,12]:
					beam(loc+UP*.064,loc+UP*.104,.011,BROWN)
					ball(loc+Vector3(.035,.1,.0),Vector3(.094,.017,.043),Color("668538"),Basis(Vector3.BACK,.3),"low")
		else:
			ball(q+UP*.214,Vector3(.581,.23,.58),base[i],ID,"low")

func wagon(pos,dir,roll,kind):
	if p.pos.distance_squared_to(pos)>105.*105.:return
	var near=p.pos.distance_squared_to(pos)<34.*34.
	var truck=kind=="truck"
	var hand=kind=="block"
	var cart=kind=="cart"
	var speed=s.cart.speed if cart else (s.truck.speed if truck else 0.)
	if not hand:
		var lead=pos+dir*2.87
		if not cart or pos==s.cart.pos:
			# The moving hitch sits between the escort and the wagon shafts.
			Mount.draw(self,lead,dir,t*maxf(3.4,speed*3.2),speed*2.2,Color("9b5c3d") if cart else Color("bb976c"),false,true)
	origin(pos,-atan2(dir.x,-dir.z))
	var deck=.66 if hand else (.9 if truck else 1.12)
	var w=1.41 if hand else (2. if truck else 1.84)
	var d=1.18 if hand else 3.
	box(0,deck-.082,0,w,.145,d,WOOD,ID,"plank")
	var turn=roll if speed>.015 or hand else 0.
	if not hand:
		# Wheel angle is derived from position even when a roadblock stops the convoy.
		turn=(pos.x+pos.z)*(-1. if dir.x+dir.z<0. else 1.)/.47
	for side in [-1.,1.]:
		box(side*(w*.5-.021),deck-.13,0,.084,.202,d+.086,DARK,ID,"timber")
		if hand:
			wheel(Vector3(side*.747,.394,0),.79,turn)
			box(.575*side,.649,.702,.079,.078,1.741,BROWN,ID,"timber")
			box(.684*side,.854,0,.05,.413,1.2,WOOD,ID,"plank")
			box(0,.854,.54*side,1.36,.413,.05,WOOD,ID,"plank")
			box(.568*side,.305,.522,.084,.608,.084,BROWN,ID,"timber")
			for z in [-.51,.51]:box(.712*side,.852,z,.051,.468,.086,DARK)
			continue
		for z in [-1.04,1.04]:
			wheel(Vector3(side*(w*.5+.059),.47,z),.944,turn)
			if side>0.:box(0,.49,z,w+.12,.112,.111,DARK)
			box(.63*side,.66,z,.121,.414,.122,BROWN,ID,"timber")
		box(.63*side,deck-.219,0.,.144,.157,2.87,BROWN,ID,"timber")
		box(.426*side,.942,-2.224,.083,.086,2.13,WOOD,ID,"timber")
		if truck:
			box(.926*side,deck+.144,.0,.088,.298,2.986,WOOD,ID,"plank")
			box(.926*side,deck+.315,.0,.103,.052,2.986,CORD)
		if near:
			for z in [-1.34,.013,1.34]:
				box(side*(w*.5+.006),deck-.119,z,.082,.236,.067,DARK)
				orb(Vector3(side*(w*.5+.051),deck-.135,z),.042,BRASS)
			beam(Vector3(.426*side,.96,-3.128),Vector3(.319*side,1.209,-3.299),.042,BRASS)
			cyl(Vector3(.425*side,.946,-3.078),.108,.112,CORD,Basis(Vector3.RIGHT,PI*.5))
	if hand:
		beam(Vector3(-.718,.395,0),Vector3(.718,.395,0),.081,DARK)
		append("hoop",Vector3(0,.868,.606),Vector3.ONE*.134,BRASS,Basis(Vector3.RIGHT,PI*.5))
	if cart:
		# Keep the rear platform clear for an on-foot handoff and use the exact sack anchor.
		var boarded=p.station=="cart" and p.pos.distance_squared_to(pos)<4.
		var offset=1.045 if not boarded else .324
		var cloth_col=Color("414b6a")
		for side in [-1.,1.]:
			box(.822*side,deck+.225,-.502,.08,.464,1.952,WOOD,ID,"plank")
			for i in range(5 if near else 2):
				var zz=-1.401+i*(.453 if near else 1.812)
				box(.86*side,deck+.217,zz,.063,.609,.062,BRASS if i%2==0 else BROWN)
				if near:
					var prev=Vector3(.853*side,deck+.403,zz)
					for j in range(1,7):
						var a=j*PI/12.
						var q=Vector3(.858*side*cos(a),deck+.403+.819*sin(a),zz)
						beam(prev,q,.036,CORD)
						prev=q
			if near:beam(Vector3(.62*side,deck+.135,.326),Vector3(.64*side,deck+.015,1.407),.039,CORD)
		append("jp_canopy",Vector3(0,deck+.403,-1.478+offset),Vector3(.855,.81,offset),cloth_col)
		box(0,deck+.336,-1.425,1.603,.665,.079,BROWN,ID,"plank")
		crate(Vector3(.025,deck+.231,.052),Vector3(1.021,.46,.641))
		flag(Vector3(.788,deck,.522),.544,WINE)
	reset()
func sack(pos):
	origin(pos)
	append("jp_sack",Vector3.ZERO,Vector3.ONE,Color.WHITE)
	for i in range(2):cyl(UP*(.147+i*.026),.185,.027,CORD)
	for side in [-1.,1.]:
		beam(Vector3(.035*side,.17,.091),Vector3(.117*side,.042,.191),.017,CORD)
		orb(Vector3(.117*side,.042,.191),.038,BRASS)
		cube(Vector3(0,-.022,.194*side),Vector3(.121,.121,.033),GOLD,Basis(Vector3.BACK,PI*.25))
	reset()
func ship(pos,dir,large,distress=false,size=1.):
	if p.pos.distance_squared_to(pos)>105.*105.:return
	var near=p.pos.distance_squared_to(pos)<34.*34.
	var h=.98 if large else .65
	var w=3.22 if large else 2.34
	var d=7.12 if large else 4.46
	origin(Vector3(pos.x,land.water_h+.027*sin(t*1.59+pos.z),pos.z),-atan2(dir.x,-dir.z),size)
	append("jp_junk" if large else "jp_boat",Vector3.ZERO,Vector3.ONE,Color.WHITE)
	for side in [-1.,1.]:
		if near:
			for dz in [-1.,1.]:
				var q=Vector3(side*w*.368,h+.136,d*.413*dz)
				cyl(q,.095,.257,DARK)
				cyl(q+UP*.092,.138,.044,BRASS)
				cyl(q-UP*.081,.143,.053,CORD)
			box(w*.455*side,h+.127,d*.37,.076,.073,.687,RIM,ID,"timber")
	# The working boat has an eccentric mast and open deck for traversing players.
	if large:
		var mast=Vector3(-.41,h,-.913)
		append("jp_sail",mast,Vector3.ONE,Color.WHITE)
		cyl(mast+UP*2.632,.123,5.264,BROWN)
		cyl(mast+UP*5.274,.154,.133,BRASS)
		for side in [-1.,1.]:
			beam(mast+UP*5.,Vector3(side*1.361,h+.196,1.991),.021,CORD)
			beam(mast+UP*4.93,Vector3(side*.92,h+.136,-3.17),.021,CORD)
			for j in range(3):
				box(side*1.429,h+.145,j*.748+.179,.06,.304,.078,WOOD,ID,"timber")
			box(side*1.429,h+.285,.923,.089,.071,1.622,RIM,ID,"timber")
		if not s.ferry_pass:
			crate(Vector3(0,h+.176,2.413),Vector3(.548,.333,.413))
			cube(Vector3(0,h+.38,2.413),Vector3(.186,.048,.258),GOLD,ID,"mark")
		box(0,h-.42,d*.561,.113,1.63,.443,WOOD,Basis(Vector3.RIGHT,-.299),"timber")
	elif size<.99 or distress:
		# Rescue boat has an open working deck for the sailor and the player.
		var mid=1.211 if distress else 0.
		var half=.593 if distress else 1.224
		for side in [-1.,1.]:
			box(.829*side,h+.28,mid,.051,.56,half*2.,BROWN,ID,"plank")
			for z in [mid-half*.93,mid+half*.93]:
				cyl(Vector3(.84*side,h+.331,z),.068,.661,BROWN)
				if near:beam(Vector3(.84*side,h+.64,z),Vector3(.449*side,h+1.316,z),.033,CORD)
		append("jp_canopy",Vector3(.0,h+.584,mid),Vector3(.856,.84,half),Color("414054"))
		if near:
			var spot=Vector3(.059,h+1.022,mid-half*.935)
			append("jp_lamp",spot,Vector3.ONE*.569,Color.WHITE)
			beam(spot+UP*.127,spot+UP*.418,.022,BRASS)
		if distress:
			cyl(Vector3(-.514,h+1.844,-1.365),.073,3.688,BROWN)
			append("jp_sail",Vector3(-.514,h,-1.365),Vector3.ONE*.681,Color.WHITE)
	else:
		for j in [-1.,1.]:
			box(0,h+.045,j*1.35,1.889,.087,.284,WOOD,ID,"plank")
	if not large:
		var a=Vector3(-.34,h+.58,1.254)
		var b=Vector3(1.767,h-.652+.13*sin(t*2.),2.639)
		beam(a,b,.061,RIM)
		beam(a.lerp(b,.793),b,.167,WOOD,"box",.053)
	if near:
		var phase=fmod(t*1.3+pos.x,1.)
		for side in [-1.,1.]:
			var stern=Vector3(.421*w*side,.018,d*(.395+phase*.178))
			beam(stern,stern+Vector3(.422*side,.002,.611),.024,Color("b2d0c6"))
	reset()
func fire():
	if s.fire==1:
		var q=s.fire_pos
		if s.rope:beam(q+Vector3(-1.,.41,.0),Vector3(49.81,.61,-121),.078,Color("e3b34a"))
		for i in range(19):
			var state=fmod(t*1.8+i*.67,1.)
			var loc=q+Vector3(sin(i*5.)*.86,.29+state*.82,cos(i)*1.39)
			append("jp_flame",loc,Vector3(.33+.12*sin(i),.65+state*.62,.35),Color.WHITE,Basis(UP,i*1.78+t*3.))
			if i%2==1:orb(loc+Vector3(state*.35,state*1.45,.08*sin(i+t)),.043*(1.-state*.83),HONEY,"bead")
			if i%3==0:orb(loc+UP*(1.3+state*1.6),.687+state*.92,SOFT,"low")
	var a=Vector3(49.15,.27,-119.5)
	var dest=a+Vector3(2.73,.15,.0) if s.ladder else a+Vector3(.22,3.3,0.)
	for sign1 in [-1.,1.]:beam(a+Vector3.BACK*sign1*.39,dest+Vector3.BACK*sign1*.39,.076,WOOD)
	for j in range(8):
		var q=a.lerp(dest,j/7.)
		beam(q+Vector3.BACK*.41,q-Vector3.BACK*.41,.063,PALE)
	orb(dest,.177,GOLD)

# Market benches and practice racks, with persistent debris after an impact.
func breakables():
	for i in range(g.fight.FURNITURE.size()):
		var q=g.fight.FURNITURE[i]
		if q.distance_squared_to(p.pos)>3600.:continue
		if s.splinters.has(i):
			for j in range(5):
				var rot=Basis(UP,1.22*j+i)
				cube(q+rot*Vector3(.24+.09*j,.041,.18),Vector3(.76-j*.08,.062,.14),WOOD if j%2 else BROWN,rot,"plank")
			continue
		var axis=Basis(UP,PI*.5 if i==1 else 0.)
		for side in [-1.,1.]:
			for offset in [-1.,1.]:
				cube(q+axis*Vector3(.7*side,.32,.19*offset),Vector3(.08,.64,.084),BROWN,axis,"timber")
			cube(q+axis*Vector3(.7*side,.183,0),Vector3(.062,.059,.43),WOOD,axis)
			cube(q+axis*Vector3(0,.5,side*.183),Vector3(1.63,.137,.07),BROWN,axis,"timber")
			cube(q+axis*Vector3(0,.63,side*.15),Vector3(1.87,.11,.286),WOOD,axis,"plank")
		for j in range(i%3+1):
			var bowl=q+axis*Vector3(.42*(j-.75),.764,0.)
			if j==1:jar(bowl+UP*.139,axis)
			else:append("jp_bowl",bowl,Vector3.ONE,Color.WHITE,axis)

# Both the intact set and the debris derive from the exact collision footprint.
# Simulation timestamps keep thrown objects in sync across pause, retry and restore.
func wine_house():
	if p.pos.distance_squared_to(Vector3(28.,0.,-32.))>1600.:return
	if s.scene==18:upper_hall()
	if s.act in [18,21]:
		for q in [Vector3(26.85 if s.act==18 else 24.85,2.96,-32.04),Vector3(31.43,2.96,-32.04)]:
			beam(q+UP*.52,q+UP*.69,.038,GRAPH)
			lamp(q,true,1.25)
	for i in range(land.INN_WOOD.size() if s.scene in [18,21] else 2):
		if s.scene==21 and i not in [0,1,8,9]:continue
		var b=land.named["inn_frag"+str(i)]
		origin(Vector3(b.pos.x,0.,b.pos.z))
		if s.inn_ruin.has(i):
			flying_wood(i,b,s.inn_ruin[i])
		elif i==10:
			window_shutter(b)
		elif i>=8:
			wooden_screen(b)
		else:
			var table=i<4
			for dx in [-1.,1.]:
				for dz in [-1.,1.]:
					box(dx*(b.w*.5-.12),b.h*.47,dz*(b.d*.5-.09),.112,b.h*.94,.112,BROWN,ID,"timber")
					box(dx*(b.w*.5-.12),.052,dz*(b.d*.5-.09),.121,.063,.121,BRASS)
				box(0,b.h*.68,dx*(b.d*.5-.09),b.w-.18,.082,.077,BROWN,ID,"timber")
				box(dx*(b.w*.5-.12),b.h*.343,0,.063,.056,b.d-.117,BROWN,ID,"timber")
			box(0,b.h-.06,0,b.w,.12,b.d,WOOD,ID,"plank")
			for side in [-1.,1.]:
				box(0,b.h-.047,b.d*.5*side,b.w,.024,.014,GOLD)
			if table:
				for dx in [-.46,.465]:
					var seat=Vector3(dx,b.h+.079,.15)
					append("jp_bowl",seat,Vector3.ONE,Color.WHITE)
				jar(Vector3(-.13,b.h+.216,-.136),ID)
				for dz in [.09,.127]:box(.28,b.h+.017,dz,.247,.024,.021,PALE)
				append("jp_bowl",Vector3(.322,b.h+.033,-.167),Vector3(1.38,.418,1.38),Color.WHITE)
				for j in range(7):
					ball(Vector3(.322+.093*sin(j),b.h+.068,-.167+.093*cos(j)),Vector3(.089,.062,.09),Color("dfa452") if j%2 else Color("c17535"),ID,"low")
		reset()
func upper_hall():
	var cedar=Color("744336")
	var stage=land.named.loft
	var panel=stage.w/12.
	for i in range(12):
		box(stage.x1+(i+.5)*panel,stage.pos.y,stage.pos.z,panel-.007,stage.h-stage.lo,stage.d,WOOD if i%3 else BROWN,ID,"plank")
	for i in range(land.GALLERY_STEPS):
		var step=land.named["loft_step"+str(i)]
		cube(step.pos,Vector3(step.w,step.h,step.d),cedar,ID,"timber")
		box(step.pos.x,step.h-.03,step.pos.z,step.w+.02,.06,step.d,WOOD,ID,"plank")
		box(step.pos.x,step.h-.085,step.z1-.007,step.w,.028,.025,GOLD)
		if i%2==0:box(step.x2-.035,step.h+.23,step.pos.z,.073,.49,.073,cedar)
	var first=land.named.loft_step0
	var last=land.named.loft_step6
	beam(Vector3(first.x2-.035,first.h+.48,first.pos.z),Vector3(last.x2-.035,last.h+.48,last.pos.z),.09,WINE)
	for key in ["loft_left","loft_right"]:
		var frame=land.named[key]
		cube(frame.pos,Vector3(frame.w,frame.h-frame.lo,frame.d),cedar)
	for i in range(10):
		box(26.31,2.24,-28.57-i*.393,.074,.54,.074,WINE)
	box(26.31,2.53,-30.34,.132,.112,3.81,cedar)
	box(26.31,2.59,-30.34,.072,.012,3.8,GOLD)
	box(24.54,1.9,-28.32,3.69,.155,.18,WINE)
	for x in [23.57,26.02]:
		box(x,2.826,-28.41,.128,1.78,.21,WINE)
		box(x,3.54,-28.41,.18,.099,.252,GOLD)
func window_shutter(b):
	var h=b.h-b.lo
	for side in [-1.,1.]:
		var x=side*b.w*.25
		box(x,b.pos.y,0.,b.w*.49,h,.082,Color("e6b369"),ID,"lattice")
		for j in range(4):box(x-.53+.353*j,b.pos.y,0.,.069,h,.14,BROWN)
		for j in range(4):box(x,b.lo+.07+j*.52,0.,b.w*.5,.084,.14,BROWN)
		box(x,b.lo+.79,.072,.36,.36,.024,WINE,Basis(Vector3.BACK,PI*.25))
func ridge_lamps():
	# Raised lanterns frame the wet roof edges, leaving the central chase lane clear.
	for x in [22.58,34.18,45.68]:
		var q=Vector3(x,5.61,-45.1)
		var mast=q+Vector3(.54,0.,0.)
		cyl(mast-UP*.41,.081,1.97,BROWN)
		cube(q+Vector3(.19,.464,0.),Vector3(1.21,.08,.083),WOOD)
		beam(mast+UP*.16,q+UP*.45,.064,BROWN)
		lamp(q+Vector3(sin(t*4.1+x)*.06,.0,0.),true)
func jar(q,basis):
	append("jp_jar",q,Vector3.ONE,Color.WHITE,basis)
	cyl(q+basis*Vector3(0,.23,0),.292,.103,WINE,basis,"taper")
	cyl(q+basis*Vector3(0,.277,0),.231,.039,RED,basis)
	cyl(q+basis*Vector3(0,.222,0),.267,.022,CORD,basis)
	cube(q+basis*Vector3(0,0,.216),Vector3(.181,.181,.014),RED,basis*Basis(Vector3.BACK,PI*.25))
	cube(q+basis*Vector3(0,0,.227),Vector3(.063,.083,.015),HONEY,basis)
func wooden_screen(b):
	box(0,b.h*.5,0,b.w,b.h,.09,BROWN,ID,"timber")
	box(0,1.59,.049,b.w-.19,1.68,.018,Color("dbc89e"))
	for h in [.17,.66,2.45]:
		box(0,h,.056,b.w,.054,.045,GOLD)
	for side in [-1.,1.]:
		box(side*(b.w*.5-.075),b.h*.5,0,.135,b.h,.154,WINE)
		for k in range(4):
			box(side*(.105+.197*k),.41,.053,.042,.416,.044,WOOD)
		var rot=Basis(Vector3.BACK,.26*side)
		cube(Vector3(side*.47,1.59,.071),Vector3(.038,1.68,.023),Color("79724e"),rot)
		for k in range(4):
			var leaf=Vector3(side*(.59-.11*k),1.04+.368*k,.092)
			ball(leaf,Vector3(.086,.335,.034),SAGE,Basis(Vector3.BACK,side*(.9 if k%2 else -.76)),"low")
func flying_wood(i,b,impact):
	var age=maxf(0.,t-impact.time)
	var screen=i>=8
	var stool=i in range(4,8)
	var axis=impact.dir.cross(UP).normalized()
	if axis.length_squared()<.01:axis=Vector3.RIGHT
	var count=8 if screen else (4 if stool else 10)
	for j in range(count):
		var k=float(11*i+j)
		var launch=(3.37+1.28*cos(k*3.127)) if j<6 else 5.38
		var h=(b.lo+.25+fmod(k*.57,1.39)) if screen else b.h
		var duration=(launch+sqrt(launch*launch+40.*h))*.05
		var u=minf(duration,age)
		var spread=Vector3(sin(k*2.36),0.,cos(k*2.36))
		var q=spread*.314+(impact.dir*(1.32+sin(k))+.96*spread)*u
		q.y=maxf(.064,h+launch*u-10.*u*u)
		var spin=Basis(UP,k*1.2+u*2.)*Basis(axis,u*PI*(1.+j%3)/duration)
		if i<4 and j>=6:
			if u<duration:
				if j==6:jar(q,spin)
				else:append("jp_bowl",q,Vector3.ONE,Color.WHITE,spin)
			else:
				cube(q,Vector3(.112,.061,.206),WHITE if j%2 else GRAPH,spin)
				cyl(q-UP*.047,.35,.015,Color("a98363"))
		else:
			cube(q,Vector3((1.21 if screen else .95)-.082*(j%6),.095,.22 if screen else .15),BROWN if j%2 else WOOD,spin,"plank")
