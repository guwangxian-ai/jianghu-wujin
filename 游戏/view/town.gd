extends "res://view/ink.gd"
## 临川府 · 木构街坊、行宫、拱桥、寺塔与酒楼。复用通行与碰撞块的尺寸。
var plan
var water_material
var water
func _init(bank=null,bake=true):
	super(bank,bake)
func build(land,font):
	plan=land
	preload("res://view/j_arch_mesh.gd").install(library)
	preload("res://view/j_prop_harbour.gd").new().install(library)
	begin()
	terrain()
	for b in plan.blocks:
		if b.key in plan.mutable or b.kind=="hidden":continue
		draw_block(b)
	wine_hall()
	drill_gate()
	for a in plan.decorations:prop(a)
	for pair in plan.markers:beam(pair[0],pair[1],.037,BRASS,"timber",.073)
	for a in plan.signs:
		var label=Label3D.new()
		label.text=a[0]
		label.font=font
		label.font_size=74
		label.pixel_size=.0062
		label.outline_size=2
		label.outline_modulate=GRAPH
		label.modulate=Color("ffe4a5")
		label.position=a[1]
		label.rotation.y=a[2]
		label.shaded=false
		add_child(label)
		var rot=Basis(UP,a[2])
		var width=maxf(1.9,float(a[0].length())*.38+.45)
		cube(a[1]+rot*Vector3.FORWARD*.06,Vector3(width,.716,.094),GRAPH,rot,"plank")
		for i in [1,-1]:
			cube(a[1]+rot*Vector3.FORWARD*.012+UP*.325*i,Vector3(width,.036,.022),GOLD,rot)
			cube(a[1]+rot*Vector3(i*width*.5,0.,-.043),Vector3(.066,.744,.094),BRASS,rot)
			for s in [-1.,1.]:
				cube(a[1]+rot*Vector3(i*(width*.5-.082),s*.252,-.017),Vector3(.134,.121,.033),GILT,rot)
	for pt in [Vector3(42,0,-38),Vector3(48,0,-42),Vector3(110,0,-41),Vector3(79,0,-16)]:
		box(pt.x,.009,pt.z,1.64,.012,.062,PALE)
	flush()
func wine_hall():
	# Leave both doors, the stairs and the breakable loft clear for the fight.
	box(28.,.006,-32.1,10.91,.024,7.48,Color("cdad8c"),ID,"plank")
	for j in range(5):
		var z=-28.56-j*1.74
		timber(28,3.697,z,10.79,.16,.17,CEDAR)
		timber(28,3.625,z,10.79,.064,.113,UMBER)
		for u in [-1.,1.]:
			timber(28.+u*4.61,3.62,z,.29,.222,.185,AZURE)
			for s in [-1.,1.]:
				timber(28.+u*4.61+s*.126,3.62,z,.039,.241,.194,BRASS)
			beam(Vector3(28.+u*5.29,3.07,z),Vector3(28.+u*4.43,3.657,z),.124,BEAM,"timber",.18)
	for j in range(10):timber(23.49+j,3.769,-32.1,.086,.11,7.32,UMBER)
	for side in [-1.,1.]:
		var x=28.+side*5.246
		box(x,.58,-32.1,.135,1.14,7.34,Color("9a6b45"),ID,"plank")
		timber(x,1.14,-32.1,.194,.096,7.34,CEDAR)
		for j in range(3):
			var z=-29.8-j*2.3
			origin(Vector3(x,0.,z),-side*PI*.5)
			window(0.,2.213,.018,2.061,1.811,PAPER,BEAM,true)
			timber(0.,3.145,.09,2.214,.126,.184,AZURE)
			reset()
		var wx=28.+side*3.89
		window(wx,1.96,-35.639,2.4,1.77,PAPER,BEAM,true)
		box(wx,.56,-35.64,2.81,1.12,.097,CEDAR,ID,"plank")
		timber(wx,1.04,-35.515,2.65,.111,.279,UMBER)
		timber(wx,2.99,-35.536,2.69,.197,.222,CINNABAR)
		timber(wx,3.1,-35.5,2.8,.054,.247,CEDAR)
		for dx in [-.84,0.,.84]:
			timber(wx+dx,.52,-35.568,.48,.48,.076,BEAM,Basis(Vector3.BACK,PI*.25))
			timber(wx+dx,.52,-35.521,.35,.35,.026,BRASS,Basis(Vector3.BACK,PI*.25))
			timber(wx+dx,.52,-35.505,.31,.31,.027,UMBER,Basis(Vector3.BACK,PI*.25))
		var frame_x=28.+side*2.28
		timber(frame_x,1.68,-35.79,.25,3.36,.362,UMBER)
		timber(frame_x,3.06,-35.759,.33,.087,.41,GILT)
		timber(frame_x,3.17,-35.759,.391,.135,.438,CEDAR)
		box(frame_x,.324,-35.759,.317,.54,.406,GRAPH)
	# Sealed wine beside the right-hand till. Offset from the movable benches.
	origin(Vector3(33.03,0.,-34.),-PI*.5)
	for i in range(4):
		var y=.21+.622*i
		timber(0.,y,0.,2.55,.096,.411,CEDAR)
		for j in range(5):
			var x=(j-2)*.469
			wine_jar(Vector3(x,y+.045,.01),.35 if (j+i)%3 else .283,i+j)
	for i in [-1.,1.]:
		timber(i*1.219,1.249,0.,.103,2.5,.415,BEAM)
		lamp_at(i*.915,2.917,.196,.302,true)
		timber(i*.915,3.207,.098,.082,.083,.345,BEAM)
	timber(0.,2.493,0.,2.68,.112,.484,BEAM)
	reset()

func wine_jar(p,s,i):
	var v=s/.434
	var q=p+UP*.218*v
	append("jp_jar",q,Vector3.ONE*v,Color.WHITE)
	cyl(q+UP*.23*v,.292*v,.103*v,WINE,ID,"taper")
	cyl(q+UP*.277*v,.231*v,.039*v,RED)
	cyl(q+UP*.222*v,.267*v,.022*v,BRASS)
	cube(q+Vector3(0.,.004,.216)*v,Vector3(.181,.181,.014)*v,CINNABAR if i%4 else WINE,Basis(Vector3.BACK,PI*.25))
	cube(q+Vector3(0.,.004,.227)*v,Vector3(.063,.083,.015)*v,GILT)
func terrain():
	preload("res://view/j_earth.gd").build(self)
const CEDAR=Color("935638")
const BEAM=Color("70402c")
const UMBER=Color("593828")
const CINNABAR=Color("ac3922")
const GILT=Color("dfa650")
const WASH=Color("f6e6cb")
const IVORY=Color("ece1c9")
const AZURE=Color("2e5958")
const ASH=Color("847b69")
const SMOKE=Color("686360")
const CLAY=Color("4d5059")
const PAPER=Color("ffdda0")
const BRASS=Color("c18a47")
const CHINA=Color("a6ced4")
const VERMILION=Color("ed3922")
const STONE_RAIL=Color("dbc5a2")
const PALACE_TILE=Color("936737")

func apply_weather(wet:float,snow:float,day:float):
	if not library.has("j_tile_material"):return
	library.j_tile_material.set_shader_parameter("wet",wet)
	library.j_tile_material.set_shader_parameter("snow",snow)
	library.j_lamp_material.set_shader_parameter("day",day)
	library.j_paper_material.set_shader_parameter("day",day)

func timber(x,y,z,w,h,d,tint=BEAM,basis=ID):
	box(x,y,z,w,h,d,tint,basis,"timber")

func lamp_at(x,y,z,s=.42,orange=false):
	append("j_lamp",Vector3(x,y,z),Vector3(s,s*1.37,s),Color("ff8631") if orange else VERMILION)

func bracket(x,y,z,s,col):
	# A crossed cantilever and the small intersecting blocks below each eave.
	timber(x,y-.101*s,z,.64*s,.116*s,.29*s,col)
	timber(x,y-.18*s,z+.034*s,.4*s,.085*s,.186*s,col)
	timber(x,y-.26*s,z,.18*s,.105*s,.214*s,BRASS)
	timber(x,y-.079*s,z+.117*s,.165*s,.192*s,.29*s,AZURE)
	timber(x,y-.01*s,z+.08*s,.81*s,.077*s,.34*s,col)
	beam(Vector3(x,y-.41*s,z-.05*s),Vector3(x,y-.07*s,z+.29*s),s*.099,col,"timber")

func window(x,y,z,w,h,tint,trim,ornate=false):
	box(x,y,z,w,h,.079,tint,ID,"j_paper")
	for signx in [-1.,1.]:
		timber(x+w*.489*signx,y,z+.042,.079,h+.04,.07,trim)
		timber(x,y+signx*h*.49,z+.045,w+.095,.085,.118,trim)
	if ornate:
		timber(x,y,z+.061,.062,h,.056,trim)
		for sy in [-1.,1.]:
			timber(x,y+sy*h*.337,z+.063,w,.041,.044,trim)
			timber(x+sy*w*.338,y,z+.068,.04,h,.056,trim)

func doors(x,z,w,h,palace):
	var col=CINNABAR if palace else CEDAR
	for s in [-1.,1.]:
		var mid=x+.25*w*s
		box(mid,h*.5+.11,z,w*.494,h,.099,col,ID,"plank")
		for level in [.23,h+.02,h*.43]:timber(mid,level,z+.071,w*.48,.095,.054,UMBER)
		timber(x+s*w*.51,h*.5+.11,z,.104,h+.17,.23,BEAM)
		timber(x+s*.053,h*.5+.11,z+.092,.069,h,.041,UMBER)
		var knob=Vector3(x+s*.155,1.09,z+.14)
		cube(knob,Vector3(.128,.128,.04),BRASS,Basis(Vector3.BACK,PI*.25))
		append("hoop",knob-Vector3(0,.072,-.038),Vector3.ONE*.132,GILT,Basis(Vector3.RIGHT,PI*.5))
	box(x,.075,z+.028,w+.59,.158,.37,STONE_RAIL,ID,"masonry")
	timber(x,h+.16,z+.044,w+.62,.123,.31,BEAM)

func facade(w,h,hue,accent,wall,front,remote,official,block_id):
	var floors=clampi(floori(h/2.38),1,4)
	if h>=3.78 and w>4. and (front or h>=4.35):floors=maxi(floors,2)
	var bottom=clampf(h/floors+.46,2.26,h-.95) if floors>1 else h
	var tier=(h-bottom)/maxi(1,floors-1)
	var bays=clampi(roundi(w/2.5),1,7)
	if front and bays>1 and bays%2==0:bays+=1
	if front and w>4.6:bays=maxi(bays,3)
	var span=w/bays
	var lobby=front or (not remote and w>=6.2)
	var inset=.041
	var deck=lobby and h>=3.74 and w>=4.7 and not remote
	var tea=front and not official and not remote and block_id%3==0
	if front:
		box(0.,h*.46,.008,w-.11,h*.92,.052,wall,ID,"plank")
	for level in range(floors):
		var y=0. if level==0 else bottom+(level-1)*tier
		var size=bottom if level==0 else tier
		var hh=(size-.46) if level>0 else minf(size*.52,1.42)
		var wy=y+(size*.58 if level==0 else size*.44)
		hh=maxf(.55,hh)
		if level>0 or not remote:
			timber(0.,y+size-.17,.064,w+.123,.172,.153,hue)
			if (lobby or level>0) and not remote:
				timber(0.,y+size-.292,.088,w+.136,.067,.155,accent)
		for i in range(bays):
			var px=span*(i+.5)-w*.5
			var wide=minf(span*.78,2.03)
			if level==0 and front and i==floori(bays/2.):
				if remote:
					box(px,1.16,.078,wide,2.24,.109,hue,ID,"plank")
					timber(px,1.16,.133,.064,2.24,.041,UMBER)
					timber(px,2.3,.092,wide+.23,.115,.14,BEAM)
				else:doors(px,.079,wide,minf(bottom-.5,2.42),official)
			elif front or level>0 or not remote:
				var glass=Color("ffeac0") if (block_id+i+level)%4 else Color("8d8b7d")
				if front and level==0:glass=PAPER
				if remote:
					box(px,wy,.052,wide,hh,.085,glass,ID,"j_paper")
				else:
					window(px,wy,.09,wide,hh,glass,hue,lobby and span>1.84)
					if level==0:
						timber(px,wy-hh*.5-.03,.14,wide+.19,.119,.258,hue)
						if tea:
							var yaw=Basis(Vector3.RIGHT,.34)
							box(px,wy+hh*.5,.38,wide+.13,.069,.73,Color("daba86"),yaw,"plank")
							timber(px,wy+hh*.5-.14,.72,wide+.17,.075,.066,UMBER)
		if deck and level>0:
			timber(0.,y,.155,w+.17,.15,.51,hue)
			timber(0.,y-.09,.315,w+.221,.056,.24,accent)
			timber(0.,y+.48,.407,w+.079,.07,.085,hue)
			timber(0.,y+.229,.405,w+.062,.041,.061,hue)
			var rails=ceili(w/.42)
			for i in range(rails+1):
				var u=w*i/rails-w*.5
				timber(u,y+.26,.407,.049,.48,.057,hue)
			for i in range(bays):
				timber(span*(i+.5)-w*.5,y+.306,.43,.189,.19,.038,accent,Basis(Vector3.BACK,PI*.25))
	for i in range(bays+1):
		var xx=-.5*w+span*i
		if front or not remote:
			timber(xx,h*.5,.091,.146,h,.148,hue)
			if not remote:
				box(xx,.216,.115,.212,.41,.17,ASH,ID,"masonry")
				if lobby:
					bracket(xx,h-.18,.127,.83,hue)
					if i in [0,bays]:
						var qx=xx+(.295 if i==0 else -.295)
						timber(qx,bottom-.286,.232,.1,.099,.49,BEAM)
						lamp_at(qx,bottom-.723,.439,.342 if not official else .414)
	if remote and front and w>5.:
		for s in [-1.,1.]:lamp_at(s*(w*.5-.37),bottom-.61,.24,.34)

func dwelling(b):
	var x=b.pos.x
	var h=b.h-b.lo
	var z=b.pos.z
	var w=b.w
	var d=b.d
	if b.key.begins_with("j_tower_"):
		gatehouse(b)
		return
	var remote=b.key.begins_with("j_")
	var palace=x>127. and x<177. and z< -56. and z> -102.
	var hue=CINNABAR if palace else [UMBER,BEAM,CEDAR,Color("533728")][b.id%4]
	var stripe=GILT if palace else [AZURE,BRASS,BEAM][b.id%3]
	var wash=[WASH,IVORY,Color("e8e3ce"),Color("e7d5c0")][b.id%4]
	var side_color=CINNABAR if palace else wash
	cube(b.pos,Vector3(w,h,d),side_color,ID,"plank" if palace else "lime")
	box(x,b.lo+.303,z,w+.062,.612,d+.068,Color("988e7f"),ID,"masonry")
	box(x,b.lo+.596,z,w+.087,.07,d+.098,ASH)
	var faces_south=z< -40. or z> -20.
	for j in range(4):
		var axis=Basis(UP,PI*.5*j)
		var depth=d if j%2==0 else w
		var span=w if j%2==0 else d
		origin(Vector3(x,b.lo,z)+axis*Vector3(0,0,.5*depth),PI*.5*j)
		if j%2==0:
			facade(span,h,hue,stripe,hue.darkened(.23),j==(0 if faces_south else 2),remote,palace,b.id+j)
		elif span>=4. and not remote:
			var a=mini(3,floori(span/3.))
			# Tall blank plaster spans at the gable retain a wall-run line.
			for i in range(a):
				var u=(i+.5)*span/a-span*.5
				var yy=h*.55
				window(u,yy,.043,1.198,1.203,PAPER,hue)
				for side in [-1.,1.]:
					timber(u+side*.753,yy,.14,.26,1.263,.089,hue,Basis(UP,-.27*side))
					for edge in [-1.,1.]:
						timber(u+side*.758,yy+edge*.478,.182,.266,.071,.067,UMBER,Basis(UP,-.27*side))
				timber(u,yy+.706,.112,1.96,.095,.481,hue,Basis(Vector3.RIGHT,.22))
				timber(u,yy-.63,.095,1.753,.115,.324,hue)
				for side in [-1.,1.]:
					timber(u+side*.528,yy-.749,.054,.167,.158,.145,UMBER)
			for s in [-1.,1.]:timber((span*.5-.058)*s,h*.5,.032,.16,h,.108,hue)
			timber(0.,h-.152,.057,span,.174,.197,hue)
			timber(0.,h-.27,.053,span,.063,.166,stripe)
			if h>=3.41:
				for s in [-1.,1.]:
					bracket(s*(span*.5-.23),h-.249,.092,.913,hue)
					timber(s*(span*.5-.41),h-.68,.284,.107,.097,.637,BEAM)
					lamp_at(s*(span*.5-.41),h-1.142,.506,.393)
			if h>=5.15:
				timber(0.,h*.55-1.,.076,span,.141,.136,BEAM)
		reset()
	if not remote:
		timber(x,b.h-.052,z,w+.256,.119,d+.257,hue)
		for signx in [-1.,1.]:
			# Overlapping curved courses at the two gable ends.
			for dirz in [-1.,1.]:
				var off=Vector3(x+w*.5*signx,b.h,z)
				var high=.735 if b.h<3. else 1.04
				beam(off+UP*high,off+Vector3(0,.02,d*.5*dirz),.155,hue,"timber")

func gatehouse(b):
	var h=b.h-b.lo
	cube(b.pos,Vector3(b.w,h,b.d),CINNABAR,ID,"plank")
	for side in range(4):
		var r=side*PI*.5
		var w=b.w if side%2==0 else b.d
		var d=b.d if side%2==0 else b.w
		var n=roundi(w/2.1)
		var step=w/n
		origin(Vector3(b.pos.x,b.lo,b.pos.z)+Basis(UP,r)*Vector3.BACK*(d*.5),r)
		timber(0.,h-.039,.127,w+.52,.312,.616,BEAM)
		timber(0.,h-.205,.073,w+.278,.082,.191,AZURE)
		timber(0.,.208,.056,w+.061,.412,.162,UMBER)
		timber(0.,.966,.171,w+.07,.094,.344,BRASS)
		timber(0.,.177,.401,w+.23,.134,.134,CEDAR)
		timber(0.,.736,.401,w+.23,.108,.139,CINNABAR)
		for i in range(n+1):
			var u=step*i-w*.5
			cyl(Vector3(u,h*.494,.214),.273,h+.061,CINNABAR)
			cyl(Vector3(u,.199,.214),.312,.391,SMOKE)
			bracket(u,h-.211,.195,.98,CINNABAR)
			if i==n:continue
			for j in range(4):timber(u+step*(j+.5)*.25,.454,.401,.065,.563,.064,CINNABAR)
			box(u+.5*step,1.975,.063,step-.33,1.682,.142,PAPER,ID,"j_paper")
			if i==0 or i==n-1:lamp_at(u+step*.5,h-.597,.484,.398)
		reset()

func building_roof(b):
	var x=b.pos.x
	var z=b.pos.z
	var palace=x>127. and x<178. and z< -56. and z> -102.
	var tile=PALACE_TILE if palace else [Color("515866"),CLAY,Color("45474b"),Color("49545b")][b.id%4]
	var outer=b.key.begins_with("j_")
	if b.key=="j_high":
		append("j_hip",Vector3(x,b.h,z),Vector3(b.w,b.rise,b.d),CLAY)
		timber(x,b.h-.209,z,b.w-1.272,.295,b.d-1.281,UMBER)
		return
	roof(x,b.h,z,b.w,b.d,b.rise,tile,false,outer)
	if outer:return
	if b.kind!="roof" or b.key in ["temple","inn_roof","school","archive","cell","clinic","receiver"] or b.d<3.6:
		var col=CINNABAR if palace or b.key=="temple" else BEAM
		# Visible through open doors and covered bridges.
		for s in [-1.,1.]:
			timber(x,b.h-.153,z+s*(b.d*.5-.21),b.w-.088,.189,.285,col)
			timber(x,b.h-.254,z+s*(b.d*.5-.21),b.w-.069,.059,.069,BRASS)
			for j in range(roundi(b.w/.37)):
				var q=x-b.w*.5+.178+j*.37
				timber(q,b.h-.128,z+s*(b.d*.5-.213),.087,.107,.508,col)
		box(x,b.h-.115,z,b.w-.371,.12,b.d-.367,BEAM,ID,"plank")
	if b.key in ["inn_roof","school","clinic","temple","archive","receiver","cell"]:
		interior(b)
	elif b.key.is_empty() and is_equal_approx(b.w,13.9) and is_equal_approx(b.d,10.):
		trade_inn(b)
	if b.key in ["north_shop_roof","wine_roof","guild_roof","training_b_roof"]:
		timber(x,b.h-.125,z-b.d*.5-.02,b.w*.58,.082,.089,BRASS)

func trade_inn(b):
	# Five road inns sit on different elevations. Attach every detail relative
	# to the interior floor, keeping the open front and the middle aisle clear.
	origin(Vector3(b.pos.x,b.h-5.,b.pos.z))
	box(0.,.027,0.,12.,.072,8.,Color("cc9963"),ID,"plank")
	box(0.,.017,4.,12.,.088,.268,ASH,ID,"masonry")
	box(0.,4.835,0.,12.76,.22,8.535,BEAM,ID,"plank")
	for i in range(7):timber((i-3)*1.926,4.652,0.,.171,.231,8.786,BEAM)
	timber(0.,4.515,4.,12.56,.225,.433,UMBER)
	timber(0.,4.277,4.,12.16,.277,.327,AZURE)
	timber(0.,4.169,4.,12.17,.084,.378,BRASS)
	for i in [-2,-1,0,1,2]:
		var u=i*2.245
		timber(u,4.155,4.121,.421,.172,.581,UMBER)
		timber(u,3.997,4.121,.238,.164,.43,BEAM)
		window(u,2.723,-3.751,1.908,1.538,PAPER,BEAM,true)
		timber(u,1.83,-3.701,2.21,.162,.382,BEAM)
		box(u,1.,-3.747,2.24,1.681,.163,CEDAR,ID,"plank")
	for s in [-1.,1.]:
		timber(3.91*s,3.273,3.981,.237,1.87,.274,UMBER)
		bracket(3.91*s,4.189,4.158,1.31,BEAM)
		timber(5.742*s,2.433,0.,.186,4.824,7.884,CEDAR)
		for j in range(4):
			var z=-3.+j*2.
			box(5.611*s,2.256,z,.118,2.137,1.68,PAPER,ID,"j_paper")
			for y in [1.114,3.373]:timber(5.565*s,y,z,.193,.123,2.01,UMBER)
			if j%2==0:
				timber(5.317*s,4.018,z,.92,.097,.107,UMBER)
				lamp_at(5.111*s,3.523,z,.395)
		for i in range(4):
			var x=s*(.72+i*1.439)
			timber(x,4.24,4.178,.114,.383,.617,BEAM)
		timber(s*3.,1.193,-3.2,3.041,.101,.416,CEDAR)
		for i in range(6):
			wine_jar(Vector3(s*3.+(i-2.5)*.472,1.245,-3.203),.343,i)
		for q in [-1.,1.]:
			timber(s*3.+q*1.307,.607,-3.2,.153,1.192,.24,BEAM)
	reset()

func interior(b):
	var x=b.pos.x
	var z=b.pos.z
	var w=b.w-1.
	var d=b.d-1.
	var h=b.h
	var shrine=b.key=="temple"
	var palace=b.key=="archive"
	var col=CINNABAR if palace or shrine else BEAM
	if b.key!="inn_roof":box(x,.006,z,w,.025,d,Color("ae8b68"),ID,"plank")
	for s in [-1.,1.]:
		var ax=x+s*(w*.5-.18)
		timber(ax,h-.31,z,.263,.207,d+.08,col)
		timber(ax,.54,z,.171,1.,d-.1,col)
		timber(ax,1.08,z,.242,.084,d-.03,CEDAR)
		for j in range(4):
			var az=z-d*.46+d*.92*j/3.
			cyl(Vector3(ax,h*.493,az),.207,h*.991,col)
			cyl(Vector3(ax,.197,az),.28,.396,SMOKE)
			bracket(ax,h-.27,az,.92,col)
			if j==0 or j==3:
				timber(ax,h-.207,az,.216,.135,1.16,col)
		if b.key!="cell":
			var fz=z+d*.5
			var bx=x+s*(w*.5-.37)
			timber(bx,h*.5,fz,.246,h,.227,col)
			bracket(bx,h-.19,fz,1.15,col)
			timber(bx,.245,fz,.361,.484,.362,SMOKE)
			if b.key in ["inn_roof","school","archive","temple"]:
				box(bx,h-.982,fz+.217,.48,1.34,.056,CINNABAR,ID,"plank")
				for k in range(3):
					box(bx,h-.69-k*.31,fz+.257,.16,.16,.021,BRASS,Basis(Vector3.BACK,PI*.25))
	if b.key=="inn_roof":return
	for i in range(2,ceili(w-1.),2):timber(x-w*.5+i,h-.245,z,.153,.18,d+.075,col)
	timber(x,h-.361,z+d*.5,w,.165,.231,col)
	if b.key=="cell":
		for j in range(5):
			timber(x+(j-2)*w*.19,1.73,z-d*.47,.21,3.47,.272,UMBER)
		return
	if b.key=="school":
		for s in [-1.,1.]:
			timber(x+s*4.6,1.22,z-d*.449,2.12,.16,.26,BEAM)
			for k in range(7):
				var u=x+s*4.6+(k-3)*.267
				cyl(Vector3(u,1.04,z-d*.449),.066,2.,CEDAR)
				cyl(Vector3(u,2.2,z-d*.449),.125,.421,STONE,ID,"cone")
	elif shrine:
		for s in [-1.,1.]:
			var bx=x+s*3.87
			timber(bx,.409,z-d*.337,3.44,.83,1.07,CINNABAR)
			timber(bx,.861,z-d*.337,3.69,.142,1.21,GILT)
			for j in range(3):
				var u=bx+(j-1)*.92
				cyl(Vector3(u,1.02,z-d*.337),.193,.203,BRASS)
				cyl(Vector3(u,1.27,z-d*.337),.074,.34,CINNABAR)
				orb(Vector3(u,1.47,z-d*.337),.082,HONEY,"bead")
	if b.key in ["archive","clinic","receiver"]:
		# Shelves have alternating groups of folded scrolls, silk-wrapped
		# book boxes, herb drawers or sealed grain jars.
		for side in [-1.,1.]:
			var sx=x+w*.26*side
			var zz=z-d*.5+.337
			var width=w*.381
			var high=3.26 if palace else 2.53
			timber(sx,high*.5,zz,width,high,.277,UMBER)
			for j in range(6):
				var yy=.12+j*high/6.
				timber(sx,yy,zz+.072,width+.026,.083,.486,CEDAR)
				for i in range(ceili(width/.53)):
					var px=sx-width*.45+i*.48
					var col_a=[WINE,INDIGO,PALE,AZURE][(i+3*j)%4]
					if palace:
						box(px,yy+.143,zz+.175,.41,.207,.272,col_a,ID,"plank")
						box(px-.101,yy+.143,zz+.315,.111,.119,.018,WASH)
					elif b.key=="receiver":
						ball(Vector3(px,yy+.208,zz+.192),Vector3(.253,.31,.254),col_a)
						cyl(Vector3(px,yy+.368,zz+.192),.162,.051,CEDAR)
					else:
						timber(px,yy+.222,zz+.196,.437,.31,.27,Color("8c5634"))
						box(px,yy+.222,zz+.332,.105,.078,.03,GILT)
			for j in range(3):timber(sx+(j-1)*width*.497,high*.5,zz+.184,.103,high,.255,CEDAR)

func embankment(b):
	var p=b.pos
	var sz=Vector3(b.w,b.h-b.lo,b.d)
	var wood=b.kind=="wood"
	var crossing=b.key.begins_with("stone")
	var col=Color("b7936f") if wood else STONE_RAIL
	if crossing:
		box(p.x,b.h-.057,p.z,b.w,.114,b.d,IVORY,ID,"cobble")
		# Segmental stone arch, flattened to leave the existing wagon path level.
		var spans=2 if b.w>19. else 1
		var d=b.w/spans
		for s in range(spans):
			var center=p.x-b.w*.5+d*(s+.5)
			for j in range(21):
				var theta=(j-10.)/10.5
				var x=center+theta*d*.5
				var bottom=.15+pow(abs(theta),3.)*1.46
				box(x,b.h-bottom*.5-.103,p.z,d/21.-.011,bottom,b.d,Color("b8ac97"),ID,"masonry")
				var height=.164+pow(abs(theta),3.)*.86
				var lean=atan(-5.16*theta*abs(theta)/d)
				for side in [-1.,1.]:
					box(x,b.h-height,p.z+side*b.d*.5,d/21.-.009,.22,.172,IVORY,Basis(Vector3.BACK,lean),"masonry")
		for signx in [-1.,1.]:
			box(p.x+signx*(b.w*.5-.407),b.h-.785,p.z,.824,1.53,b.d+.41,STONE,ID,"masonry")
		return
	cube(p,sz,col,ID,"plank" if wood else "masonry")
	if b.w<2.9:return
	for side in [-1.,1.]:
		var zz=p.z+side*(b.d*.5-.076)
		box(p.x,b.h-.152,zz,b.w,.267,.152,BEAM if wood else ASH,ID,"timber" if wood else "masonry")
		for j in range(ceili(b.w/2.8)+1):
			var u=float(j)/ceili(b.w/2.8)-.5
			var xx=p.x+u*(b.w-.435)
			if wood:
				cyl(Vector3(xx,b.h-.65,zz),.224,1.35,BEAM)
				cyl(Vector3(xx,b.h-.25,zz),.244,.104,ASH)
				if b.key in ["quay","fish_deck","fire_deck","east_deck"]:
					cyl(Vector3(xx,b.h+.225,zz),.187,.492,CEDAR)
					for h in [.27,.309,.35]:cyl(Vector3(xx,b.h+h,zz),.223,.03,PALE)
			elif b.lo<=.11:box(xx,b.h-1.,zz,.69,1.95,.68,ASH,ID,"masonry")
	if b.key in ["quay","east_deck","fire_deck","fish_deck"]:
		for signx in [-1.,1.]:
			var xx=p.x+signx*(b.w*.5-.302)
			timber(xx,b.h-.13,p.z,.376,.303,b.d,CEDAR)
			for j in range(2):
				append("hoop",Vector3(xx,b.h+.056+j*.075,p.z+b.d*.379),Vector3.ONE*.493,PALE)

func stone_rail(b):
	var z=b.pos.z
	var n=ceili(b.w/1.62)
	var span=b.w/n
	for i in range(n+1):
		var x=b.pos.x-b.w*.5+i*span
		var h=b.h+.092*sin(PI*i/n)
		box(x,h*.52,z,.214,h*1.04,.266,IVORY,ID,"masonry")
		box(x,h+.055,z,.253,.084,.334,STONE_RAIL)
		cyl(Vector3(x,h+.156,z),.173,.145,IVORY,ID,"cap")
		orb(Vector3(x,h+.194,z),.159,STONE_RAIL)
		if i==n:continue
		var mid=x+span*.5
		box(mid,h*.489,z,span-.183,h*.613,.162,STONE_RAIL,ID,"masonry")
		for height in [.087,h*.81]:box(mid,height,z,span,.096,.213,IVORY)
		for dirz in [-1.,1.]:
			box(mid,h*.457,z+.083*dirz,.167,.167,.027,IVORY,Basis(Vector3.BACK,PI*.25))
			for dirx in [-1.,1.]:
				box(mid+dirx*.262,h*.45,z+.089*dirz,.247,.053,.019,IVORY,Basis(Vector3.BACK,dirx*.23))

func enclosure(b):
	var p=b.pos
	var x=p.x
	var z=p.z
	var w=b.w
	var d=b.d
	var h=b.h
	var ht=b.h-b.lo
	var palace=x>=128. and x<=175. and z<=-58. and z>=-101.
	var military=b.kind=="parapet" or x>=123. and z>=-36. and z<33.
	var col=CINNABAR if palace else BEAM
	if b.kind=="post":
		cyl(p,w,ht,col,ID,"post")
		cyl(Vector3(x,b.lo+.2,z),w*1.3,.47,ASH,ID,"post")
		timber(x,h-.14,z,w*1.6,.26,d*1.68,col)
		cyl(Vector3(x,h-.39,z),w*1.11,.062,BRASS)
		return
	if b.kind=="gate":
		if is_equal_approx(minf(w,d),4.45) and maxf(w,d)>=7.:
			gate_passage(b)
			return
		cube(p,Vector3(w,ht,d),col,ID,"timber")
		for h1 in [b.lo+.09,h-.09]:
			timber(x,h1,z,w+.202,.134,d+.19,AZURE)
			timber(x,h1+.067,z,w+.24,.049,d+.27,BRASS)
		var count=ceili(maxf(w,d)/1.11)
		for i in range(count):
			var u=(i+.5)/count-.5
			if w>d:timber(x+w*u,h-.087,z,.227,.153,d+.412,BEAM)
			else:timber(x,h-.087,z+d*u,w+.412,.153,.214,BEAM)
		return
	var grey=Color("948878") if military else WASH
	if palace:grey=Color("bf4b33")
	cube(p,Vector3(w,ht,d),grey,ID,"plank" if palace else ("masonry" if military else "lime"))
	box(x,b.lo+.233,z,w+.052,.466,d+.047,ASH,ID,"masonry")
	box(x,b.lo+.465,z,w+.086,.084,d+.091,SMOKE)
	box(x,h-.093,z,w+.104,.195,d+.167,AZURE if palace else SMOKE,ID,"masonry")
	var length=maxf(w,d)
	var width=minf(w,d)
	var rot=Basis(UP,PI*.5) if d>w else ID
	if length>2.35 and ht>2.4:
		if b.kind=="parapet" and not palace:
			var count=ceili(length/1.826)
			var offset=(width*.5-.309)*(1. if ((d>w and x>90.) or (w>=d and z>0.)) else -1.) if width>1.8 else 0.
			if width>1.8:
				cube(Vector3(x,h+.005,z),Vector3(length-.04,.024,width-.078),STONE,rot,"cobble")
				cube(Vector3(x,h,z)+rot*Vector3.BACK*offset,Vector3(length,.38,.541),ASH,rot,"masonry")
			for j in range(count):
				var q=rot*Vector3(((j+.5)/count-.5)*length,0.,offset)
				var height=.804 if width>1.8 else .408
				cube(Vector3(x,h+height*.5,z)+q,Vector3(.93,height,minf(width,.518)+.067),grey,rot,"masonry")
				cube(Vector3(x,h+height,z)+q,Vector3(1.,.098,minf(width,.518)+.136),SMOKE,rot)
		elif b.key!="" or width>.355:
			append("j_outer",Vector3(x,h-.022,z),Vector3(length+.118,.208,width+.28),PALACE_TILE if palace else CLAY,rot)
			cube(Vector3(x,h-.188,z),Vector3(length+.057,.114,width+.132),col,rot,"timber")
	if b.key in ["training","practice"]:
		for j in range(1,int(w)-1,2):
			var base=Vector3(x-w*.5+j,1.28,z+d*.5+.03)
			for k in [-1.,1.]:beam(base+Vector3(0,.14*k,0),base+Vector3(.32,0,0),.044,BRASS,"timber")

func gate_passage(b):
	# Voussoirs around the original gate opening, with stone plinths set
	# outside the collision line and lanterns high above the carriage path.
	var w=maxf(b.w,b.d)
	var hw=w*.5
	var d=minf(b.w,b.d)
	origin(Vector3(b.pos.x,b.lo-5.15,b.pos.z),0. if b.w>b.d else PI*.5)
	box(0.,5.85,0.,w,1.4,d,SMOKE,ID,"masonry")
	for s in [-1.,1.]:
		var z=s*d*.5
		timber(0.,6.461,z,w+2.75,.216,.384,BEAM)
		timber(0.,6.302,z,w+2.55,.095,.239,BRASS)
		timber(0.,5.472,z,w-.31,.118,.151,ASH)
		for i in range(19):
			var t=(i-9.)/9.5
			var y=5.239-1.428*pow(absf(t),5.)
			var lean=atan(-14.28/w*pow(t,4.)*signf(t))
			var x=t*hw
			if s>0. and y<5.148:
				box(x,(y+5.15)*.5,0.,w/19.+.016,5.169-y,d-.02,ASH,ID,"masonry")
			var span=w/(19.*cos(lean))
			box(x,y,z,span-.009,.364,.304,ASH,Basis(Vector3.BACK,lean),"masonry")
			box(x,y+.135,z+.159*s,span,.081,.048,ASH,Basis(Vector3.BACK,lean))
		for sx in [-1.,1.]:
			var x=sx*(hw+.34)
			box(x,1.976,z,.863,3.953,.451,ASH,ID,"masonry")
			box(x,.393,z,1.058,.797,.604,SMOKE,ID,"masonry")
			box(x,3.374,z,1.049,.367,.546,STONE_RAIL,ID,"masonry")
			cyl(Vector3(x,2.972,z+.212*s),.382,4.543,CINNABAR,ID,"post")
			cyl(Vector3(x,.353,z+.216*s),.587,.712,SMOKE,ID,"post")
			for y in [.723,1.118,3.503,4.671]:cyl(Vector3(x,y,z+.218*s),.413,.129,BRASS)
			for i in range(3):
				timber(x,4.856+i*.185,z+.178*s,.67+i*.328,.218,.576+i*.153,UMBER if i%2==0 else AZURE)
			timber(x,4.771,z+.624*s,.163,.158,1.421,CEDAR)
			lamp_at(x,3.954,z+1.126*s,.711)
			var q=sx*(hw+1.551)
			timber(q,5.674,z+.261*s,.118,.147,.75,BEAM)
			box(q,4.146,z+.531*s,.769,3.183,.056,CINNABAR)
			for side in [-1.,1.]:
				box(q+side*.322,4.153,z+.563*s,.041,3.125,.036,BRASS)
				box(q,4.154+side*1.456,z+.564*s,.614,.047,.034,GILT)
			for i in range(3):box(q,4.983-i*.86,z+.567*s,.401,.401,.023,GILT,Basis(Vector3.BACK,PI*.25))
	reset()

func drill_gate():
	# The broad opening remains clear up to the underside of the lintel.
	origin(Vector3(172.5,0.,-20.),-PI*.5)
	for signx in [-1.,1.]:
		var x=signx*5.93
		box(x,3.15,0.,3.75,6.32,2.55,SMOKE,ID,"masonry")
		box(x,.31,0.,4.08,.62,2.81,ASH,ID,"masonry")
		for side in [-1.,1.]:
			for dirx in [-1.,1.]:
				var px=x+dirx*1.58
				cyl(Vector3(px,3.41,side*1.23),.46,6.24,CINNABAR,ID,"post")
				cyl(Vector3(px,5.83,side*1.23),.488,.142,BRASS)
			timber(x,5.59,side*1.28,3.52,.16,.21,BEAM)
			lamp_at(x,4.93,side*1.56,.67)
		for i in range(5):
			timber(signx*(4.21-i*.26),5.23+i*.251,0.,.54,.268,1.86,CEDAR)
	box(0,6.93,0,15.69,1.22,2.72,STONE,ID,"masonry")
	for side in [-1.,1.]:
		box(0,6.85,side*1.47,3.28,.924,.197,UMBER,ID,"plank")
		for sy in [-1.,1.]:timber(0,6.85+.441*sy,side*1.551,3.44,.077,.072,BRASS)
		for i in range(3):box((i-1)*.735,6.859,side*1.585,.391,.391,.072,BRASS,Basis(Vector3.BACK,.25*PI))
		for i in range(12):box(-7.44+i*1.36,7.86,side*1.264,.75,.704,.34,IVORY,ID,"masonry")
		timber(0,6.425,side*1.299,15.74,.204,.263,BEAM)
	box(0,9.1,0,10.63,3.24,2.07,CINNABAR,ID,"plank")
	for signz in [-1.,1.]:
		for j in range(7):
			var x=(j-3)*1.52
			box(x,9.356,signz*1.088,1.18,1.57,.112,PAPER,ID,"j_paper")
			if j%2==1:lamp_at(x,9.546,signz*1.648,.49)
		for j in range(8):
			var x=(j-3.5)*1.52
			cyl(Vector3(x,9.17,signz*1.273),.197,3.35,CINNABAR)
			timber(x,10.475,signz*1.273,.762,.136,.351,AZURE)
			timber(x,10.317,signz*1.273,.48,.138,.315,BRASS)
		timber(0,10.713,signz*1.31,11.93,.214,.378,BEAM)
	append("j_hip",Vector3(0.,10.73,0.),Vector3(14.21,1.43,5.3),CLAY)
	append("j_hip",Vector3(0.,8.05,0.),Vector3(12.65,.81,4.17),CLAY)
	timber(0,12.16,0,7.18,.234,.31,GILT)
	for s in [-1.,1.]:
		beam(Vector3(s*3.22,12.12,0),Vector3(s*3.594,12.57,0),.205,BRASS)
	reset()

func pagoda():
	box(0.,.39,0.,4.41,.78,4.41,STONE_RAIL,ID,"masonry")
	for i in range(6):
		var w=5.47-i*.592
		var span=w*.631
		var y=1.073+i*1.838
		var dark=i%2==0
		box(0.,y,0.,span,1.886,span,CINNABAR if dark else BEAM,ID,"plank")
		for j in range(4):
			var r=Basis(UP,j*PI*.5)
			cube(r*Vector3(0,y+.098,span*.506),Vector3(span*.645,.832,.064),PAPER,r,"j_paper")
			cube(r*Vector3(0,y+.48,span*.518),Vector3(span+.226,.101,.153),BRASS,r,"timber")
			cube(r*Vector3(0,y-.36,span*.566),Vector3(span+.412,.088,.145),CEDAR,r,"timber")
			cube(r*Vector3(0,y-.631,span*.557),Vector3(span+.461,.105,.199),BRASS,r,"timber")
			var corner=r*Vector3(span*.481,y,span*.481)
			cyl(corner,.157,1.626,CINNABAR)
			cube(corner+UP*.462,Vector3(.414,.138,.442),AZURE,r)
			var end=r*Vector3(w*.455,y+.773,w*.455)
			if dark:lamp_at(end.x,end.y-.187,end.z,.214)
		append("j_hip",Vector3(0.,y+.65,0.),Vector3(w,.832,w),CLAY)
	cyl(Vector3(0,12.167,0),.098,1.841,BRASS)
	for i in range(6):cyl(Vector3(0,11.78+i*.201,0),.844-.11*i,.148,GILT,ID,"cap")
	orb(Vector3(0.,13.112,0.),.175,GILT)

func draw_block(b):
	var pos=b.pos
	var sz=Vector3(b.w,b.h-b.lo,b.d)
	var x=pos.x
	var y=b.h
	var z=pos.z
	var w=b.w
	var d=b.d
	var ht=y-b.lo
	match b.kind:
		"house":dwelling(b)
		"roof","woodroof","bridge_roof":building_roof(b)
		"stone","wood","shoal":embankment(b)
		"rail":stone_rail(b)
		"crate":
			crate(pos,sz,BEAM)
		"wall","parapet","post","gate":enclosure(b)
		"rock","step":
			if b.kind=="rock":
				cube(pos,sz,Color("f2eee1"),ID,"karst")
				for i in range(ceili(ht/1.34)):
					var yy=b.lo+1.34*i+.391
					var n=sin(i*3.75+x)
					if yy+.44<y:
						box(x+.178*n,yy,z+.082*n,w+.184,.953,d+.123,Color("f9f7ef"),Basis(UP,n*.052),"karst")
			else:
				cube(pos,sz,IVORY,ID,"masonry")
				box(x,y-.031,z,w+.024,.061,d+.044,IVORY,ID,"cobble")
		"bars":
			for i in range(ceili(w/.31)):cyl(Vector3(x-w*.5+i*.31,pos.y,z),.092,ht,GRAPH)
			for dy in [.27,1.55,y-.2]:box(x,dy,z,w,.16,.17,SLATE)
		"bamboo":
			for j in range(8):
				var offset=-d*.5+.22+j*d/8.
				beam(Vector3(x-w*.5,y-.153,z+offset),Vector3(x+w*.5,y-.153,z+offset),d/8.,Color("869d90"))
			for side in [-1,1]:
				for k in [-1,1]:cyl(Vector3(x+side*(w*.5-.29),y*.5,z+k*(d*.5-.35)),.22,y,SAGE)
		"pine":ball(pos,sz,Color("85978e"))
		_:cube(pos,sz,STONE)
func prop(a):
	var type=a[0]
	var scale=a[3]
	origin(a[1],a[2],1. if type=="shop" else scale)
	match type:
		"pole":
			cyl(Vector3(0,1.52,0),.096,3.04,UMBER)
			timber(.21,2.91,0,.79,.078,.084,BEAM)
			beam(Vector3(0,2.585,0),Vector3(.346,2.906,0),.054,CEDAR,"timber")
			cyl(Vector3(0,.167,0),.237,.351,ASH,ID,"post")
			for y in [.35,.39,2.57,2.635,2.976]:cyl(Vector3(0,y,0),.123,.039,BRASS)
			cyl(Vector3(0,3.053,0),.174,.143,CEDAR,ID,"cap")
		"flag":
			var colors={"gold":GOLD,"teal":SAGE,"red":WINE,"blue":INDIGO}
			flag(Vector3.ZERO,1.,colors.get(a[4],GOLD))
		"table","desk","counter":
			var w=1.25 if type=="table" else 2.35
			box(0,.82,0,w,.142,.965,Color("a86a44"),ID,"plank")
			for sx in [-1.,1.]:
				var x=sx*(w*.5-.113)
				for sz in [-1.,1.]:
					timber(x,.387,sz*.35,.115,.774,.115,BEAM)
					timber(x,.083,sz*.35,.146,.122,.146,UMBER)
				timber(x,.273,0.,.075,.081,.735,BEAM)
				timber(0.,.68,sx*.35,w-.151,.125,.09,CEDAR)
				timber(0.,.826,sx*.481,w+.012,.023,.019,BRASS)
			if type=="table":
				for dx in [-.39,.32]:
					append("jp_bowl",Vector3(dx,.963,0.),Vector3.ONE*.901,Color.WHITE)
					for z in [.129,.156]:timber(dx,.902,z,.235,.019,.017,PALE)
				ball(Vector3(0,1.02,.216),Vector3(.282,.239,.282),CHINA)
				cyl(Vector3(0,1.135,.216),.194,.051,INDIGO,ID,"cap")
				orb(Vector3(0,1.174,.216),.062,CHINA)
				beam(Vector3(.09,1.016,.216),Vector3(.222,1.119,.216),.095,CHINA,"taper")
				append("hoop",Vector3(-.138,1.029,.216),Vector3.ONE*.15,CHINA,Basis(Vector3.RIGHT,.5*PI))
				for dx in [-1.,1.]:
					cyl(Vector3(dx,.212,.0),.426,.42,BEAM)
					cyl(Vector3(dx,.45,.0),.467,.08,CEDAR)
					for y in [.053,.356]:cyl(Vector3(dx,y,0.),.431,.034,BRASS)
			elif type=="desk":
				for i in range(3):
					box(-.56,.93+i*.069,0.,.517,.063,.326,INDIGO if i%2==0 else SAGE)
					box(-.69,.977+i*.069,0.,.094,.014,.252,PAPER)
				box(.124,.899,.06,.535,.011,.574,IVORY)
				for i in range(5):box(.29-i*.08,.907,.076,.02,.009,.24+i*.023,UMBER)
				cyl(Vector3(.713,.918,.076),.336,.056,GRAPH)
				cyl(Vector3(.829,1.023,-.226),.118,.247,CEDAR)
				for i in range(4):
					beam(Vector3(.829,1.061,-.226),Vector3(.71+i*.075,1.326+(i%2)*.058,-.215),.024,PALE)
			else:
				box(0.,.348,0.,w-.217,.613,.711,UMBER,ID,"plank")
				for i in range(4):
					var dx=(i-1.5)*.488
					timber(dx,.365,.359,.44,.476,.054,CEDAR)
					timber(dx,.365,.39,.367,.395,.018,BEAM)
					box(dx,.498,.412,.098,.055,.033,BRASS)
				for i in range(3):wine_jar(Vector3(i*.364-.841,.895,-.19),.316,i)
				timber(.504,.923,.13,.637,.054,.417,UMBER)
				for x in [.284,.517,.739]:append("jp_bowl",Vector3(x,1.006,.132),Vector3.ONE*.713,Color.WHITE)
		"tree","pine","bamboo","mountain","waterfall":
			preload("res://view/j_earth.gd").prop(self,type,a)
		"pagoda":pagoda()
		"shop":
			# The door and transom belong to the same wall as the market sign.
			timber(0,2.494,.137,scale*.934,.138,.263,CEDAR)
			for j in [-1.,1.]:
				timber(j*scale*.447,1.265,.056,.172,2.51,.179,BEAM)
				timber(j*scale*.447,2.413,.076,.394,.164,.213,BRASS)
			# A short valance and a coloured trade pennant distinguish storefronts.
			var tint=AZURE if a[4]=="2" else CINNABAR
			var x=scale*.345
			timber(x,2.645,.343,.074,.075,.782,BEAM)
			beam(Vector3(x,2.355,.062),Vector3(x,2.645,.374),.061,CEDAR,"timber")
			box(x,2.139,.562,.37,.979,.042,tint)
			for side in [-1.,1.]:
				box(x+.153*side,2.139,.585,.021,.956,.013,BRASS)
				box(x,2.139+side*.371,.585,.299,.023,.013,GILT)
			for k in range(3):box(x,2.35-.207*k,.588,.137,.137,.016,IVORY,Basis(Vector3.BACK,PI*.25))
		"fishing":
			beam(Vector3(-.29,.28,0),Vector3(1.87,1.12,0),.056,WOOD)
			beam(Vector3(1.87,1.12,0),Vector3(1.89,-.51,0),.014,SNOW)
			cyl(Vector3(-.65,.29,.57),.493,.53,WOOD)
			cyl(Vector3(-.65,.57,.57),.43,.024,INDIGO)
		"drum":
			var r=Basis(Vector3.RIGHT,PI*.5)
			cyl(Vector3(0,1.4,0),1.3,.76,CINNABAR,r,"post")
			for side in [-1.,1.]:
				cyl(Vector3(0,1.4,side*.379),1.318,.078,UMBER,r,"post")
				cyl(Vector3(0,1.4,side*.421),1.165,.013,IVORY,r,"post")
				for i in range(22):
					var dir=Vector2.from_angle(TAU*i/22.)
					orb(Vector3(dir.x*.616,1.4+dir.y*.616,side*.414),.048,GILT,"low")
				timber(side*.333,.48,0,.169,.974,.204,BEAM)
				timber(side*.333,.117,0.,.212,.214,1.092,CEDAR)
				beam(Vector3(side*.326,.524,0),Vector3(side*.64,1.1,0),.132,BEAM,"timber")
			timber(0.,.507,0.,.838,.107,.113,BEAM)
		"beam":
			timber(0,3.21,0,4.51,.187,.24,BEAM)
			for x in [-1.9,1.9]:
				timber(x,1.6,0,.176,3.2,.194,CEDAR)
				beam(Vector3(x,2.55,0),Vector3(x*.681,3.213,0),.163,UMBER,"timber")
				for y in [.21,2.576,3.034]:timber(x,y,0,.216,.088,.232,BRASS)
		"dummy":
			cyl(Vector3(0,.927,0),.326,1.84,CEDAR)
			beam(Vector3(-.56,.97,.0),Vector3(.56,1.22,0),.109,BEAM)
			beam(Vector3(0,.84,.02),Vector3(.094,.888,.466),.096,BEAM)
			cyl(Vector3(0,.18,0),.86,.32,ASH)
			for i in range(7):cyl(Vector3(0.,1.263+.066*i,0.),.362,.057,PALE if i%3 else UMBER)

	reset()
