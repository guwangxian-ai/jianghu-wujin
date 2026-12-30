extends RefCounted
## Directional film accents are measured from the animated limb. Sweeps and
## thrusts leave different footprints even with the same timing. Draw only;
## this object never changes an actor, samples RNG, or chooses a victim.
const Pose=preload("res://view/h_pose.gd")
const UP=Vector3.UP
const ICE=Color("9adde4")
const JADE=Color("54c9b3")
const SWIRL=Color("4ba2d3")
const INK=Color("31445d")
const SNOW=Color("f7f5dc")
const SUN=Color("fdb951")
const FLAME=Color("e2652b")
const EARTH=Color("825f4d")
const SPARK=Color("ffe8b6")
const CLOTH=Color("79929c")
const HAZE=Color("e8d5a6")
const ASH=Color("817b74")
const TILE=Color("515d70")
const WOOD=Color("755746")
const SAND=Color("dbb77d")
const BLOOM=Color("cefaff")
var trail=[]
var frame_id=-1
var last_move=""
var origin=Vector3.ZERO

func clear():
	trail.clear()
	frame_id=-1
	last_move=""

func paint(f):
	var p=f.g.p
	var tick=f.g.s.tick
	var move=p.get("h_move","")
	var debug=f.g.debug
	var clean=f.g.config.get("clean_fx",false)
	var show=not clean and f.g.config.get("trail",true)
	if frame_id!=tick:
		if origin.distance_squared_to(p.pos)>11.:trail.clear()
		if not move.is_empty() and p.get("h_length",0)>0:
			var pose=Pose.visual(p,tick)
			var xf=Transform3D(Pose.local_frame(p),p.pos)
			var line=[xf*pose.root,xf*pose.tip]
			var attack_t=p.h_frame-p.h_wind
			if show and attack_t>=-3 and attack_t<p.h_active+2 and pose.id!=13:
				var tap=last_move==move and not trail.is_empty() and p.h_frame>trail[-1].frame
				if not tap and not trail.is_empty():trail[-1].end=true
				trail.append({"a":line[0],"b":line[1],"d":p.school_h,"t":tick,"end":false,"frame":p.h_frame,"big":pose.id>=12,"wide":pose.sweep})
				if trail.size()>20:trail.pop_front()
		while not trail.is_empty() and tick-trail[0].t>9:trail.pop_front()
		frame_id=tick
		last_move=move
		origin=p.pos
	if show:
		for i in range(1,trail.size()):
			var a=trail[i-1]
			var b=trail[i]
			if a.end or b.t-a.t>4:continue
			var age=(tick-a.t)/float(10 if b.big else 7)
			var fade=maxf(.0,1.-age*age)
			if fade<.02:continue
			var family=b.d
			var dark=[INK,FLAME,SWIRL][family]
			var hue=[ICE,SUN,JADE][family]
			var thickness=(.074 if b.big else .044)*fade
			var lip=.54 if b.wide else .33
			if family==1:lip=.95
			var inner1=a.b.lerp(a.a,lip)
			var inner2=b.b.lerp(b.a,lip)
			# Each strip is bound to consecutive physical blade segments.
			f.ribbon(a.b,b.b,inner2,inner1,dark,.46*fade)
			f.ribbon(a.b,b.b,b.b.lerp(inner2,.32),a.b.lerp(inner1,.32),hue,fade*.73)
			f.streak(a.b,b.b,thickness*1.95,hue,fade*.51)
			f.streak(a.b,b.b,thickness,SNOW,fade)
			if b.big or b.wide:
				f.streak(inner1,inner2,thickness*.54,hue,fade*.7)
			if family==0 and f.g.s.rain>.28 and f.g.config.detail:
				var t=(tick-b.t)/60.
				var vector=(b.b-a.b).limit_length(.52)
				var q=b.b+vector*t*11.+UP*(.97*t-6.8*t*t)
				f.streak(q-vector*.21,q,.016*fade,BLOOM,fade*.85)
	if not move.is_empty() and p.get("h_length",0)>0:
		var anchors=Pose.weapon(p)
		if debug:debug_line(f,anchors,ICE)
		if not clean and move in ["S13","P13","L13"]:wind_up(f,p,anchors)
		if not clean and not f.g.s.has("i_waves") and move in ["P14","P15"] and p.h_frame>=p.h_wind:
			palm_front(f,p)
		if show and p.school_h==0 and move!="S13" and p.h_frame>=p.h_wind-2 and p.h_frame<=p.h_wind+4:
			var posed=Pose.visual(p,tick)
			var tip=p.pos+Pose.local_frame(p)*posed.tip
			var edge=Pose.local_frame(p)*posed.edge
			var glow=1.-smoothstep(1.,5.,float(p.h_frame-p.h_wind))
			f.streak(tip-edge*.83,tip,.063*glow,ICE,.79*glow)
			f.streak(tip-edge*.75,tip,.024*glow,SNOW,glow)
			glint(f,tip,edge,.16*glow,BLOOM,.83*glow)
		if not clean and move in ["S14","S15","L16","P14","P15"]:glint(f,anchors[1],anchors[0].direction_to(anchors[1]),.084,SNOW,.85)
	if debug:
		for a in f.g.n.values():
			if not a.active or not a.attacking or a.pos.distance_squared_to(p.pos)>64.:continue
			if a.attack in ["cut","thrust","stab","cleave"]:debug_line(f,Pose.enemy(a),FLAME)

func debug_line(f,anchors,color):
	f.air.orb(anchors[0],.091,color,"bead")
	f.air.beam(anchors[0],anchors[1],.031,color,"mark")
	f.air.orb(anchors[1],.106,SNOW,"bead")

func glint(f,q,axis,size,color,alpha):
	var cross=axis.cross(f.view_dir).normalized()
	for k in [-1.,1.]:
		f.streak(q+axis*size*k,q,size*.19,color,alpha)
		f.streak(q+cross*size*k*.64,q,size*.16,color,alpha)

func wind_up(f,p,anchors):
	var t=p.h_frame/60.
	var phase=clampf(t*4.0,.0,1.)
	if p.school_h==0:
		# Cold glint descends from guard to tip, leaving the incoming blade visible.
		var at=anchors[0].lerp(anchors[1],smoothstep(.0,.73,fposmod(t*1.93,1.)))
		glint(f,at,anchors[0].direction_to(anchors[1]),.18,ICE,.94)
		return
	if p.school_h==1:
		var at=anchors[1]
		var d=p.dir
		var w=d.cross(UP)
		for i in range(3):
			var base=at+w*(.21-i*.14)+d*.32
			var phase0=fposmod(t*1.47+i*.35,1.)
			var before=base
			for j in range(8):
				var k=j/8.
				var h=.17+.58*k*(1.-phase0)
				var bend=(UP*cos(i*2.4+9.*t+3.*k)+w*sin(i*2.4+9.*t+3.*k))*h
				var here=base+bend-d*k*.33
				f.streak(here,before,.032*(1.-k),SUN if i!=1 else SNOW,.9*phase)
				before=here
		for i in range(2):
			f.arc(p.pos+UP*.08,d,1.32-.47*phase,5.3*t+i*PI,2.63,.24*phase,.022,EARTH,SUN,.61,15)
	else:
		for i in range(3):
			f.arc(p.pos+UP*(.16+i*.34),p.dir,.51+i*.22,10.*t+i*2.,2.67,.106,.16,INK,JADE,.59,14)

func palm_front(f,p):
	# Follow the advancing pressure wave while the dragon itself waits for
	# contact. Streaks start at the palm heel and never extend past cover.
	var from=p.pos+UP*1.02+p.dir*1.03
	var r=minf(9.,(1+p.h_frame-p.h_wind)*.5)
	if r<1.16:return
	var dist=f.g.land.trace(from,from+p.dir*(r-1.),.02)*(r-1.)
	var side=p.dir.cross(UP)
	var fade=1.-smoothstep(5.5,8.9,dist)
	if fade<.01 or dist<.09:return
	for i in range(7):
		var direction=side*cos(2.4*i+f.clock*11.)+UP*sin(2.4*i+f.clock*11.)
		var start=from+direction*.127
		var end=from+p.dir*dist+direction*minf(.72,.19*dist)
		f.streak(start,end,.071*fade,SUN,.81*fade)
		f.streak(start,end,.026*fade,SNOW,.67*fade)
	f.styles.ring(f,from+p.dir*dist,p.dir,.15+minf(.73,.24*dist),.079,SUN,.53*fade,18)

func contact(f,e,u):
	var steel=e.kind in ["clash","spark","parry","nine"]
	var heavy=e.kind in ["impact","crack","finisher","peak","crash"]
	var cold=e.kind in ["nine","parry"]
	var strength=.62 if e.kind=="spark" else (1.38 if cold else 1.)
	var t=e.life*u
	var center=e.q-f.view_dir*.089
	var side=e.dir.cross(UP)
	var fade=1.-u
	if steel:
		var bright=BLOOM if cold else SPARK
		var color=ICE if cold else SUN
		var count=(19 if cold else 10) if f.g.config.detail else 6
		for i in range(count):
			var tangent=side*(1. if i%2 else -1.)*(3.2+2.1*sin(i*.67))+UP*(1.84+sin(i*2.03)*2.6)
			tangent+=e.dir*(sin(i*8.4)*2.37+.94)
			var at=center+tangent*(t*strength+.012)-UP*7.36*t*t
			var from=at-tangent*(.05*fade)
			f.streak(from,at,(.021 if i%3 else .038)*fade,color,fade)
			if i%2==0:f.air.beam(at,at.lerp(from,.56),.021*fade,bright,"mark")
		var cutline=(side+UP*.57).normalized()
		if u<.46:glint(f,center,cutline,.82*strength*(1.-u/.46),bright,.99)
		if cold:
			for sign_dir in [-1.,1.]:
				var end=center+cutline*sign_dir*(.22+u*1.82)
				f.streak(end,center,.031*fade,bright,fade)
			f.styles.ring(f,center,f.view_dir,.047+sqrt(u)*.75,.048*fade,ICE,.8*fade,23)
			if e.kind=="nine":
				for k in range(3):
					var axis=cutline.rotated(f.view_dir,k*.057)
					f.streak(center-axis*1.41*fade,center+axis*.78*fade,.059*fade,BLOOM,.79*fade)
	elif e.kind=="crash":scatter(f,e,t)
	else:
		# Cloth, dust and spray leave the struck face; only steel flashes.
		var wet=f.g.s.rain>.28 and not f.g.land.shelter(center)
		var size=1.27 if heavy else .71
		var sword_hit=e.move.begins_with("S")
		var tone=ICE if wet or sword_hit else (HAZE if heavy else CLOTH)
		if sword_hit:
			# A clean sliver of reflected light at the entry point. No
			# shower of gold sparks on cloth; keep those for steel.
			var slant=(side*.94+UP*.49).normalized()
			var core=center-e.dir*.091
			var burst=1.-smoothstep(.13,.88,u)
			glint(f,core,slant,.52*burst,SNOW,burst)
			for k in [-1.,1.]:
				var tip=core+slant*k*(.25+.52*sqrt(u))
				f.streak(tip,core,.056*fade,ICE,fade*.84)
				f.streak(tip,core,.019*fade,SNOW,fade)
			for i in range(5):
				var ray=(side*float(i%2*2-1)+UP*(.3+sin(3.9*i))-.4*e.dir).normalized()
				var lens=core+ray*(.11+u*.68)
				f.streak(lens,lens+ray*.16*fade,.019*fade,SNOW,fade)
		var count=(14 if heavy else 6) if f.g.config.detail else 5
		for i in range(count):
			var ray=(e.dir*(2.47+sin(i)*1.27)+side*sin(i*2.31)*2.59+UP*(.45+cos(i*3.57)*2.56))*size
			var point=center+ray*(t+.016)-UP*5.9*t*t
			f.streak(point-ray*.039,point,(.021 if wet else .045)*fade,tone,fade*.81)
			if wet:f.air.orb(point,.048*fade,BLOOM,"bead")
		if heavy:
			f.styles.ring(f,center,e.dir,.15+sqrt(u)*.77,.13*fade,HAZE,.35*fade,17)
			for k in [-1.,1.]:
				var end=center+(side*k+UP*.37).normalized()*(.36+u*.93)
				f.streak(end,center,.071*fade,SNOW,.74*fade)
	if f.g.s.scene==19 and e.q.y>3.88:roof(f,e,t)

func scatter(f,e,t):
	var at_inn=f.g.s.scene in [18,21] or e.q.distance_squared_to(Vector3(28,1,-32))<100.
	var u=clampf(t/e.life,.0,1.)
	var floor_y=f.g.land.ground(e.q,e.q.y+.12)[0]
	for j in range(16 if f.g.config.detail else 7):
		var velocity=Vector3(sin(j*2.38)*2.9,1.2+sin(j*.83)*1.5,cos(j*2.38)*2.3)+e.dir*1.68
		var at=e.q+velocity*t-UP*8.6*t*t
		if at.y<floor_y+.046:at.y=floor_y+.046+.084*absf(sin(17.*t+j))*maxf(0.,1.-u)
		var axis=Basis(UP,2.*j+t*5.)*Basis(Vector3.RIGHT,(j+9.)*t)
		var size=1.-smoothstep(.7,1.,u)
		if at_inn and j==0:
			f.air.append("taper",at,Vector3(.20,.12,.20)*size,SNOW,axis*Basis(Vector3.RIGHT,PI))
			f.air.append("hoop",at+axis.y*.057,Vector3(.164,.045,.164)*size,INK,axis)
		elif at_inn and j<3:
			f.air.beam(at-axis.x*.171,at+axis.x*.171,.022*size,WOOD)
		else:
			f.air.cube(at,Vector3(.039,.046,.17+fmod(j*.43,.27))*size,HAZE if j%3 else EARTH,axis)

func roof(f,e,t):
	# Loose tiles slide down the actual roof gradient rather than orbiting a fixed point.
	var land=f.g.land
	var q=e.q
	var base=land.ground(q,q.y+.06)[0]
	if base<3.1 or absf(base-q.y)>2.5:return
	var slope=land.ground(q+Vector3.BACK*.21,base+.3)[0]-land.ground(q-Vector3.BACK*.21,base+.3)[0]
	var slope_dir=Vector3.FORWARD if slope>.0 else Vector3.BACK
	for j in range(4 if f.g.config.detail else 2):
		var v=e.dir.rotated(UP,(j-1.5)*.69)*(1.76+.4*j)+slope_dir*t*4.6
		var at=q+v*t
		var floor_y=land.ground(at,base+.41)[0]
		var fall=base+.069+t*(1.26+.27*j-8.*t)
		at.y=maxf(fall,floor_y+.047)
		var size=(1.-smoothstep(.58,1.,t/e.life))*.82
		f.air.cube(at,Vector3(.116,.045,.221)*size,TILE,Basis(UP,j)*Basis(Vector3.RIGHT,t*(13.+j)))
		f.streak(at+UP*.13,at-v*.09-UP*t*.24,.023*size,BLOOM,.81)

func whirlwind(f,e,u):
	var t=e.t
	var color=JADE if e.move=="L15" else SWIRL
	var duration=e.life
	var at=e.q+UP*.86
	var fade=1.-smoothstep(.16,1.,u)
	var direction=1. if e.move=="L14" else -1.
	if e.move=="L16":
		for i in range(3):
			var radius=.21+sqrt(u)*(i*.45+1.18)
			f.arc(e.q+UP*.124,e.dir,radius,u*2.7+i*2.1,3.6,.29*fade,.09,INK,JADE,.91*fade,18)
		if f.g.s.scene==19:roof(f,e,u*duration)
	else:
		for i in range(3):
			var phase=direction*(u*8.+i*2.1)
			var radius=.58+sqrt(u)*(.49+.23*i)
			f.arc(at+UP*(i*.25-.42),e.dir,radius,phase,direction*2.91,.21*fade,.29,color,BLOOM,.84*fade,16)
	for i in range(13):
		var ray=e.dir.rotated(UP,i*2.4+u*4.1)
		var tip=e.q+ray*(.53+u*1.37)+UP*(.14+u*(.4+fposmod(t+i*2.193,1.17)))
		f.streak(tip-ray*.28-UP*.17,tip,.043*fade,BLOOM,.94*fade)

