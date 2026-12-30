extends RefCounted
## Render-only. The strand follows the simulated weapon or travelling front.
## Afterimages are snapshots of the player's joints; they never choose targets.
const Pose=preload("res://view/h_pose.gd")
const UP=Vector3.UP
const ICE=Color("59e2ff")
const SKY=Color("2471ce")
const MILK=Color("f3ffff")
const AQUA=Color("44ffcb")
const SUN=Color("ffca4d")
const PAPER=Color("fff3ce")
const TEAL=Color("117aa1")
const EMBER=Color("ff5515")
const DARK=[SKY,EMBER,TEAL]
const MID=[ICE,SUN,AQUA]
const BRIGHT=[MILK,PAPER,MILK]
var last_tick=-1
var echoes=[]
var cuts=[]

func clear():
	last_tick=-1
	echoes.clear()
	cuts.clear()

func paint(f):
	var p=f.g.p
	var tick=f.g.s.tick
	var clean=f.g.config.get("clean_fx",false)
	var detail=f.g.config.detail
	var trails=f.g.config.get("trail",true)
	var id=p.get("h_id",0)
	var new_frame=tick!=last_tick
	if new_frame:
		last_tick=tick
		while echoes and (tick-echoes[0].tick>10 or p.pos.distance_squared_to(echoes[0].pos)>35.):echoes.pop_front()
		while cuts and tick-cuts[0].tick>12:cuts.pop_front()
	if not clean and id>0 and p.h_move!="":
		var school=p.school_h
		var phase=p.h_frame-p.h_wind
		var attacking=phase>=0 and phase<=p.h_active+3
		if new_frame and trails and phase>=-4 and phase<p.h_active+3 and id!=13 and p.h_active>0 and not p.charging:
			if detail and id in [2,3,4,5,8,9,12,14,15,16,17,19,20]:
				remember(p,tick)
			if attacking and (cuts.is_empty() or cuts[-1].start!=p.h_start):
				cuts.append({"start":p.h_start,"tick":tick,"id":id,"school":school,"pos":p.pos,
					"dir":p.dir,"side":p.h_side,"beat":p.get("i_strike",0)})
				if cuts.size()>4:cuts.pop_front()
		if id in [13,14,15,16]:signature(f,p,school,id,phase)
		elif id>=17 or id==11 or p.charging:focus(f,p,id,school,phase)
		if id in [9,16,20] and p.ground and phase>=-1 and phase<13:
			landing(f,p,school,clampf((phase+1.)/13.,0.,1.),id==16)
	if clean or not trails:
		echoes.clear()
		cuts.clear()
	else:
		for snapshot in echoes:
			var age=tick-snapshot.tick
			if age>1 and snapshot.pos.distance_squared_to(p.pos)>.026:shadow(f,snapshot,age*.1)
		for cut in cuts:stroke(f,cut,(tick-cut.tick)/12.)
	# Only pressure fronts in flight remain visible in reduced-effects mode.
	var waves=f.g.s.get("i_waves",[])
	var dragon_drawn=false
	var light=null
	var brightness=f.light_power
	for i in range(waves.size()-1,-1,-1):
		var w=waves[i]
		if w.pos.distance_squared_to(p.pos)>1024.:continue
		if w.school==0:blade_wave(f,w,detail and not clean)
		elif w.school==1:
			palm_wave(f,w,detail and not clean)
			if not clean and not dragon_drawn and w.move in [14,15]:
				dragon_drawn=f.styles.dragon.front(f,w)
		else:wind_wave(f,w,detail and not clean)
		if not clean and detail and not f.g.config.get("reduce_flash",false):
			var strength=(1.81 if w.move in [14,15,16] else .89)*sin(PI*clampf(float(w.age+1)/w.life,.0,1.))
			if strength>brightness:
				brightness=strength
				light=w
	# One shared light follows the strongest pressure front between impacts.
	# Don't add a light per projectile or overpower the dragon's warmer glow.
	if light!=null and not dragon_drawn:
		f.lamp.position=light.pos
		f.lamp.light_color=MID[light.school]
		f.lamp.omni_range=2.+light.radius
		f.lamp.light_energy=brightness
		f.lamp.visible=true

func remember(p,tick):
	if not echoes.is_empty():
		if tick-echoes[-1].tick<3 or p.pos.distance_squared_to(echoes[-1].pos)<.026:return
	var hp=Pose.visual(p,tick)
	if not hp.has("left_wrist"):return
	var basis=Pose.local_frame(p)
	var xf=Transform3D(basis,p.pos)
	var chest=hp.center+hp.torso.y*.47
	var shoulder=hp.torso.x*.222
	var hip=hp.pelvis.x*.112
	var points=PackedVector3Array([hp.skull,hp.center,chest,chest+shoulder,hp.elbow,hp.wrist,
		chest-shoulder,hp.left_elbow,hp.left_wrist,hp.center+hip,hp.knee,hp.ankle,
		hp.center-hip,hp.left_knee,hp.left_ankle,hp.tip])
	echoes.append({"tick":tick,"pos":p.pos,"limbs":xf*points,"family":p.school_h})
	if echoes.size()>3:echoes.pop_front()

func shadow(f,s,u:float):
	var pts=s.limbs
	var hue=MID[s.family]
	var opacity=.38*(1.-u*u)
	# Project each limb in the camera plane, preserving the 3D depth of its ends.
	silhouette(f,pts[1],pts[2],.217,.253,hue,opacity)
	silhouette(f,pts[0]-UP*.145,pts[0]+UP*.143,.151,.127,hue,opacity)
	for i in [3,6,9,12]:
		var w=.083 if i<9 else .104
		silhouette(f,pts[i],pts[i+1],w,w*.88,hue,opacity)
		silhouette(f,pts[i+1],pts[i+2],w*.88,w*.6,hue,opacity)
	if s.family==0:f.streak(pts[5],pts[15],.042,MILK,opacity*1.84)
	f.streak(pts[3],pts[6],.06,BRIGHT[s.family],opacity)
	f.streak(pts[2],pts[2].lerp(f.g.p.pos+UP*1.22,.76),.038,hue,opacity)

func silhouette(f,a:Vector3,b:Vector3,ra:float,rb:float,hue:Color,alpha:float):
	var n=(b-a).cross(f.view_dir).normalized()
	f.ribbon(a+n*ra,b+n*rb,b-n*rb,a-n*ra,hue,alpha,.52)
	f.ribbon(a+n*ra,b+n*rb,b+n*rb*.65,a+n*ra*.65,MILK,alpha)

# A travelling blade bows back from the centre. The fine edge, the dark
# trailing stroke and a few interrupted glints have separate tapers.
func crescent(f,q:Vector3,d:Vector3,span:Vector3,r:float,width:float,family:int,alpha:float,steps:int):
	if alpha<.025:return
	var edge=BRIGHT[family]
	var mid=MID[family]
	var dark=DARK[family]
	var normal=d.cross(span)
	var slant=-d+normal*.39
	var prev=Vector3.ZERO
	var last=Vector3.ZERO
	for i in range(steps+1):
		var x=2.*i/float(steps)-1.
		var k=1.-x*x
		var point=q+span*r*x-d*(r*.55*x*x)
		var back=point+slant*(width*k)
		if i>0:
			var opacity=alpha*(.55+.45*k)
			f.ribbon(prev,point,back,last,dark,opacity*.89)
			f.ribbon(prev,point,point.lerp(back,.58),prev.lerp(last,.58),mid,opacity)
			f.ribbon(prev,point,point.lerp(back,.145),prev.lerp(last,.145),edge,opacity,.87)
			if steps>=14 and (x<-.38 or (x>.08 and x<.72)):
				f.ribbon(last,back,back-slant*.041,last-slant*.041,mid,opacity*.82)
		prev=point
		last=back

func blade_wave(f,w,detail):
	var d=w.dir.normalized()
	var side=d.cross(UP if absf(d.y)<.95 else Vector3.RIGHT).normalized()
	var m=w.move
	var late=1.-smoothstep(.75,1.,float(w.age)/maxi(1,w.life))
	var wide=m in [11,15,18]
	var fade=.27+.73*late
	var q=w.pos
	if m==20:
		# Physical sword rain. The point, rather than the hilt, marks the front.
		var blade=side.rotated(d,sin(w.index*4.2)*.55)
		var length=(.78+.18*sin(w.index*1.7))*(.74+.26*late)
		var base=q-d*(length*1.24)
		f.styles.sword(f,base,d,blade,length,fade)
		f.streak(base-d*1.53,base,.111,SKY,fade*.71)
		f.streak(base-d*1.21,base,.042,MILK,fade)
		if detail:f.streak(base+blade*.11-d*.84,q,.021,ICE,fade*.9)
		return
	var tilt=.22*w.side
	match m:
		7,9:tilt=1.34*w.side
		14:tilt=.90*sin(w.index*2.33+.9)*w.side
		15:tilt=.68
		18:tilt=.63 if w.index%2==0 else -.63
		3,8,19:tilt=-.43*w.side
	var radius=clampf(w.radius,.55,3.8)
	var width=clampf(radius*.39,.27,1.12)*(.57+.43*fade)
	var span=side.rotated(d,tilt)
	crescent(f,q,d,span,radius,width,0,fade,18 if wide and detail else 10)
	if m==15 and w.index==0:
		crescent(f,q-d*.137,d,side.rotated(d,-tilt),radius,width,0,.93*fade,18 if detail else 10)
		if detail:f.styles.ring(f,q-d*.2,d,radius*.64,.11,ICE,.4*fade)
	if not detail:return
	for i in range(7 if wide else 3):
		var x=sin(i*9.94+.52)
		var u=fposmod(w.age*.071+i*.46,1.)
		var at=q+span*radius*x-d*radius*(.55*x*x+.91*u)+d.cross(span)*.24*sin(3.3*i+u)
		f.streak(at-d*(.43+.42*u),at,.029*(1.-u),MILK,fade*.9)

func palm_wave(f,w,detail):
	var d=w.dir.normalized()
	var q=w.pos
	var super_palm=w.move in [14,15]
	var r=clampf(w.radius,.53,3.45)
	var fade=(1.-smoothstep(.72,1.,float(w.age)/maxi(1,w.life)))*(.34+.66*smoothstep(.0,3.,w.age))
	var side=d.cross(UP if absf(d.y)<.95 else Vector3.RIGHT).normalized()
	var core=.65+.05*sin(w.age*.42)
	f.styles.ring(f,q,d,r*.96,.19*r,SUN,.59*fade,21 if detail else 11)
	f.styles.ring(f,q-d*.095,d,r,.035*r,PAPER,.91*fade,21 if detail else 11)
	if not detail:return
	f.styles.ring(f,q-d*.46,d,r*core,.09*r,EMBER,.69*fade,17)
	for i in range(11 if super_palm else 6):
		var axis=side.rotated(d,i*2.4+w.age*.07)
		var a=q+axis*r*.90
		var b=q+axis.rotated(d,.37)*r*.6-d*(.61+.38*sin(i*1.19)+r*.28)
		f.streak(b,a,.063,SUN,fade)
		f.streak(b.lerp(a,.33),a,.031,PAPER,fade)

func wind_wave(f,w,detail):
	var d=w.dir.normalized()
	var side=d.cross(UP if absf(d.y)<.95 else Vector3.RIGHT).normalized()
	var r=clampf(w.radius,.57,3.2)
	var fade=1.-smoothstep(.81,1.,float(w.age)/maxi(1,w.life))
	if w.move in [9,16,20] and w.index>0:fade*=.42+.58*smoothstep(.0,3.,w.age)
	var sweep=side.rotated(d,w.side*.44+w.age*.13)
	crescent(f,w.pos,d,sweep,r,r*.44,2,fade,12)
	if not detail:return
	var axis=side
	for j in range(2):
		var prev=w.pos
		for i in range(11):
			var t=i*.1
			axis=side.rotated(d,PI*j+w.age*.23+t*3.3)
			var q=w.pos+axis*r*(1.-.47*t)-d*r*t
			if i>0:f.streak(prev,q,.105*(1.-t),AQUA if j==1 else MILK,.86*fade)
			prev=q

# Keep a short, world-anchored record of the cast. This paints the part of the
# cut between the planted foot and the travelling front, including on a miss.
func stroke(f,c,u:float):
	var family=c.school
	var id=c.id
	var d=c.dir
	var s=d.cross(UP)
	var q=c.pos+UP*(.95 if family==2 else 1.14)
	var big=id>=13 and id<=16
	var fade=1.-smoothstep(.07,.97,u)
	if fade<=.01:return
	var r=(1.41 if family==0 else 1.06)+.40*sqrt(u)
	var edge=BRIGHT[family]
	var mid=MID[family]
	var dark=DARK[family]
	var side=c.side
	if id in [4,6,8,12] or family==2 and id in [14,17,18,19]:
		var turn=side*(.76+u*1.59)
		var radius=r*(1.24 if big else 1.)
		f.arc(q,d,radius,turn-side*2.78,side*3.94,.43*fade,.43*side,dark,mid,.86*fade,18)
		f.arc(q+UP*.047,d,radius+.023,turn-side*1.87,side*2.87,.104*fade,.318*side,mid,edge,fade,13)
		if f.g.config.detail:
			f.arc(q-UP*.23,d,radius*.82,turn-side*2.91,side*1.98,.21*fade,.51*side,dark,mid,.76*fade,13)
	elif id in [7,9,16,20]:
		var v=1. if id==7 else -1.
		var tangent=(UP*v+s*side*.32).normalized()
		crescent(f,q+d*r*.88+UP*v*(u-.5)*.43,d,tangent,1.22,.46*fade,family,fade,12)
		for i in range(4):
			var from=q+s*side*(.42*sin(i*1.67))+d*(.41+i*.21)
			var tip=from+tangent*(.4+u*.91)
			f.streak(from-tangent*.74,tip,.059*fade,mid,fade)
	elif family==0 and id in [14,15]:
		var phi=sin(c.beat*2.24+.81)*1.08
		var axis=s.rotated(d,phi)
		var center=q+d*1.16+UP*sin(c.beat*3.6)*.17
		var span=(2.43 if id==15 else 1.63)+.53*u
		for k in [-1.,1.]:
			var tip=center+axis*k*span
			var flank=axis.cross(d).normalized()*k
			f.ribbon(tip,center,center+flank*.34*fade,tip,SKY,fade)
			f.streak(tip,center,.111*fade,ICE,fade)
			f.streak(tip,center,.041*fade,MILK,fade)
	elif id in [3,11,18]:
		var axis=s.rotated(d,side*(.19 if id==11 else -.42))
		crescent(f,q+d*r,d,axis,r*.82,.31*fade,family,fade,12)
	else:
		# A sharp thrust gets a short wake and a contracting sheath of air.
		var length=r*(1.16 if id in [2,5,17,19] else .94)
		var src=q+d*.31
		var tip=q+d*length
		var radius=(.64 if family==1 else .37)+.35*u
		if id in [1,2,5,10,17,19]:
			f.styles.ring(f,tip-d*.29,d,radius,.094*fade,mid,.81*fade,16)
		for i in range(7 if f.g.config.detail else 4):
			var v=s.rotated(d,2.4*i+u*1.21)*radius
			var end=tip+v*.53
			f.streak(src+v,end,.051*fade,mid,fade)
			if i%2==1:f.streak(src+v*.91,end,.027*fade,edge,fade)

func focus(f,p,id,family,phase):
	var t=clampf(float(p.h_frame)/maxi(p.h_wind,1),0.,1.)
	if p.charging:t=clampf(p.charge/.4,.0,1.)
	var fade=1.-smoothstep(.0,.16,phase/60.)
	if fade<.04:return
	var axis=p.dir
	var right=axis.cross(UP)
	var at=Pose.weapon(p)[1]
	var mid=MID[family]
	var edge=BRIGHT[family]
	var r=.21+.16*(1.-t)
	for i in range(6):
		var v=right.rotated(axis,i*2.4+f.clock*5.)
		var near=at+v*r*.25
		f.streak(near+v*r,near,.069*t,mid,fade)
	f.air.orb(at,(.05+.133*t)*fade,edge,"bead")
	if id==18 and family==0 and phase<1:
		for i in [-1.,1.]:
			var q=p.pos+UP*(1.3+t*.35)+right*i*(.39+.31*t)
			f.styles.sword(f,q,(axis+right*i*.39+UP*(1.-t)).normalized(),right,t*.59,fade)
	if id in [17,19]:
		for i in [-1.,1.]:
			var start=p.pos+UP*(.9+.24*i)+right*i*.31
			f.streak(start-axis*(.63+t*1.43),start,.099*t,mid,fade)

func signature(f,p,family,id,phase):
	var d=p.dir
	var s=d.cross(UP)
	var time=f.clock
	var core=p.pos+UP*.93
	var casting=id==13
	var finish=id in [15,16]
	var fading=1.-smoothstep(.12,.36,phase/60.) if finish else 1.
	var open=smoothstep(.0,.8,float(p.h_frame+1)/maxi(1,p.h_length)) if casting else 1.
	var tint=MID[family]
	var edge=BRIGHT[family]
	if casting:
		for i in range(12 if f.g.config.detail else 7):
			var n=d.rotated(UP,2.4*i+open*1.8)
			var reach=1.86-.93*open
			var src=p.pos+n*reach+UP*(.13+.29*sin(i*1.8))
			var end=core+n*.39+UP*sin(i*2.18)*.46
			f.streak(src,end,.034+open*.031,tint,.87*open)
		var ground=p.pos+UP*.118
		for k in [-1.,1.]:
			f.arc(ground,d,1.68-.63*open,time*6.4+k*1.57,2.73,.39*open,.1,DARK[family],edge,.84*open,16)
	if family==0:
		# A crown of nine blades fans out. Each subsequent beat releases one.
		var fired=clampi(p.get("i_strike",1),1,9) if not casting else 0
		var fraction=clampf(p.h_frame/float(maxi(1,p.h_length)),0.,1.)
		if not finish:
			for i in range(9):
				var offset=(i-4)*.398
				var sequence=(i*5+1)%9
				if not casting and sequence<fired-1:continue
				var fire=smoothstep(.0,.81,fraction) if not casting and sequence==fired-1 else .0
				var ray=UP.rotated(d,offset)
				var normal=s.rotated(d,offset)
				var origin=p.pos+UP*1.25+ray*(.49+.57*open)-d*.42
				var tip=(ray*(1.1-open*.36)+d*(.64+fire)).normalized()
				var hilt=origin.lerp(core+d*1.37,fire)
				var scale=(.65+.089*sin(i+time*5.))*open*(1.-fire*.75)
				f.styles.sword(f,hilt,tip,normal,scale,open)
				if fire>.0:f.streak(origin,hilt,.089,MILK,.92)
		else:
			for i in [-1.,1.]:
				f.arc(core,d,1.36+1.24*(1.-fading),i*1.58+time*5.3,2.7,.37*fading,.73*i,SKY,ICE,.81*fading,17)
	elif family==1:
		for k in [-1.,1.]:
			var q=core+s*k*(.27+.17*(1.-open))+d*.63
			f.styles.ring(f,q,d,.15+.25*open,.123,SUN,.79*fading,15)
			for j in range(3):
				var v=s.rotated(d,time*k*16.+j*2.094)
				f.streak(q+v*.63-d*.69,q+v*.135,.084*open,PAPER,fading)
	else:
		# The vortex is open in front of the target. Only its outer filaments
		# surround the foot; the centre remains free to read the actual kick.
		var scale=(.47+.53*open)*fading
		for i in range(4):
			var dir=1. if i%2==0 else -1.
			var level=core+UP*(i*.44-.84)
			var radius=(.63+.24*i)*scale
			var start=dir*time*8.9+i*2.04
			f.arc(level,d,radius,start,dir*2.99,.33*scale,.43,TEAL,AQUA,.81*scale,15)
			f.arc(level+UP*.02,d,radius+.041,start,dir*2.74,.109*scale,.37,AQUA,MILK,.73*scale,12)
		for i in range(14 if f.g.config.detail else 7):
			var h=fposmod(i*.634+time*1.56,1.)
			var ray=d.rotated(UP,i*2.78+time*9.2)
			var point=p.pos+ray*(.64+.87*h)+UP*h*2.13
			f.streak(point-ray.cross(UP)*.33-UP*.27,point,.047*scale,edge,.84*scale)

func landing(f,p,family,u:float,big:bool):
	var reach=3.1 if big else 1.71
	var radius=.18+sqrt(u)*reach
	var fade=1.-u
	var center=p.pos+UP*.091
	f.arc(center,p.dir,radius,.0,TAU,.58*fade,.048,DARK[family],MID[family],fade,24)
	if not f.g.config.detail:return
	var wet=f.g.s.rain>.23
	for i in range(18 if big else 9):
		var ray=p.dir.rotated(UP,2.4*i)
		var at=center+ray*radius*(.68+.19*sin(i*1.31))+UP*4.*u*fade*(.51+.27*sin(i*7.23))
		var axis=Basis(UP,float(i))*Basis(Vector3.RIGHT,u*8.+i)
		f.air.cube(at,Vector3(.082,.058,.143)*fade,Color("536274") if wet else Color("b1a08e"),axis)
		f.streak(at-ray*.39,at,.039*fade,BRIGHT[family],fade)

