extends RefCounted
## Directional brushwork for the schools. Only p.atk/p.wind power the
## wind-up. The simulation alone chooses each impact, piercing ray and target.
const UP=Vector3.UP
const AQUA=Color("85f8ff")
const MIST=Color("d9fffa")
const BLUE=Color("146a98")
const ICE=Color("5eb2ff")
const JADE=Color("36d8ba")
const INK=Color("293f54")
const GOLD=Color("ffbf36")
const IVORY=Color("fff4cf")
const HOT=Color("ff6819")
const RED=Color("dd3427")
const RHYTHMS=[MIST,AQUA,ICE,JADE,IVORY,GOLD]
const Dragon=preload("res://view/g_dragon.gd")
var dragon=Dragon.new()

# Hoop perpendicular to an arbitrary axis. The inner and outer rims have
# different widths for an expanding pressure wave or a contracting parry.
func ring(f,q:Vector3,axis:Vector3,radius:float,width:float,color:Color,alpha:float,steps=18):
	if alpha<.013 or radius<.01:return
	var d=axis.normalized()
	var ray=d.cross(UP if absf(d.y)<.95 else Vector3.RIGHT).normalized()
	var edge=maxf(.0,radius-width)
	var delta=Basis(d,TAU/steps)
	var prev=ray
	for i in range(steps):
		ray=delta*prev
		f.ribbon(q+prev*radius,q+ray*radius,q+ray*edge,q+prev*edge,color,alpha)
		prev=ray

func sword(f,hilt:Vector3,dir:Vector3,across:Vector3,scale:float,alpha:float):
	if scale<.025:return
	var tip=hilt+dir*(scale*1.24)
	var guard=across*scale
	f.air.beam(hilt-dir*scale*.33,hilt,.064*scale,INK,"mark")
	f.air.beam(hilt-guard*.199,hilt+guard*.199,.044*scale,GOLD,"mark")
	f.air.orb(hilt-dir*scale*.33,.098*scale,GOLD,"bead")
	f.air.beam(hilt,hilt.lerp(tip,.89),scale*.05,IVORY,"mark")
	f.streak(tip,hilt,.099*scale,AQUA,alpha)
	for k in [-1.,1.]:
		f.ribbon(hilt,tip,tip,hilt+guard*(k*.15),AQUA,alpha)
		f.ribbon(hilt+guard*(k*.075),tip,tip,hilt+guard*(k*.088),MIST,alpha,.91)

func formation(f,p,age:float,wind:float):
	var s=p.dir.cross(UP)
	var rise=smoothstep(.0,wind*.81,age)
	var fired=clampi(floori((age-wind-.37)/.05),0,16)
	var r=lerpf(.36,1.31,rise)
	for i in range(fired,16):
		# Two offset fans leave space above the hero's head.
		var k=-1. if i%2==0 else 1.
		var x=floorf(i*.5)/7.
		var a=(.18+x*1.44)*k
		var up=UP.rotated(p.dir,a)
		var lateral=s.rotated(p.dir,a)
		var at=p.pos+UP*1.61+up*r-p.dir*(.19+.24*x)
		var blade=(up-p.dir*(.31-.84*rise)).normalized()
		var scale=rise*(.67+.13*cos(12.*age+i*2.4))
		sword(f,at,blade,lateral,scale,.93)
		f.streak(at-blade*.74,at,.049*scale,ICE,.67)
		if i%3==0:f.air.orb(at+blade*scale*1.24,scale*.088,MIST,"bead")

func aura(f,p):
	var now=f.clock
	var q=p.pos+UP*.97
	var a=p.atk
	var wind=maxf(.01,p.wind)
	var progress=clampf(p.atk_t/wind,.0,1.)
	if p.get("shell",.0)>.0:
		var pulse=.59+.12*cos(now*6.)
		for i in range(3):
			f.arc(q+UP*(.42-i*.46),p.face,.71+.053*i,now*2.4+2.09*i,2.31,.083,-.396,GOLD,IVORY,pulse,11)
	if p.get("nine",.0)>.0:
		for i in range(3):
			var step=fposmod(now*.9+i*.333,1.)
			var dir=p.face.rotated(UP,now*2.1+i*2.09)
			var center=q+dir*.77+UP*(step-.5)*1.19
			f.streak(center-UP*.53,center,.041*sin(step*PI),AQUA,.91)
		f.arc(p.pos+UP*.092,p.face,.86,now*3.4,3.6,.084,.0,BLUE,MIST,.73,16)
	if a=="blades":formation(f,p,p.atk_t,wind)
	if a=="" or p.did_hit:return
	if a in ["dragon","vortex","roar","shell","ray","flash","nine","cyclone"]:
		var cold=a in ["vortex","ray","flash","nine","cyclone"]
		var shade=BLUE if cold else HOT
		var light=MIST if cold else GOLD
		var side=p.dir.cross(UP)
		var core=q+p.dir*.39+side*(.21-progress*.31)
		if a=="roar":core+=UP*.51
		if a=="flash":core+=UP*.83
		if a=="ray":core+=UP*.32
		if a=="dragon":
			for k in [-1.,1.]:
				# A pair of opposing spirals close on the two palms.
				var center=core+side*k*(.47-progress*.33)
				f.arc(center,p.dir,.39-.24*progress,k*(5.7*progress),k*4.61,.172,.21,shade,light,.9,16)
				f.air.orb(center,.073+.109*progress,IVORY,"bead")
		for j in range(10):
			var axis=p.dir.rotated(UP,j*2.4+progress*.7)
			var near=core+axis*(.69-progress*.53)+UP*(.39*sin(j*4.3))
			f.streak(near+axis*(1.38-.84*progress),near,.047*progress,light,.91)
		f.arc(p.pos+UP*.129,p.dir,1.41-progress*.57,progress*6.,5.47,.249,.026,shade,light,.85,21)

func flight(f,e,u:float):
	var q=e.q
	var end=e.v
	var d=(end-q).normalized()
	if d==Vector3.ZERO:return
	var side=d.cross(f.view_dir).normalized()
	if side.length_squared()<.1:side=d.cross(Vector3.RIGHT).normalized()
	var fade=1.-u*u
	if e.kind=="flyingblade":
		var tip=q.lerp(end,clampf(u*1.74+.05,.0,1.))
		var width=fade*.88
		f.streak(q,tip,.134*fade,BLUE,fade)
		f.streak(q.lerp(tip,u*.56),tip,.069*fade,MIST,fade)
		sword(f,tip-d*width*1.24,d,side,width,fade)
		if u>.46:f.streak(end-side*fade*.67,end,.047*fade,AQUA,fade)
	elif e.kind=="ray":
		var hue=RHYTHMS[int(e.t*41.)%6]
		var base=GOLD if hue in [IVORY,GOLD] else ICE
		var tip=q.lerp(end,minf(1.,u*8.+.55))
		var begin=q.lerp(tip,smoothstep(.31,.94,u))
		f.air.beam(begin,tip,.027*fade,MIST,"mark")
		for k in [-1.,1.]:
			f.ribbon(begin,tip,tip+side*k*.165*fade,begin+side*k*.047*fade,base,.74*fade)
			f.streak(begin+side*k*.34,begin,.093*fade,hue,fade)
		var spin=side.rotated(d,e.t*6.)
		f.streak(tip-spin*.57,tip+spin*.07,.039*fade,MIST,fade)
		ring(f,q.lerp(tip,.09+u*.82),d,.09+.42*u,.097,hue,fade*.83,12)
	else:
		# A full diagonal cut is held for a few frames, then pulls apart
		# into two slivers as the fighter leaves the path of the sword.
		var mid=q.lerp(end,.57)
		for k in [-1.,1.]:
			var flank=side*k
			var lip=mid+flank*(.16+u*.46)
			f.ribbon(q,mid,lip,q,AQUA,fade)
			f.ribbon(mid,end,end,lip,AQUA,fade)
			f.streak(q+flank*.25,lip,.074*fade,BLUE,.83*fade)
			f.streak(lip,end,.063*fade,MIST,fade)
		f.air.beam(q.lerp(mid,u),end.lerp(mid,u),.094*fade,MIST,"mark")
		for j in range(11):
			var star=side.rotated(f.view_dir,j*2.4)
			f.streak(end+star*(.68+u*1.8),end,.106*fade,IVORY if j%2 else AQUA,fade)

func effect(f,e,u:float):
	var fade=1.-u*u
	var d=e.dir
	var q=e.q
	match e.kind:
		"dragon":
			f.wave(e,u)
			dragon.draw(f,e,u)
		"ray","flyingblade","flash":flight(f,e,u)
		"blades","nine":
			var many=e.kind=="blades"
			for i in range(4 if many else 9):
				var angle=i*2.4+u*2.
				var height=.36+i*.33 if many else .079+.13*i
				var radius=.71+u*(1.37 if many else .71)
				f.arc(q+UP*height,d,radius,angle,1.81,.174*fade,.74,BLUE,MIST,fade,12)
		"shell":
			for j in range(5):
				var v=float(j)*.25
				ring(f,q+UP*(.15+v*1.98),UP,(.49+.47*sqrt(1.-v))*(.53+.47*sqrt(u)),.094,GOLD,fade)
			for i in range(8):
				var across=d.rotated(UP,i*PI*.25+u*2.)
				var bottom=q+across*.96
				f.streak(bottom,bottom+UP*1.66-across*.25,.073*fade,IVORY,fade)
		"roar":
			var mouth=q+UP*1.56
			for i in range(4):
				var x=clampf(u*1.33-i*.11,.0,1.)
				if x<=.01:continue
				var pos=mouth+d*(.41+7.*x)
				var radius=.26+x*3.4
				ring(f,pos,d,radius,.13+x*.27,HOT,.52*(1.-x),25)
				ring(f,pos,d,radius+.043,.105,IVORY,.84*(1.-x),25)
				ring(f,q+UP*.09,UP,7.5*sqrt(x),.48,GOLD,.7*(1.-x),30)
			for j in range(15):
				var v=d.rotated(UP,j*2.4)
				f.streak(mouth+v*u*3.,q+v*u*7.1+UP*.34,.114*fade,GOLD,fade)
		"cyclone","vortex":
			var whirl=e.kind=="cyclone"
			for j in range(6):
				var turn=u*(21. if whirl else -14.)+j*2.4
				var y=.12+j*(.57 if whirl else .24)
				var radius=(.52+y*.65 if whirl else 1.38+sin(j)*.54)*(.52+sqrt(u))
				var warm=j%2 and not whirl
				f.arc(q+UP*y,d,radius,turn,4.11,.47*fade,.64 if whirl else .29,HOT if warm else BLUE,GOLD if warm else MIST,.89*fade,22)
			for j in range(14):
				var v=d.rotated(UP,u*13.+j*2.4)
				var at=q+v*(.77+1.52*sqrt(u))+UP*maxf(.0,(u+sin(j)*.32)*(3.71 if whirl else 1.43))
				f.streak(at-d*.39-UP*.42,at,.041*fade,MIST,fade)
				f.air.orb(at,.064*fade,GOLD if j%2 else AQUA,"bead")
