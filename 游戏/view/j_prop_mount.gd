extends RefCounted
## Chestnut saddle horse and working bay. Axes match the mounted IK rig, forward is -Z.
const Forge=preload("res://view/j_prop_mesh.gd")
const ID=Basis.IDENTITY
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const LEATHER=Color("492d20")
const RUSSET=Color("85513a")
const DARK=Color("281c19")
const HAIR=Color("241918")
const WAX=Color("c5a263")
const BLACK=Color("211a19")

static func prepare(lib):
	if lib.has("jp_body"):return
	Forge.materials(lib)
	var build=Forge.new()
	# Chest, withers, tucked waist and the higher, rounded croup.
	build.loft([[-.884,.004,.004,1.105],[-.854,.135,.168,1.132],[-.80,.235,.267,1.145],
		[-.702,.288,.323,1.156],[-.58,.324,.363,1.16],[-.436,.316,.366,1.126],
		[-.32,.312,.344,1.094],[-.14,.339,.335,1.076],[.042,.35,.32,1.072],
		[.196,.318,.301,1.11],[.312,.309,.309,1.144],[.423,.326,.338,1.166],
		[.535,.343,.365,1.168],[.654,.333,.345,1.16],[.749,.298,.294,1.162],
		[.831,.215,.224,1.171],[.896,.11,.139,1.18],[.924,.005,.005,1.19]],Color.WHITE,true,24,Vector2(5.,3.))
	lib.jp_body=build.mesh(lib.jp_fur)
	build.loft([[1.08,.187,.146,-.638],[1.18,.255,.229,-.691],[1.293,.269,.31,-.688],
		[1.416,.246,.322,-.711],[1.535,.204,.303,-.776],[1.645,.165,.255,-.838],
		[1.757,.136,.207,-.921],[1.851,.119,.173,-.992],[1.937,.117,.126,-1.057],
		[1.995,.09,.108,-1.104],[2.012,.007,.013,-1.122]],Color.WHITE,false,22,Vector2(3.,2.4))
	lib.jp_neck=build.mesh(lib.jp_fur)
	build.loft([[-1.594,.002,.002,1.553,Color("685452")],[-1.576,.085,.064,1.569,Color("78655e")],
		[-1.527,.128,.107,1.579,Color("90786d")],[-1.464,.128,.117,1.597,Color("aa9083")],
		[-1.406,.107,.113,1.642,Color("d1b8ab")],[-1.36,.119,.122,1.689],
		[-1.308,.138,.158,1.756],[-1.244,.15,.18,1.793],[-1.172,.159,.199,1.818],
		[-1.106,.157,.17,1.826],[-1.043,.112,.122,1.823],[-.992,.004,.004,1.813]],Color.WHITE,true,22,Vector2(2.,1.4))
	lib.jp_face=build.mesh(lib.jp_fur)
	# Hair follows the poll down along the convex side of the neck.
	build.loft([[1.42,.069,.12,-.445],[1.523,.088,.116,-.512],
		[1.648,.097,.127,-.614],[1.759,.099,.132,-.736],[1.894,.089,.147,-.89],
		[1.99,.081,.161,-1.027],[2.031,.105,.15,-1.122],[2.067,.035,.088,-1.137],
		[2.075,.013,.012,-1.139]],HAIR,false,12)
	lib.jp_mane=build.mesh(lib.jp_fur)
	build.loft([[.0,.038,.044,0.],[.048,.05,.058,.008],[.129,.033,.047,-.001],
		[.202,.012,.024,-.018],[.218,.001,.001,-.026]],Color.WHITE,false,14)
	lib.jp_ear=build.mesh(lib.jp_fur)
	for kind in ["jp_shoulder","jp_thigh","jp_ankle"]:
		var rows=[]
		match kind:
			"jp_shoulder":rows=[[-.66,.01,.02,0.],[-.52,.58,.61,.0],[-.29,.85,.85,.0],[-.11,.99,.99,0.],[.07,.96,.91,0.],[.27,.66,.64,0.],[.45,.46,.48,0.],[.56,.29,.22,0.],[.61,.01,.01,0.]]
			"jp_thigh":rows=[[-.65,.01,.01,0.],[-.58,.49,.62,0.],[-.416,.94,.92,0.],[-.23,1.,1.,0.],[.05,.884,.86,0.],[.22,.75,.74,0.],[.46,.57,.55,0.],[.57,.32,.32,0.],[.606,.02,.01,0.]]
			"jp_ankle":rows=[[-.59,.02,.02,0.],[-.5,.95,.98,0.],[-.35,.97,.9,0.],[.06,.73,.68,0.],[.324,.71,.67,0.],[.46,.84,.89,0.],[.561,.63,.67,0.],[.596,.02,.01,0.]]
		build.loft(rows,Color.WHITE,false,16)
		lib[kind]=build.mesh(lib.jp_fur)
	build.loft([[.001,.001,.001,.0],[.004,.086,.109,-.014],[.016,.084,.109,-.012],
		[.097,.064,.082,.008],[.119,.046,.069,.014],[.124,.004,.004,.012]],Color.WHITE,false,14)
	lib.jp_hoof=build.mesh(lib.jp_bronze)
	# Contoured blanket and stitched borders wrap across the withers and both flanks.
	for j in range(21):
		var v=j*.05
		for i in range(29):
			var u=i/28.
			var a=(u-.5)*3.95
			var pos=Vector3(.356*sin(a),1.091+.345*cos(a)+.046*absf(v*2.-1.),.045+(v-.5)*.78)
			var c=Color("30394b")
			if i in [0,28] or j in [0,20]:c=RUSSET
			elif i in [1,27] or j in [1,19]:c=WAX
			elif (i+j)%5==0 or (i-j+20)%5==0:c=Color("52505a")
			build.vert(pos,Vector3(sin(a),cos(a),.0),Vector2(5.*u,3.*v),c)
			if i<28 and j<20:build.patch(j*29+i,29,true)
	lib.jp_blanket=build.mesh(lib.jp_linen)
	# Saddle dish, with rolled pommel and a raised cantle.
	build.loft([[-.346,.178,.035,1.507],[-.312,.262,.104,1.482],[-.254,.274,.095,1.463],
		[-.169,.273,.069,1.433],[.02,.284,.066,1.417],[.171,.275,.078,1.438],
		[.241,.262,.123,1.496],[.298,.242,.133,1.516],[.339,.191,.078,1.512],
		[.35,.006,.006,1.51]],Color("73402a"),true,18)
	lib.jp_saddle=build.mesh(lib.jp_fur)

static func link(d,key:String,from:Vector3,to:Vector3,rx:float,rz:float,tint:Color):
	var y=(to-from).normalized()
	var z=X.cross(y).normalized()
	d.append(key,(from+to)*.5,Vector3(rx,from.distance_to(to),rz),tint,Basis(X,y,z))
static func draw(d,pos:Vector3,dir:Vector3,phase:float,speed:float,tint:Color,ridden:bool,work=false):
	prepare(d.library)
	var previous=d.xf
	d.origin(pos,-atan2(dir.x,-dir.z),.9 if work else 1.)
	var coat=Color("bd7853") if not work else Color("965c42")
	if tint!=Color("ccc6be"):coat=tint
	var close=ridden or not d.g or d.g.p.pos.distance_squared_to(pos)<850.
	var run=clampf(speed/5.,.0,1.)
	var breath=sin(d.g.s.time*2.+pos.x*.03)*.006 if d.g else .0
	var rise=.056*absf(cos(phase))*run+breath
	var upper=Y*rise
	var nod=.038*run*sin(phase*2.+.5)+breath
	var crown=upper+Y*nod
	d.append("jp_body",upper,Vector3.ONE,coat)
	d.append("jp_neck",upper,Vector3(1.,1.+nod*.41,1.),coat)
	d.append("jp_face",crown,Vector3.ONE,coat)
	d.append("jp_mane",upper,Vector3(1.,1.+nod*.47,1.),Color.WHITE)
	d.append("jp_blanket",upper,Vector3.ONE,Color.WHITE)
	if not work:d.append("jp_saddle",upper,Vector3.ONE,Color.WHITE)
	d.ball(crown+Vector3(0.,1.541,-1.53),Vector3(.23,.172,.185),Color("503e35"))
	# White blaze and bridled eyes.
	d.ball(crown+Vector3(0.,1.935,-1.27),Vector3(.062,.092,.030),Color("dfccad"),Basis(X,.68))
	for side in [-1.,1.]:
		d.append("jp_ear",crown+Vector3(.079*side,1.972,-1.112),Vector3.ONE,Color("5f3926"),Basis(Z,-side*.23))
		d.ball(crown+Vector3(.148*side,1.845,-1.258),Vector3(.069,.061,.089),LEATHER)
		d.orb(crown+Vector3(.167*side,1.85,-1.278),.045,BLACK)
		if close:d.orb(crown+Vector3(.184*side,1.863,-1.288),.011,Color("ddd4ce"))
		d.ball(crown+Vector3(.086*side,1.603,-1.56),Vector3(.046,.065,.046),BLACK)
		var bit=crown+Vector3(.131*side,1.572,-1.459)
		var buckle=crown+Vector3(.165*side,1.79,-1.213)
		d.beam(crown+Vector3(.101*side,2.026,-1.106),buckle,.039,LEATHER,"box",.017)
		d.beam(buckle,bit,.037,LEATHER,"box",.018)
		d.beam(bit,crown+Vector3(.032*side,1.756,-1.415),.031,LEATHER,"box",.018)
		d.append("hoop",bit,Vector3(.102,.068,.102),WAX,Basis(Z,PI*.5))
		d.orb(buckle,.053,WAX)
		var loop_end=upper+Vector3(.145*side,1.586,-.584) if ridden else upper+Vector3(.315*side,1.338,-.236)
		var last=bit
		for k in range(1,6):
			var u=float(k)/5.
			var cur=bit.lerp(loop_end,u)+Vector3(.078*side,-.181,.0)*sin(u*PI)
			d.beam(last,cur,.016,LEATHER)
			last=cur
		if not work:
			var flank=upper+Vector3(.387*side,1.13,-.08)
			d.ball(flank+Vector3(-.055*side,.122,.112),Vector3(.097,.385,.506),RUSSET)
			for z in [-.252,.281]:
				d.beam(upper+Vector3(.262*side,1.438,z),upper+Vector3(.36*side,.904,z),.054,LEATHER,"box",.025)
				d.orb(upper+Vector3(.334*side,1.196,z),.035,WAX)
			d.beam(flank+Y*.104,flank-Y*.155,.055,LEATHER,"box",.032)
			d.append("hoop",flank-Y*.196,Vector3(.159,.101,.196),WAX,Basis(X,PI*.5))
			d.cube(flank-Y*.28,Vector3(.155,.033,.068),WAX)
		else:
			d.beam(upper+Vector3(.28*side,1.365,-.406),upper+Vector3(.314*side,.972,-.441),.112,LEATHER,"box",.047)
			d.beam(upper+Vector3(.302*side,1.16,-.44),upper+Vector3(.126*side,1.168,-.906),.072,LEATHER,"box",.03)
			d.orb(upper+Vector3(.34*side,1.153,-.442),.074,WAX)
		# Diagonal pairs plant on alternating half-cycles. The fetlock crosses forward of
		# the hoof before contact. The rear hock folds backward while the stifle advances.
		for front in [-1.,1.]:
			var a=phase+(PI if side*front<0. else .0)
			var lift=maxf(0.,sin(a))*run
			var cx=side*.178
			var heel_z=.578*front-.362*cos(a)*run
			var hoof=Vector3(cx,.009+.272*lift,heel_z)
			var ankle=hoof+Vector3(0.,.169,.047+.041*lift)
			var hip=upper+Vector3(cx,1.141,.545*front)
			var knee=Vector3(cx,.54+.156*lift,front*.56-.151*cos(a)*run+(.095 if front>0. else -.042))
			var joint=Vector3(cx,.754+.067*lift,front*.504-.073*cos(a)*run-.138*lift)
			if front>0.:joint.z-=.081
			else:joint.z+=.042
			link(d,"jp_shoulder",hip+Y*.084,joint,.149 if front<0. else .173,.212 if front<0. else .234,coat)
			link(d,"jp_thigh",joint,knee,.096,.105,coat.darkened(.214))
			d.ball(knee,Vector3(.127,.158,.144),Color("503528"))
			link(d,"jp_ankle",knee,ankle,.067,.073,Color("3b2923"))
			d.ball(ankle,Vector3(.114,.139,.146),DARK)
			d.append("jp_hoof",hoof,Vector3.ONE,Color("574b41"),Basis(X,.33*lift))
	d.beam(crown+Vector3(.038,1.747,-1.421),crown+Vector3(-.038,1.747,-1.421),.037,RUSSET)
	if close:
		for i in range(13):
			var u=i/12.
			var hair_top=Vector3(-.013,1.53+u*.482,-.407-.58*u-.135*u*u)+upper+Y*nod*u
			var hair_tip=hair_top+Vector3(.128,-.119-.046*sin(i*1.44),-.116+.04*sin(i*3.41))
			d.beam(hair_top,hair_tip,.079,Color("352520") if i%3 else HAIR,"taper",.041)
	# Trailing hair responds to speed, not frame count.
	var sway=sin(phase+pos.z)*.059*run+breath*5.
	for j in range(5 if close else 1):
		var curl=(j-2.)*.023 if close else 0.
		var tail=upper+Vector3(curl,1.342,.794)
		for i in range(1,6):
			var u=i/5.
			var end=upper+Vector3(curl+sway*u+.014*sin(u*10.+j),1.337-u*(1.02-absf(curl)+.045*sin(j))+.131*run*u,.826+.175*sin(u*2.)+(.396*run+.1)*u+curl)
			d.beam(tail,end,(.081 if close else .14)*(1.2-u*.61),HAIR if j%2==0 else DARK,"taper")
			tail=end
	d.xf=previous
