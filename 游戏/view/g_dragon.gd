extends RefCounted
## A travelling palm strike. The camera can orbit the same 3D coils, horns,
## talons and jaws that follow the simulation's advancing line of impact.
const UP=Vector3.UP
const GOLD=Color("ffab0d")
const EDGE=Color("ffeb7e")
const FIRE=Color("e64c09")
const RED=Color("a2310d")
const INK=Color("32130c")
const WHITE=Color("fffde1")

# Each coil is anchored to its distance behind the head. Don't keep growing
# the tail through the player once the dragon slows.
func spine(q:Vector3,dir:Vector3,side:Vector3,s:float,t:float,front:float)->Vector3:
	var bloom=smoothstep(1.2,4.4,s)
	var phase=(s-front)*.64+t*1.35
	var bend=sin(phase)*.94+sin(s*.46)*.34
	# Lift the head above the advancing shields. The last coil stays
	# behind the cheek so both the open jaw and the eye remain visible.
	var lift=smoothstep(-3.8,.0,s-front)*smoothstep(3.4,9.,front)
	var rise=1.02+(1.19+cos(phase*.94)*.47+sin(t*8.1)*.13)*bloom+.63*lift
	return q+dir*s+side*bloom*bend+UP*rise

func front(f,w)->bool:
	var origin=w.get("origin",w.pos-w.dir*w.age*w.get("speed",.54))
	var line=Vector3(w.dir.x,.0,w.dir.z).normalized()
	if line.length_squared()<.001:return false
	var distance=line.dot(w.pos-origin)
	if distance<2.06:return false
	var e={"dir":line,"q":origin-UP*1.02,"kind":"dragon_echo" if w.move==15 else "dragon"}
	var u=clampf(float(w.age)/maxi(1,w.life),.0,.97)
	coil(f,e,u*.88,w.age/60.,distance)
	return true

func draw(f,e,u:float):
	if e.reach<1.1:return
	coil(f,e,u,u*e.life,minf(e.reach,(1+f.g.s.tick-e.start)*.5))

func coil(f,e,u:float,t:float,front:float):
	if front<1.96:return
	var echo=e.kind=="dragon_echo"
	var side=e.dir.cross(UP)*(-1. if echo else 1.)
	var indoor=f.g.land.shelter(e.q+UP*.45)
	var height_scale=.42 if indoor else .89
	var size=(.18+.82*smoothstep(1.77,6.14,front))*(1.-smoothstep(.68,1.,u))
	size*=(.63 if indoor else 1.)*(.86 if echo else .76)
	if size<.018:return
	var alpha=1.-smoothstep(.56,.98,u)
	var tail=minf(front,maxf(1.52,front-7.47))
	tail=lerpf(tail,front,smoothstep(.58,1.,u))
	var head=spine(e.q,e.dir,side,front,t,front)
	head.y=e.q.y+.92+(head.y-e.q.y-.92)*height_scale
	var dir=(e.dir+side*(.37+cos(t*10.)*.093)+UP*(-.11+sin(t*10.)*.137)).normalized()
	var right=dir.cross(UP).normalized()
	var up=right.cross(dir)
	var basis=Basis(right,up,-dir)
	var rings=clampi(ceili((front-tail)*1.93),5,33) if f.g.config.detail else 16
	var sides=10 if f.g.config.detail else 8
	var previous=PackedVector3Array()
	var old=Vector3.ZERO
	var edge=Vector3.ZERO
	var old_side=side
	var old_width=0.
	for i in range(rings+1):
		var a=float(i)/rings
		var s=lerpf(tail,front,a)
		var q=spine(e.q,e.dir,side,s,t,front)
		var next=spine(e.q,e.dir,side,s+.08,t,front)
		q.y=e.q.y+.92+(q.y-e.q.y-.92)*height_scale
		next.y=e.q.y+.92+(next.y-e.q.y-.92)*height_scale
		var tangent=(next-q).normalized().slerp(dir,smoothstep(.91,1.,a))
		var across=tangent.cross(UP).normalized()
		var normal=across.cross(tangent)
		var width=(.064+.49*pow(a,.62))*(1.+.136*sin(a*14.4+t*6.))*size
		var ring=PackedVector3Array()
		for j in range(sides):
			var theta=TAU*j/sides
			var ray=normal*cos(theta)+across*sin(theta)
			ring.append(q+ray*width)
		if i>0:
			for j in range(sides):
				var k=(j+1)%sides
				var belly=absf((float(j)+.5)/sides-.5)
				var tint=(WHITE if echo else EDGE) if belly<.13 else (GOLD if belly<.29 else FIRE)
				var intensity=(.72+.14*cos(j*1.2+float(i%2)))*alpha
				f.ribbon(ring[j],ring[k],previous[k],previous[j],tint,intensity,.83)
				if belly>.13 and i%2==j%2:
					# A bright chevron at the trailing lip of each scale.
					var cusp=previous[j].lerp(previous[k],.5)
					cusp+=(cusp-old)*.28
					f.ribbon(ring[j],cusp,previous[j],ring[k],GOLD,.68*alpha)
					f.streak(ring[k],cusp,width*.064,WHITE,alpha)
			var ridge=ring[0]+normal*width*.83-tangent*(.51*size)
			f.ribbon(ring[0],ridge,ridge,previous[0],GOLD,alpha,.59)
			f.streak(ridge,ring[0],.084*size,EDGE,alpha)
			if i>1:
				f.streak(edge,ring[0],.061*size,WHITE,alpha)
				for k in [-1.,1.]:
					f.streak(old+old_side*k*old_width,q+across*k*width,.053*size,EDGE,alpha)
			if i==int(rings*.76) or i==int(rings*.38):
				for k in [-1.,1.]:
					claw(f,q,tangent,across*k,normal,width/.46,t)
		old_width=width
		old=q
		edge=ring[0]
		previous=ring
		old_side=across
	face(f,head,basis,size*(1.04+.43*smoothstep(2.8,9.,front)),alpha,t)
	if f.g.config.detail and not f.g.config.get("reduce_flash",false):
		f.lamp.position=head+UP*.37
		f.lamp.light_color=GOLD
		f.lamp.light_energy=4.7*alpha
		f.lamp.omni_range=6.1
		f.lamp.visible=alpha>.02
	# Split the formation along the actual wave front, throwing hot grit out
	# to both sides. Keep the middle free for enemies launched into the air.
	for k in [-1.,1.]:
		for i in range(11 if f.g.config.detail else 5):
			var x=fposmod(t*2.73+i*.618,1.)
			var plume=e.q+e.dir*maxf(1.39,front-4.88*x)+UP*(.1+sin(x*PI)*(.36+.091*i))
			var lateral=side*k*(.32+1.86*x+.064*i)
			f.streak(plume-e.dir*(.47+x)+lateral*.47,plume+lateral,.064*size,EDGE if i%3 else GOLD,alpha)
			f.air.orb(plume+lateral,.081*size,GOLD,"bead")

func claw(f,q:Vector3,d:Vector3,r:Vector3,n:Vector3,w:float,t:float):
	var elbow=q+(r*.72-d*.34-n*.42)*w
	var wrist=elbow+(r*.33+d*.54-n*(.41+sin(t*16.)*.14))*w
	f.air.beam(q,elbow,.26*w,FIRE,"mark")
	f.air.beam(elbow,wrist,.18*w,GOLD,"mark")
	f.air.orb(wrist,.25*w,GOLD,"bead")
	for j in [-1.,.0,1.]:
		var joint=wrist+(d*.24+r*j*.15+n*.065)*w
		f.air.beam(wrist,joint,.082*w,EDGE,"mark")
		f.streak(joint+(d*.07-n*.24)*w,joint,.063*w,WHITE,1.)

func face(f,q:Vector3,basis:Basis,size:float,alpha:float,t:float):
	var d=-basis.z*size
	var r=basis.x*size
	var h=basis.y*size
	var jaw=.48+.068*sin(20.*t)
	# Faceted cranium, upper muzzle and contrasting open mouth.
	f.air.ball(q,Vector3(1.41,1.14,1.57)*size,GOLD,basis,"bead")
	f.air.ball(q-h*.24+d*.72,Vector3(.82,.56,1.32)*size,INK,basis,"bead")
	f.air.ball(q+h*.064+d*.89,Vector3(.91,.47,1.43)*size,GOLD,basis,"bead")
	f.air.ball(q+h*.126+d*1.42,Vector3(.76,.39,.51)*size,FIRE,basis,"bead")
	f.air.ball(q-h*jaw+d*.85,Vector3(.69,.22,1.35)*size,EDGE,basis*Basis(Vector3.RIGHT,-.14),"bead")
	f.air.ball(q-h*(jaw-.11)+d*.92,Vector3(.58,.16,.79)*size,RED,basis,"bead")
	for k in [-1.,1.]:
		var v=r*k
		var eye=q+v*.582+h*.168+d*.409
		var brow=basis*Basis(Vector3.RIGHT,-.388)
		f.air.ball(eye,Vector3(.263,.222,.521)*size,INK,brow,"bead")
		f.air.ball(eye+v*.085+d*.03,Vector3(.183,.107,.313)*size,WHITE,brow,"bead")
		f.air.ball(eye+v*.165+d*.067,Vector3(.046,.091,.034)*size,RED,brow,"bead")
		f.air.beam(eye+d*.274+h*.014+v*.087,eye+v*.165+h*.328-d*.307,.155*size,RED,"mark")
		f.air.beam(eye+d*.277+h*.054+v*.094,eye+v*.201+h*.437-d*.352,.117*size,FIRE,"mark")
		f.air.beam(q+v*.549-h*.244+d*.274,q+v*.449-h*.026+d*.847,.083*size,EDGE,"mark")
		f.air.orb(q+v*.263+h*.218+d*1.542,.137*size,INK,"bead")
		# Split antlers slope backward, with a shorter forward fork.
		var root=q+v*.37+h*.42-d*.13
		var knot=root+v*.25+h*.54-d*.53
		var elbow=knot+v*.34+h*.17-d*.39
		f.air.beam(root,knot,.175*size,RED,"mark")
		f.air.beam(knot,elbow,.122*size,FIRE,"mark")
		f.air.beam(knot,knot+h*.41+d*.08,.083*size,GOLD,"mark")
		f.air.beam(elbow,elbow+h*.29-d*.37,.08*size,GOLD,"mark")
		f.streak(elbow+v*.37+h*.45-d*.32,elbow,.136*size,EDGE,alpha)
		for j in range(4):
			var tooth=q+v*(.314+.027*j)+d*(1.37-j*.216)-h*.064
			var tip=tooth-h*(.32 if j==0 else .17)+d*.034
			f.streak(tip,tooth,.091*size,WHITE,alpha)
			f.air.beam(tooth,tooth.lerp(tip,.61),.082*size,WHITE,"mark")
			var lower=q+v*.287+d*(1.23-j*.17)-h*jaw
			f.streak(lower+h*.155-d*.076,lower,.058*size,WHITE,alpha)
			var beard=q+v*(.174+.029*j)+d*(1.389-j*.18)-h*(jaw+.13)
			var strand=beard-h*(.32+j*.061)-d*(.251+.071*j)+v*.124
			f.ribbon(beard,beard-d*.184,strand-d*.24,strand,FIRE,alpha,.73)
			f.streak(strand-d*.5+h*.037,beard,.078*size,GOLD,alpha)
		# Flame-shaped cheek whiskers, mane and the long trailing feelers.
		for j in range(7):
			var start=q+v*.53+h*(.52-j*.16)
			var mid=start+v*(.62+.14*sin(j*1.25))-d*.56+h*(.51-.16*j)
			var tip=mid-d*(.57+.64*sin(j*2.+t*9.))+v*.44+h*(.11-.04*j)
			f.ribbon(start,mid,mid-h*.34,start-h*.24,FIRE,alpha,.65)
			f.ribbon(mid,tip,tip,mid-h*.34,GOLD,alpha,.25)
			f.streak(tip,mid,.064*size,EDGE,alpha)
		var prev=q+v*.35+h*.09+d*1.371
		for j in range(1,17):
			var a=float(j)/16.
			var curl=q+v*(.35+1.83*sin(a*2.1))+d*(1.37+sin(a*4.)*.81-2.77*a)
			curl+=h*(.09-.39*sin(a*6.28)+.14*a*cos(a*11.+t*8.)+.32*k*a)
			f.air.beam(prev,curl,(.052-.033*a)*size,EDGE,"mark")
			prev=curl
