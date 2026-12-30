extends RefCounted
## The plain, north range and two passes. Coordinates are (east, north).
const STOPS=[
	["茶山驿","tea",-214,40,0.],["白鹭村","delta",-92,-115,1.57],
	["南湖长堤","lake",26,-163,1.11],["石泉镇","quarry",269,40,.08],
	["雁回关","pass",150,344,0.],["青枫坡","ridge",-74,258,-1.57],
	["松风台","peak",369,131,-1.57],["九曲渡","reach",43,225,1.57]]
const LAKE=[Rect2(32,-108,76,32),Rect2(-60,-145,240,37),Rect2(-77,-189,313,44),Rect2(-27,-219,224,30)]
const COLORS=["teal","red","blue","gold"]
static func relief(x:float,n:float)->float:
	if x>=-117. and x<=290. and n<270.:return 0.
	var rise=0.
	if x< -117.:
		rise=16.*smoothstep(117.,200.,-x)*smoothstep(-57.,14.,n)
		rise+=smoothstep(73.,175.,n)*smoothstep(120.,190.,-x)*(6.*sin(n*.095)+8.*sin(x*.062)+17.)
	if x>290.:
		rise=26.*smoothstep(290.,356.,x)
		rise+=smoothstep(360.,430.,x)*(6.*sin(x*.11)+6.*cos(n*.121)+13.)*smoothstep(16.,52.,absf(n-131.))
	if n>=270.:
		rise+=26.*smoothstep(270.,333.,n)
		rise+=smoothstep(270.,330.,n)*smoothstep(12.,73.,absf(x-150.))*(18.+9.*sin(x*.077)+7.*cos(n*.14))
	return rise

static func tower(l,x,n,y,along_x=true):
	var w=12. if along_x else 8.
	var d=8. if along_x else 12.
	l.add(x,n,w,d,y+.3,y-.13,"stone","",false)
	l.add(x,n,w-1.,d-1.,y+3.76,y+.3,"house","j_tower_%d_%d"%[x,n])
	l.add(x,n,w+1.6,d+1.6,y+4.05,y+3.69,"roof","j_high",false,1.79)
	for dx in [-3.,3.]:
		l.deco("flag",x+dx,n-3.6,y+.3,.4,1.56,"red")

static func rampart(l,axis:int,line:float,edge1:float,edge2:float,gaps:Array,base=0.):
	var low=edge1
	for gap in gaps+[[edge2,0]]:
		var high=gap[0]-gap[1]
		var cells=maxi(1,ceili((high-low)/23.))
		var step=(high-low)/cells
		for i in range(cells):
			var along=low+step*(i+.5)
			l.add(along if axis==0 else line,line if axis==0 else along,step if axis==0 else 4.5,4.5 if axis==0 else step,base+6.55,base,"parapet","",true)
		if gap[1]>0:
			var x=gap[0] if axis==0 else line
			var n=line if axis==0 else gap[0]
			var d=gap[1]*2.
			if x==60:
				for side in [-1.,1.]:tower(l,x+side*(gap[1]+4.5),n,base+6.55)
			else:
				l.add(x,n,d if axis==0 else 4.45,4.45 if axis==0 else d,base+6.55,base+5.15,"gate","",false)
				tower(l,x,n,base+6.55,axis==0)
		low=gap[0]+gap[1]

static func cluster(l,x,n,cols,rows,dist,seed_id):
	var rand=RandomNumberGenerator.new()
	rand.seed=seed_id
	for u in range(cols):
		for v in range(rows):
			var a=x+u*dist
			var b=n+v*dist
			var w=rand.randf_range(8.,dist-2.3)
			var d=rand.randf_range(6.,dist-3.9)
			var y=relief(a,b)
			var h=rand.randf_range(3.6,5.7)+(2.89 if rand.randf()<.36 else 0.)
			var key="j_%d_%d_%d"%[seed_id,u,v]
			if y>.03:
				# Foundations carry downslope walls all the way to the terrain.
				l.add(a,b,w,d,y+.045,maxf(-.1,y-5.),"stone","",false)
			l.add(a,b,w,d,y+h-.12,y,"house",key)
			l.add(a,b,w+.81,d+.81,y+h,y+h-.22,"roof",key+"_roof",false,rand.randf_range(1.16,1.95))
			if (u+v)%3==0:l.deco("tree",a,b-d*.5-1.,y,a,1.25)
			if (u+v)%5==0:
				l.lamp(a+w*.32,b-d*.5-.51,y+2.84)
				l.deco("flag",a-w*.4,b-d*.5-.48,y,0,.95,COLORS[(seed_id+u+v)%4])
static func deck(l,x,n,w,d):
	var b=l.add(x,n,w,d,.09,-1.4,"wood","",false)
	l.bridges.append(b)
	return b
static func add_to(l):
	l.add(172.5,20,2.6,15.5,12.5,6.4,"hidden","j_drill_east",false)
	# Gate gaps line up with the four main highways.
	rampart(l,0,-60.,-61.,215.,[[26,5],[60,7.7],[150,5]])
	rampart(l,0,185.,-61.,215.,[[26,5],[60,13],[150,5]])
	for x in [-61.,215.]:
		rampart(l,1,x,-60.,185.,[[40,5.5],[126,4.]])
		for n in [-60,185]:tower(l,x,n,6.55)
	# Residential rings, shops, harbour workshops and the outskirts.
	for row in [[-47,-41,3,5,15],[-47,54,3,4,15],[-47,138,3,3,15],
		[187,-43,2,5,14],[187,56,2,5,14],[187,139,2,3,14],
		[9,-43,1,2,14],[40,-43,1,2,14],[79,-43,4,1,14],[167,-43,1,2,14],
		[-90,-101,3,1,14],[-90,-131,2,1,14],[232,12,6,2,14],
		[234,56,6,2,14],[228,138,4,2,15],[-247,22,4,1,15],[-239,65,3,1,15],
		[358,151,2,1,16],[-103,225,4,2,16],[8,212,2,3,16],[85,214,3,3,16],
		[111,201,2,1,14],[-132,-161,3,2,15],[249,-148,4,2,15],[127,-93,3,1,15]]:
		cluster(l,row[0],row[1],row[2],row[3],float(row[4]),row[0]*71+row[1])
	# Accessible trading halls spaced along the roads.
	for a in [[-214,53,"茶 山 驿"],[269,63,"石 泉 客 舍"],[-87,-97,"白 鹭 酒 家"],[8,260,"听 涛 轩"],[271,-101,"临 湖 镖 行"]]:
		var y=relief(a[0],a[1])
		var x=a[0]
		var n=a[1]
		for side in [-1.,1.]:
			l.add(x+side*6,n,.32,8.,y+5.,y,"wall")
			l.add(x+side*3.9,n-4.,.3,.3,y+5.,y,"post")
			l.lamp(x+side*4.65,n-4.42,y+3.38)
			l.deco("table",x+side*3,n-1.2,y)
		l.add(x,n+4.,12.3,.31,y+5.,y,"wall")
		l.add(x,n,13.9,10.,y+5.,y+4.75,"roof","",false,1.78)
		l.deco("counter",x,n+2.5,y)
		l.signboard(a[2],x,n-4.44,y+3.65)
	for a in [[-212,94],[-79,-90],[261,-176],[370,115],[186,234],[-100,264]]:
		var y=relief(a[0],a[1])
		l.deco("pagoda",a[0],a[1],y,0.,1.36)
		l.add(a[0],a[1],5.5,5.5,y+17.,y,"hidden")
	rampart(l,0,358.,111.,189.,[[150,5.4]],26.)
	for side in [-1.,1.]:
		tower(l,150+side*39.,358,32.55)
		for k in range(5):l.deco("flag",150+side*(6.2+k*4.),355.,32.55,.5,1.23,"red")
	l.signboard("雁 回 关",150,355.6,31.88)
	# A branching pier and a low wooden causeway through the reed islands.
	deck(l,26,-140,4.6,68.)
	deck(l,15,-165,35.,7.)
	deck(l,26,-195,4.6,40.)
	deck(l,47,-220,48,4.)
	for x in [12.,24.]:
		l.deco("pole",x,-162.4,.09)
		l.lamp(x+.46,-162.4,2.61)
	for n in [-185,-169,-148,-124]:
		l.deco("flag",24.21,n,.09,0.,1.18,"blue")
	# A chain of timber landings leads to the lake pavilion.
	deck(l,60,-165,59,2.9)
	deck(l,90,-165,16.,14.)
	for sx in [-1.,1.]:
		for sn in [-1.,1.]:
			l.add(90.+sx*4.15,-165.+sn*3.77,.41,.41,4.45,.09,"post","",false)
			l.lamp(90.+sx*4.3,-165.+sn*3.89,3.23)
	l.add(90.,-165.,12.45,11.02,4.61,4.21,"roof","",false,2.78)
	l.add(90.,-165.,7.79,6.33,7.01,6.68,"roof","",false,2.1)
	l.deco("table",90.,-165.,.09)
	for x in [39.,56.,73.]:
		for n in [-166.34,-163.66]:
			l.deco("pole",x,n,.09)
			l.lamp(x+.43,n,2.66)
	for x in [118.,161.]:
		deck(l,x,-93.,14.,28.)
		l.deco("pagoda",x,-98.,.09,0.,1.35)
		l.add(x,-98.,5.5,5.5,17.,.09,"hidden")
	for x in [48.,72.]:
		deck(l,x,225,7.,15.)
		l.deco("fishing",x+1.2,227,.09)
	for x in [-60.,179.]:
		deck(l,x,-135.,13.,5.5)
	for x in [22,166,109]:
		deck(l,x,-104.,7.,12.)
	for a in [[60,211],[60,254]]:
		var b=l.add(a[0],a[1],23.,4.42,.01,-.4,"stone","",false)
		l.bridges.append(b)
	for x in [26.,150.]:
		for n in [-51.,176.,193.,245.]:
			l.deco("pole",x+3.3,n)
			l.lamp(x+3.76,n,2.56)
	for n in [309.,329.,368.,382.,395.]:
		for side in [-1.,1.]:
			var x=150.+side*4.9
			l.deco("flag",x,n,relief(x,n),.26,1.62,"red")
	for spot in STOPS:
		l.places[spot[1]]=l.at(spot[2],spot[3],relief(spot[2],spot[3]))
	# Keep outlying areas navigable while varying the silhouette of the forests.
	var rng=RandomNumberGenerator.new()
	rng.seed=12831
	for i in range(1190):
		var x=rng.randf_range(l.WEST,l.EAST)
		var n=rng.randf_range(l.SOUTH,l.NORTH)
		var v=l.at(x,n)
		if l.is_river(v) or (x> -61 and x<215 and n> -60 and n<185):continue
		if minf(absf(x-150),absf(x-26))<5. or absf(n-40)<5. or absf(n-126)<4.:continue
		if absf(x-48.)<6. and absf(n-225.)<10.:continue
		if absf(x-72.)<6. and absf(n-225.)<10.:continue
		if absf(x+214)<12. and n>15. and n<80.:continue
		if (absf(x-269)<11. and absf(n-63)<9.) or (absf(x+87)<11. and absf(n+97)<9.) or (absf(x-8)<11. and absf(n-260)<10.) or (absf(x-271)<11. and absf(n+101)<9.):continue
		if x>116 and x<185 and n>320:continue
		var y=relief(x,n)
		if l.ground(v,y+24.)[0]>y+.3:continue
		l.deco("pine" if i%3==0 or n>257 else "tree",x,n,y,x*.74,rng.randf_range(1.1,2.6))
