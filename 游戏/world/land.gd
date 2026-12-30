extends RefCounted
## Shared analytical terrain, gameplay collision, river masks and minimap coordinates.
const Region=preload("res://world/j_region.gd")
const WEST=-284.
const EAST=436.
const SOUTH=-240.
const NORTH=400.
const CHUNK = 6.0
const RADIUS = .29
const BASE_WATER = -.54
const BENCHES=[Vector3(33.9,0,-42.6),Vector3(44.65,0,-36.2),Vector3(42.3,0,-43.1),Vector3(133.3,0,-23.9),Vector3(153,0,-24),Vector3(166.7,0,-15.9),Vector3(120,1.17,-111)]
const RECTS = [Rect2(55,-76,10,160),Rect2(49,84,22,186),Rect2(71,131,10,25)]+Region.LAKE
const DOCKS = [Vector2(40,3),Vector2(16,2.1),Vector2(95,2.4),Vector2(169,2.5),Vector2(-18,3)]
const NAMES = {
	"home":[28,28,"醉月楼"], "guild":[8,40,"西镖局"], "fruit":[40,36,"果摊"], "yard":[48,60,"北院"],
	"bridge":[60,40,"白石桥"], "store":[94,12,"南仓"], "delivery":[110,40,"东码头"], "watch":[86,44,"东岗"],
	"harbor":[47,96,"烟波渡"], "fire":[46,121,"柳汀"], "fish":[52,74,"钓台"], "witch":[30,101,"药庐"],
	"pine":[82,145,"落霞崖"], "temple":[111,156,"栖云寺"], "woods":[115,116,"听竹谷"],
	"palace":[151,79,"行宫"], "jail":[139,-13,"县牢"], "arena":[150,20,"演武场"],
	"sky_start":[7,91,"燕行台"],"sky_end":[43,87,"烟波门"],"bridge_roof":[48,55,"北廊"],
	"school":[20,62,"武馆"], "stable":[71,32,"马厩"], "cross":[76,96,"东渡"], "inn":[28,28,"醉月楼"]
}
class Block:
	var pos: Vector3
	var w: float
	var d: float
	var lo: float
	var h: float
	var rise: float
	var kind: String
	var key: String
	var wall: bool
	var on = true
	var cover = false
	var box: AABB
	var id: int
	var x1: float
	var x2: float
	var z1: float
	var z2: float
	func _init(x,n,width,depth,top,bottom,type,name_id,can_run,roof_rise):
		w=width
		d=depth
		h=top
		lo=bottom
		rise=roof_rise
		pos=Vector3(x,(lo+h)*.5,-n)
		x1=x-w*.5
		x2=x+w*.5
		z1=-n-d*.5
		z2=-n+d*.5
		kind=type
		key=name_id
		wall=can_run
		cover=kind in ["roof","canopy","woodroof","bridge_roof","gate","beam"]
		box=AABB(Vector3(x1,lo,z1),Vector3(w,h+rise-lo,d))
	func slide_to(loc:Vector3):
		var delta=loc-pos
		x1+=delta.x
		x2+=delta.x
		z1+=delta.z
		z2+=delta.z
		pos=loc
		box.position+=delta
	func within(v:Vector3,pad:float=0.0)->bool:
		return v.x>x1-pad and v.x<x2+pad and v.z>z1-pad and v.z<z2+pad
	func level(v:Vector3)->float:
		if rise<=0.0: return h
		if kind=="slope": return h+rise*clampf((x2-v.x)/w,0,1)
		return h+rise*clampf(1.0-absf((v.z-pos.z)*2.0/d),0,1)
	func normal(v:Vector3)->Vector3:
		var dx=absf(v.x-pos.x)-w*.5
		var dz=absf(v.z-pos.z)-d*.5
		return Vector3(signf(v.x-pos.x),0,0) if dx>dz else Vector3(0,0,signf(v.z-pos.z))
	func bounds_dist(v:Vector3)->float:
		return maxf(absf(v.x-pos.x)-w*.5,absf(v.z-pos.z)-d*.5)
var blocks=[]
var named={}
var cells={}
var grid=AStarGrid2D.new()
var places={}
var water_h=BASE_WATER
var flooded=false
var low=false
var nav_calls=0
var revision=0
var decorations=[]
var signs=[]
var lanterns=[]
var high_points=[]
var bridges=[]
var markers=[]
var tracks=[]
var mutable=[]
var doors={}
func at(x,n,h=0.): return Vector3(x,h,-n)
func add(x,n,w,d,h,lo=0.,kind="wall",key="",run=true,rise=0.):
	var b=Block.new(x,n,w,d,h,lo,kind,key,run,rise)
	b.id=blocks.size()
	blocks.append(b)
	if key!="": named[key]=b
	# A single cell gathers every obstruction within reaching distance, including its neighbours' boundaries.
	for i in range(floori((b.x1-1.45)/CHUNK),floori((b.x2+1.45)/CHUNK)+1):
		for j in range(floori((b.z1-1.45)/CHUNK),floori((b.z2+1.45)/CHUNK)+1):
			var k=Vector2i(i,j)
			if not cells.has(k): cells[k]=[]
			cells[k].append(b)
	return b
func deco(kind,x,n,y=0.,angle=0.,scale=1.,tag=""):
	decorations.append([kind,at(x,n,y),angle,scale,tag])
func signboard(title,x,n,h,yaw=0.,style=0):
	signs.append([title,at(x,n,h),yaw,style])
func lamp(x,n,h=2.6,key=""):
	lanterns.append([at(x,n,h),key])
func line(x1,n1,h1,x2,n2,h2):
	markers.append([at(x1,n1,h1),at(x2,n2,h2)])
func crate(x,n,h=1.,w=1.46,d=1.45,lo=0.):
	return add(x,n,w,d,lo+h,lo,"crate","",false)
func stair(x,n,dx,dn,count,rise=1.05,w=1.6):
	for i in range(count):
		crate(x+i*dx,n+i*dn,(i+1)*rise,w,w)
func house(x,n,w,d,h=4.,key="",ridge=1.15,flair=0):
	var main=add(x,n,w,d,h-.14,0.,"house",key)
	add(x,n,w+.68,d+.68,h,h-.18,"roof",key+"_roof" if key!="" else "",false,ridge)
	if flair>0: deco("shop",x,n-d*.5-.025,0,0,w,""+str(flair))
	if h<=6.: high_points.append(at(x,n,h+ridge))
	return main
func hall(x,n,w,d,h,tag="",door_width=0.):
	var t=.33
	if tag=="inn_roof":
		# An open arcade gives the player a sight line from spawn to the whole street.
		for side in [-1.,1.]:
			add(x+side*3.89,n+d*.5,3.22,t,h)
			add(x+side*2.28,n+d*.5,.25,.37,3.38,0.,"post","",false)
			lamp(x+side*1.95,n+d*.5-.49,3.03,"inn_l" if side<0. else "inn_r")
		add(x,n+d*.5,4.73,t,3.94,3.32,"gate","inn_lintel",false)
		signboard("西镖局   ‹     ›   白石桥",x,n+d*.5+.27,3.38,PI)
	else:add(x,n+d*.5,w,t,h)
	add(x-w*.5,n,t,d,h)
	add(x+w*.5,n,t,d,h)
	if door_width>0:
		var half=(w-door_width)*.5
		for side in [-1.,1.]: add(x+side*(door_width+half)*.5,n-d*.5,half,t,h)
	add(x,n,w+1.,d+1.,h,h-.22,"roof",tag,false,1.25)
	for side in [-1,1]:
		add(x+side*(w*.5-.35),n-d*.5,.35,.35,h,0.,"post","",false)
		lamp(x+side*(w*.5-1.),n-d*.5-.35,h-.75)
func portal(x,n,w,h=4.,key=""):
	for side in [-1.,1.]:
		add(x+side*(w/2.0+.54),n,1.08,2.2,h+.35)
	add(x,n,w+2.16,2.2,h+.82,h,"gate",key,false)
	add(x,n,w+3.,3.1,h+1.,h+.8,"roof","",false,.78)
	for side in [-1.,1.]: lamp(x+side*(w/2.0+.45),n-1.25,h-.42)
## Center east, north, width, depth, height. The first two tables also exist in free roam.
const INN_WOOD=[
	[25.,32.8,1.47,.96,.82],[30.,33.5,1.47,.96,.82],
	[24.9,30.13,1.62,.96,.82],[30.75,31.42,1.41,.91,.82],
	[25.,31.86,1.18,.42,.48],[30.,32.64,1.18,.42,.48],
	[24.9,29.24,1.21,.42,.48],[30.75,30.61,1.21,.42,.48],
	[27.01,35.85,1.93,.15,2.56],[28.99,35.85,1.93,.15,2.56],
	[24.8,28.37,2.4,.18,3.68,1.97]]
const GALLERY_STEPS=7
func _init():
	for key in NAMES:
		var a=NAMES[key]
		places[key]=at(a[0],a[1])
	town()
	outskirts()
	east()
	north()
	border()
	skyway()
	# Additions stay at the end, so older snapshots keep valid surface indices.
	for side in [-1,1]:
		var stop=add(55.08,40.+float(side)*2.03,.32,1.94,.99,0.,"hidden","barrier"+str(side),false)
		stop.on=false
	crate(5.6,40,.85,1.55,1.15)
	# Catch an off-balance landing between bamboo piles, keeping both fighters above the sight line.
	add(114,116,16.8,7.54,.98,0.,"wood","duel_floor",false)
	for xx in [102.97,125.03]:add(xx,116,.87,8.2,.325,0.,"wood","",false)
	mutable.append("lowbridge")
	for i in range(BENCHES.size()):
		var q=BENCHES[i]
		add(q.x,-q.z,.55 if i==1 else 1.8,1.8 if i==1 else .55,q.y+.68,q.y,"bench","bench"+str(i),false)
	for i in range(INN_WOOD.size()):
		var a=INN_WOOD[i]
		var piece=add(a[0],a[1],a[2],a[3],a[4],a[5] if a.size()>5 else 0.,"hidden","inn_frag"+str(i),false)
		piece.on=false
		if i<8:
			# Register the full swept extent too. Tables slide at most 1.5 m from spawn.
			for cx in range(floori((piece.x1-3.)/CHUNK),floori((piece.x2+3.)/CHUNK)+1):
				for cz in range(floori((piece.z1-3.)/CHUNK),floori((piece.z2+3.)/CHUNK)+1):
					var id=Vector2i(cx,cz)
					if not cells.has(id):cells[id]=[]
					if not piece in cells[id]:cells[id].append(piece)
	# A loft within the E inn. Seven risers are below the normal walking step limit.
	for i in range(GALLERY_STEPS):
		add(23.43,35.26-i*.46,1.42,.46,.282*i+.282,0.,"hidden","loft_step"+str(i),false).on=false
	add(24.54,30.295,3.64,3.95,1.974,1.852,"hidden","loft",false).on=false
	add(23.16,28.37,.87,.18,3.68,1.974,"hidden","loft_left",false).on=false
	add(26.18,28.37,.36,.18,3.68,1.974,"hidden","loft_right",false).on=false
	add(26.31,30.34,.095,3.8,2.54,1.97,"hidden","loft_rail",false).on=false
	Region.add_to(self)
	build_nav()
func town():
	# West courier yard and the reachable roofs of the starting street.
	house(7,48,11,7,5,"guild",1.32,1)
	portal(8,43,5,3.45)
	signboard("远 威 镖 局",8,41.84,3.84)
	deco("flag",4,42,0,0,1,"gold")
	house(6,33,13,7,4.25,"",1.25,2)
	house(17,32.5,6,8,4.5,"",1.05,1)
	house(21,48,9,8,4.0,"",1.12,1)
	house(33,48,9,8,4.1,"",.9,2)
	house(44.5,48,8,8,4,"north_shop",1.,1)
	house(51.6,48.9,3.7,6,4.4)
	# A real inn, open to the alley. Roof can be reached via boxes and the market canopy.
	hall(28,32.1,11.,7.5,4.,"inn_roof")
	signboard("醉 月 楼",28,35.52,3.17)
	deco("counter",32.3,32.45)
	deco("flag",20.8,28,0,0,.9,"teal")
	house(40,31.45,9,6.8,4,"wine",1.05)
	add(40,36,5.35,1.95,2.08,1.89,"canopy","fruit",false)
	add(40,36,4.35,1.25,.93,0.,"stall","table",false)
	mutable.append_array(["fruit","table"])
	crate(36.72,36,.98)
	crate(34.72,32.6,1.22,1.35,2.2)
	crate(34.72,30.7,2.47,1.35,1.48)
	crate(42.58,34.98,2.88,1.42,1.3)
	line(35.6,35.18,4.04,41.2,35.18,4.04)
	add(51,37,5.5,.20,2.4,0,"wall","throw_wall")
	# A clear 3 m wall-running lane along the north courtyard and a roof relay over water.
	add(48,56,9,.44,3.,0.,"wall","practice")
	add(43.5,61,.45,10.,3.)
	add(52.5,61,.45,10.,3.)
	add(45,66,3.5,.45,3.)
	add(51,66,3.5,.45,3.)
	add(48,66,2.7,.38,2.85,0.,"door","yard_door",false)
	mutable.append("yard_door")
	signboard("北 院",48,66.3,2.45,PI)
	stair(40.58,60,1.43,0,2,1.13,1.38)
	stair(44.6,58,0,1.45,2,1.15,1.35)
	crate(51,57.1,1.18)
	crate(51,58.58,2.33)
	line(43.65,55.76,2.84,52.2,55.76,2.84)
	for x in [54.45,59.9,65.35]:
		add(x,58,3.8,3.3,3.3,3.02,"bridge_roof","",false,.37)
		for i in [-1.,1.]:
			add(x,58+1.3*i,.33,.33,3.1,-2,"post","",false)
		line(x-1.6,56.39,3.37,x+1.6,56.39,3.37)
	house(71.5,58,6,7,3.55,"",.85)
	stair(76,57,1.55,0,2,1.13,1.45)
	# The first wall-running tutorial, free of combat during the dedicated practice.
	add(15,20,15,.5,4.9,0,"wall","training")
	house(15,13.6,14.8,5.4,2.65,"training_b",.7)
	crate(6.2,19,1.03)
	crate(23.6,19,1.28)
	crate(25,19,2.55)
	line(8,19.73,3.08,22,19.73,3.08)
	line(8.3,16.6,2.72,21.6,16.6,2.72)
	house(35,17.5,12,9,4.4,"",1.4,1)
	house(47,20,6,8,4.4)
	house(25,6,10,8,5)
	# Main river crossings. Collisions on decks, not the gap below.
	for a in DOCKS:
		var n=a.x
		var length=23.5 if n>=84 else 11.2
		var id="lowbridge" if n==16 else "stone"+str(int(n))
		var b=add(60,n,length,a.y*2,0.,-.34,"wood" if n==16 or n==95 else "stone",id,false)
		bridges.append(b)
		if n in [40.,-18.,169.]:
			for sgn in [-1.,1.]:
				add(60,n+sgn*(a.y-.1),length-2.5,.22,.7,0,"rail","",false)
		if n==16:
			for sgn in [-1,1]:
				add(60+sgn*5.48,16,.65,4.15,.08,-.32,"wood","",false)
				add(60+sgn*5.98,16,.35,4.15,.04,-.32,"wood","",false)
	for n in [7.,26.,50.,72.,82.]:
		for x in [55.35,64.65]:
			add(x,n,1.25,3,-.24,-.94,"stone","",false)
	# East-bank warehouses, alley to the fence and guard post.
	house(73,48.25,11.8,8.25,4.52,"",1.05,1)
	house(87,49,10,9,4.2,"guardhouse",1.24,1)
	house(100,48,10.4,7.6,4.87,"",1.28,2)
	portal(110,44.5,5,4.15)
	signboard("东 码 头",110,43.3,4.52)
	deco("flag",108,41,0,0,1.2,"gold")
	crate(110,40,.85,1.55,1.15)
	add(72,32,8.25,5,3.35,3.1,"woodroof","",false,.6)
	for x in [68.35,75.65]:
		for n in [30.,34.]: add(x,n,.28,.28,3.16,0.,"post","",false)
	house(84,32,10,7.4,5.1,"",1.23)
	house(100,31,14,9.8,5.65,"",1.4,2)
	house(94,21,16,6.8,5,"",1.2,1)
	house(75,7,10,7,4.1)
	hall(94,13,8,6,3.87,"receiver",3.5)
	add(94,10,3.51,.22,3.17,0.,"door","store_door",false)
	mutable.append("store_door")
	signboard("南 仓",94,9.6,3.34)
	deco("flag",89,11,0,0,1.14,"blue")
	crate(82,11)
	crate(83.55,11,1.87)
	for x in [7,18,31,43,75,86,97,109]:
		deco("pole",x,43.42,0,0,1.05)
		lamp(x+.46,43.42,2.52)
	for x in [10,37,69,91,108]: deco("tree",x,24.75,0,0,.95)
func outskirts():
	# The residential quarter, practice school, riverside shelter and fish pier.
	hall(20,65,13,7,4.4,"school")
	signboard("归 燕 武 馆",20,61.12,3.7)
	for x in [15.3,24.7]: deco("dummy",x,60.1)
	for a in [[4,63,10,12,5.4],[31,65,6,8,4],[16,79,9,7,5],[33,79,12,7,4.7],[45,78,7,7,4.2],[4,107,10,8,5.4],[17,106,9,9,5.1],[4,80,7,7,4.6]]:
		house(a[0],a[1],a[2],a[3],a[4],"",1.28,1)
	hall(30,104.5,10,6,3.75,"clinic")
	signboard("杏 林",30,101.14,3.22)
	add(53.8,74,5.4,5.2,.12,-.45,"wood","fish_deck",false)
	deco("fishing",54.63,74)
	add(48.6,98,6.4,9.5,.1,-.62,"wood","quay",false)
	add(48.6,121,6,8.6,.1,-.6,"wood","fire_deck",false)
	add(72,94.5,5.1,8.4,.08,-.58,"wood","east_deck",false)
	deco("flag",45.7,97,0,0,1,"blue")
	deco("pole",46.4,118.4)
	lamp(46.8,118.4,2.5)
	for n in [101.,109.,132.,154.,165.,178.]:
		for x in [49.2,70.8]:
			if x>70 and n in [132.,154.]:continue
			add(x,n,1.25,4,-.24,-.86,"stone","",false)
	add(60,117,3.75,5.5,.27,-1.5,"rock","island",false)
	deco("tree",60,117,.27,0,.72)
	add(60,78,10,7.1,-.26,-1.,"shoal","shallows",false)
	mutable.append("shallows")
	bridges.append(named.shallows)
	for a in [[-6,23,10,14],[6,-2,9,10],[24,-12,10,11],[42,-11,11,10],[74,-6,13,7],[89,-6,9,10],[108,-6,11,9],[106,12,6,8],[120,31,10,10],[121,52,9,10],[98,66,13,9],[115,68,10,7],[86,76,13,9],[108,86,9,8],[96,96,7,6]]:
		house(a[0],a[1],a[2],a[3],4.+fmod(a[0]+103.,3.),"",1.1,1)
	for a in [[36,56],[36,68],[48,70],[9,54],[8,96],[24,96],[40,95],[79,68],[92,55],[111,55],[116,20],[117,40],[36,8],[68,19],[83,17]]:
		deco("tree",a[0],a[1],0.,a[0],1.12)

func east():
	# Palace compound, low rear latch, gate passage, side roofs, working lamps.
	for x in [129.,173.]: add(x,79,.8,40,4.6,0.,"parapet")
	for x in [138.5,163.5]: add(x,59,19.,.8,4.6,0.,"parapet")
	add(141.65,99,26.,.8,4.6,0.,"parapet")
	add(165.35,99,16.,.8,4.6,0.,"parapet")
	add(156.,99,2.8,.5,3.9,0.,"door","palace_door",false)
	mutable.append("palace_door")
	portal(151,59,6.,4.95)
	signboard("临 川 行 宫",151,57.77,5.33)
	hall(151,89,18,10,6.2,"archive",6)
	signboard("藏 卷 阁",151,83.55,5.5)
	deco("desk",151,90)
	for x in [136.,166.]:
		house(x,76,7.5,20,4.48,"",1.15)
		house(x,91,7.5,6,4.8)
		stair(x-2,61,0,1.56,3,1.15,1.56)
		line(x-3,65.68,4.55,x+2.6,65.68,4.55)
		deco("tree",x,69,4.86,0,.7)
	# Traversable western laundry scaffolding.
	stair(123.3,77,1.5,0,4,1.12,1.45)
	for a in [[142,68],[160,68],[142,81],[160,81],[151,83],[157.9,99],[151,63]]:
		deco("pole",a[0],a[1])
		lamp(a[0]+.46,a[1],2.5,"palace"+str(lanterns.size()))
	# County prison. A real grate divides the cell, with an accessible lock on the south face.
	for x in [124.,154.]: add(x,-15,.65,24,3.65,0.,"parapet")
	add(139,-27,30,.55,3.65)
	for x in [130.3,147.7]: add(x,-3,12.9,.6,3.65)
	portal(139,-3,4.5,3.87)
	signboard("县 狱",139,-1.79,4.23,PI)
	add(139,-22.4,18,.4,3.42)
	for x in [130,148]: add(x,-18.7,.43,7.55,3.42)
	for x in [133.75,144.25]: add(x,-15,7.5,.28,3.4,0.,"bars","",false)
	add(139,-15,3.1,.28,3.44,0.,"bars","cell_door",false)
	mutable.append("cell_door")
	add(139,-19,19,9.4,3.7,3.41,"roof","cell",false,1.25)
	deco("beam",145,-9,0,0,1)
	lamp(133,-14.6,2.7,"prison")
	stair(120.3,-9,1.4,0,3,1.15,1.36)
	# Drill field. A flag caller, shield line and reserves have separate positions.
	for n in [5.,35.]: add(152,n,41,.54,2.7,0.,"parapet")
	for x in [131.5,172.5]:
		for n in [10.5,29.5]: add(x,n,.58,11.45,2.7)
	for n in [7.5,32.5]:
		for x in range(134,172,6): deco("flag",x,n,0.,0.,1.27,"red")
	for x in [133,170]:
		for n in [12,28]: deco("drum",x,n)
func north():
	# Bamboo platforms, three flexing supports across a garden depression.
	for i in range(3):
		var x=108.+i*6.
		add(x,116,3.74,3.35,1.68,.0,"bamboo","cane"+str(i),false)
	for n in [111.,121.]:
		add(114,n,19,2.5,1.17,.87,"wood","",false)
	for x in [104.5,123.5]:
		add(x,116,2.2,12,.65,.0,"wood","",false)
	for x in [107.,114.,121.]: line(x-1.,114.43,1.76,x+1.,114.43,1.76)
	for i in range(120):
		var a=i*2.4
		var radius=12.+fmod(i*7.71,16.)
		var x=114+cos(a)*radius
		var n=116+sin(a)*radius*.53
		if (n<102 and x>128) or abs(n-116)<2. or (x<122 and n>129.):continue
		deco("bamboo",x,n,0,a,.7+fmod(i*.45,1.1))
	# Waterfall. The ledges are collision platforms as well as scenery.
	add(87,144,12,18,14.,0.,"rock","cliff")
	add(97,147.5,8,9.,11.,0.,"rock")
	add(104,147.25,6,8.5,7.,0.,"rock")
	add(110,147.,6,8.,3.8,0.,"rock")
	for i in range(48):
		add(93.29+i*.56,141,.568,3.95,14.-(i+1)*.29,0.,"step","",false)
	# Rock stored separately from the ascending stone stair.
	add(80.,150.,3.5,3.5,10.,0.,"rock")
	add(76.,152.,4.,3.,6.2,0.,"rock")
	add(72.,151.,2.9,2.94,2.48,0.,"rock")
	for a in [[80,150,10.],[76,152,6.2],[72,151,2.48]]:
		deco("pine",a[0],a[1],a[2],0,.81)
		add(a[0],a[1],2.45,2.45,a[2]+1.8,a[2]+1.45,"pine","",false)
	deco("pine",85,149,14,0,1.74)
	deco("pine",87,139,14,0,1.37)
	deco("table",104,142.52,8.2)
	deco("waterfall",80.86,138,0,0,1.)
	add(79.86,143,2.4,2.8,14.,13.65,"wood","plank",false)
	line(78.69,141.72,14.07,78.69,144.26,14.07)
	hall(114,160,16,8,5.4,"temple")
	signboard("栖 云 寺",114,155.56,4.83)
	deco("pagoda",136,155,0.,0.,1.8)
	add(136,155,6.6,6.6,18.5,0.,"hidden")
	# Snow trail to the missing swordswoman below the mountain.
	for i in range(33):
		var u=float(i)/32.
		tracks.append(at(111.+u*20.,154.-u*19.+sin(u*8.)*2.,.022))
	for a in [[114,152],[107,155],[99,164],[142,149],[127,139],[126,129],[82,117],[75,127],[34,117],[30,129],[20,125]]:
		deco("pine",a[0],a[1],0,0,1.4)
func border():
	for a in [[15,150],[156,114],[173,173],[17,-25],[168,-20],[-12,49],[87,178]]:
		deco("pagoda",a[0],a[1],0,.0,1.46)
		add(a[0],a[1],5.8,5.8,16.,0.,"hidden")
	var rng=RandomNumberGenerator.new()
	rng.seed=71024
	for i in range(320):
		var x=rng.randf_range(-18,182)
		var n=rng.randf_range(-31,181)
		if x>-4 and x<175 and n>-24 and n<110:continue
		if x>=40. and x<157. and n>=110. and n<170.:continue
		if not is_river(at(x,n)) and ground(at(x,n),8.)[0]<.2:
			deco("tree" if i%2==0 else "pine",x,n,0,rng.randf_range(0,6),rng.randf_range(.71,1.86))
func near(v:Vector3)->Array:
	return cells.get(Vector2i(floori(v.x/CHUNK),floori(v.z/CHUNK)),[])
func is_river(v:Vector3)->bool:
	var x=v.x
	var n=-v.z
	if n< -76.:
		for lake in Region.LAKE:
			if n>=lake.position.y and n<lake.end.y and x>=lake.position.x and x<=lake.end.x:return true
		return false
	if n<84.:return x>=55. and x<=65.
	if n>=270.:return false
	return x>=49. and (x<=71. or (x<=81. and n>=131. and n<=156.))
func shelter(v:Vector3)->bool:
	for b in near(v):
		if b.on and b.cover and b.lo>=v.y+1.08 and b.within(v):return true
	return false
func ground(v:Vector3,ceiling:float,pad:float=0.0)->Array:
	var water_here=is_river(v)
	var floor_h=water_h if water_here else Region.relief(v.x,-v.z)
	var floor_id="water" if water_here else "road"
	var id=-1
	for b in near(v):
		if not b.on or b.lo>ceiling or b.h>ceiling or not b.within(v,pad): continue
		var y=b.level(v)
		if y>=floor_h and y<=ceiling:
			floor_h=y
			floor_id=b.kind
			id=b.id
	return [floor_h,floor_id,id]
func fits(v:Vector3,r=.28,ht=1.7)->bool:
	if v.x<WEST+.45 or v.x>EAST-.45 or -v.z<SOUTH+.45 or -v.z>NORTH-.45:return false
	for b in near(v):
		if b.on and b.lo<v.y+ht and b.h+b.rise>v.y+.025 and b.within(v,r) and b.level(v)>v.y+.025:return false
	return true
func trace(a:Vector3,b:Vector3,pad:float=.0,skip=-1)->float:
	# Analytic segment against nearby solids. Sloping roofs get a second height test.
	var d=b-a
	var len=d.length()
	if len<.003:return 1.
	var count=maxi(1,ceili(len/2.7))
	var closest=1.
	var prev=Vector2i(-999,-999)
	for i in range(count+1):
		var point=a+d*(float(i)/float(count))
		var cell=Vector2i(floori(point.x/CHUNK),floori(point.z/CHUNK))
		if cell==prev:continue
		prev=cell
		for block in cells.get(cell,[]):
			if not block.on or skip==block.id: continue
			var bounds:AABB=block.box
			if pad>.0: bounds=bounds.grow(pad)
			var hit=bounds.intersects_segment(a,b)
			if hit==null: continue
			var t=a.distance_to(hit)/len
			if t>=closest:continue
			if block.rise>0. and hit.y>block.level(hit)+pad+.01:
				var valid=false
				for j in range(1,9):
					var u=t+(1.-t)*j/8.
					var q=a+d*u
					if bounds.has_point(q) and q.y<=block.level(q)+pad:
						t=u
						valid=true
						break
				if not valid:continue
			closest=t
	return closest
func clear(a:Vector3,b:Vector3)->bool:
	return trace(a,b)>.993
func build_nav():
	grid.region=Rect2i(int(WEST),-int(NORTH),int(EAST-WEST)+1,int(NORTH-SOUTH)+1)
	grid.cell_size=Vector2.ONE
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	if revision>0:grid.fill_solid_region(grid.region,false)
	for a in RECTS:
		grid.fill_solid_region(Rect2i(int(a.position.x),-int(a.end.y)+1,int(a.size.x)+1,int(a.size.y)+1))
	for b in blocks:
		if b.lo>=1.69 or not b.on:continue
		var left=ceili(b.x1-.27)
		var front=ceili(b.z1-.27)
		var sx=floori(b.x2+.27)-left+1
		var sz=floori(b.z2+.27)-front+1
		# A narrow wall half way between two integer grid cells still blocks the connection.
		if sx<=0:
			left=roundi(b.pos.x)
			sx=1
		if sz<=0:
			front=roundi(b.pos.z)
			sz=1
		if b.h>=.4 or b.kind in ["stone","wood","shoal"]:
			grid.fill_solid_region(Rect2i(left,front,sx,sz),b.h>=.4)
	for i in range(4):
		var line_n=40+2*(2*i-3)
		if line_n in [38,42]:
			for x in range(54,67):
				if x==55 and named.barrier1.on:continue
				grid.set_point_solid(Vector2i(x,-line_n),false)
	revision+=1
func crossing_in_use(s):
	# Once committed, the last wagon gets across before the pontoon is pulled in.
	for w in [s.cart,s.truck]:
		if not w.gone and absf(w.pos.z+16.)<.36 and w.pos.x>53.21 and w.pos.x<66.8:return true
	return false
func slide_piece(i,offset):
	var a=INN_WOOD[i]
	var b=named["inn_frag"+str(i)]
	var loc=at(a[0],a[1],b.pos.y)+offset
	if b.pos.is_equal_approx(loc):return false
	b.slide_to(loc)
	return true
func sync(s):
	var changed=false
	low=s.lowwater
	flooded=s.flood
	water_h=-.05 if flooded else (-.92 if low else BASE_WATER)
	var flags={"table":not s.broken,"fruit":not s.broken,"yard_door":s.debt>0 or s.phase==3,
		"palace_door":not s.backdoor and not s.shift_change,"cell_door":not s.cell_open,
		"store_door":s.store_bolt>0.,"shallows":low,"lowbridge":not flooded or crossing_in_use(s),
		"barrier1":s.heat>=4,"barrier-1":s.heat>=4}
	for i in range(BENCHES.size()):flags["bench"+str(i)]=not s.get("splinters",{}).has(i)
	for i in range(INN_WOOD.size()):
		flags["inn_frag"+str(i)]=(s.scene==18 or (s.scene==21 and i in [0,1,8,9])) and not s.get("inn_ruin",{}).has(i)
		if i<8 and slide_piece(i,s.get("inn_shift",{}).get(i,Vector3.ZERO)):changed=true
	for key in ["loft","loft_left","loft_right","loft_rail"]:flags[key]=s.scene==18
	for i in range(GALLERY_STEPS):flags["loft_step"+str(i)]=s.scene==18
	for key in flags:
		if named[key].on!=flags[key]:
			named[key].on=flags[key]
			changed=true
	if changed:
		build_nav()
func nav_point(v:Vector3)->Vector2i:
	var c=Vector2i(roundi(clampf(v.x,WEST+1.,EAST-1.)),roundi(clampf(v.z,-NORTH+1.,-SOUTH-1.)))
	if not grid.is_point_solid(c):return c
	var best=c
	var score=INF
	for radius in range(1,13):
		for j in range(-radius,radius+1):
			for k in [Vector2i(j,-radius),Vector2i(j,radius),Vector2i(-radius,j),Vector2i(radius,j)]:
				var z=c+k
				if not grid.region.has_point(z) or grid.is_point_solid(z):continue
				var tile=Vector3(z.x,0.,z.y)
				var weight=tile.distance_squared_to(v)
				if v.y<1.6 and not clear(v+Vector3.UP*1.17,tile+Vector3.UP*1.17):weight+=64.
				if weight<score:
					score=weight
					best=z
		if score<INF and (radius>2 or score<9.):return best
	return best
func route(a:Vector3,b:Vector3)->PackedVector2Array:
	nav_calls+=1
	return grid.get_point_path(nav_point(a),nav_point(b))
func district(pos:Vector3)->String:
	if pos.x>4. and pos.x<26. and pos.z< -11. and pos.z> -22.:return "西巷"
	if pos.x>4. and pos.x<48. and pos.z< -83. and pos.z> -92. and pos.y>2.4:return "燕行台"
	if pos.x>44. and pos.x<53. and pos.z> -40.5 and pos.z< -24.:return "南巷"
	var check=1e10
	var title="临川"
	for k in places:
		var diff=pos.distance_squared_to(places[k])
		if diff<check:
			check=diff
			if k in NAMES:title=NAMES[k][2]
			else:
				for spot in Region.STOPS:
					if k==spot[1]:title=spot[0]
	if check<700:return title
	if pos.z>76:return "南湖 · 芦汀"
	if pos.z< -270:return "北岭"
	if pos.x< -61:return "西郊茶山"
	if pos.x>215:return "东郊官道"
	return "临川郊野"

func skyway():
	# Long straight wall and three successive rooftops overlooking the road to the ferry.
	add(24.8,91.55,43.1,.6,9.55,0.,"parapet","sky_wall")
	add(8.45,89.78,7.9,2.94,4.7,0.,"stone","sky_start",false)
	stair(-.43,89.7,1.42,0.,4,1.16,1.39)
	line(6.4,89.11,4.72,11.99,89.11,4.72)
	line(9.2,91.22,6.61,18.91,91.22,6.61)
	for i in range(5):
		deco("flag",5.7+i*9.5,91.6,9.65,0.,1.2,"teal")
	for a in [[21,86.,7.34,4.6,4.76,.89],[32.,86.,8.27,4.48,4.61,1.02],[42.55,86.1,7.12,4.55,4.28,1.23]]:
		var tag="sky_a" if a[0]<26. else ("sky_b" if a[0]<36. else "sky_c")
		house(a[0],a[1],a[2],a[3],a[4],tag,a[5])
		var h=a[4]
		var n=a[1]+a[3]*.5+.285
		line(a[0]-a[2]*.5,n,h+.056,a[0]+a[2]*.5,n,h+.056)
		for sgn in [-1.,1.]:lamp(a[0]+sgn*(a[2]*.5-.4),n,3.04)
	deco("flag",43.6,85.6,5.23,0,1.1,"gold")
	deco("flag",6.25,88.7,4.7,0.,.82,"teal")
	for n in [86.9,92.97]:
		add(47.72,n,2.15,.98,7.26,0,"wall")
	add(47.72,89.94,2.15,6.93,7.31,5.74,"gate","",false)
	add(47.72,89.94,3.17,8.2,7.5,7.23,"roof","",false,1.2)
	add(47.72,89.94,2.19,5.32,9.2,8.21,"gate","",false)
	add(47.72,89.94,3.7,6.39,9.34,9.18,"roof","",false,.98)
	signboard("烟 波 门",46.57,89.94,6.58,-PI*.5)
	for n in [87.21,92.67]:lamp(46.47,n,5.36)
	places.sky_start=at(7.2,90.93,4.7)
	places.sky_end=at(42.5,86.6,5.)
	places.bridge_roof=at(48,55.3)
