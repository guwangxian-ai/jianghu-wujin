extends RefCounted
## Temporary brushwork. Impact geometry, light and camera easing have no
## authority over the simulation. Only resolved hits produce impact accents.
const HPose=preload("res://view/h_pose.gd")
const Brush=preload("res://view/h_brush.gd")
const Effects=preload("res://view/i_fx.gd")
var strokes=Brush.new()
var techniques=Effects.new()
const Ink=preload("res://view/ink.gd")
const Styles=preload("res://view/g_styles.gd")
const UP=Vector3.UP
const EMBER=Color("ff672c")
const AMBER=Color("ffd568")
const CREAM=Color("fff4dd")
const AQUA=Color("8ff7eb")
const BLUE=Color("227f96")
const CINNABAR=Color("dd3930")
const FORCE={"hit":.21,"impact":.57,"parry":.45,"spark":.29,"crack":.63,"clash":.36,"crash":.27,"dragon_echo":.94,
	"mountain":1.,"meteor":1.,"reflect":.73,"burst":.55,"dive":.54,"ignite":.43,"finisher":.92,
	"dragon":.87,"vortex":.57,"roar":.86,"nine":.39,"shell":.49,"blades":.43,"ray":.16,"flash":.72,"cyclone":.42,"peak":.55}
const LIVES={"hit":.164,"impact":.245,"parry":.321,"spark":.215,"crack":.35,"clash":.29,"crash":.78,"dragon_echo":.77,
	"mountain":.68,"meteor":.62,"reflect":.49,"burst":.39,"dive":.44,"ignite":.74,
	"finisher":.285,"palm":.20,"wind":.26,"cut":.205,"sweep":.225,"qi":.33,
	"debris":.83,"dodge":.34,"ready":.65,"slash":.28,"dart":.24,"fruit":.76,
	"dragon":.69,"vortex":.69,"roar":.83,"nine":.48,"shell":.63,"blades":.54,
	"ray":.19,"flash":.41,"cyclone":.41,"peak":.32,"flyingblade":.25}
var styles=Styles.new()
var brush=ImmediateMesh.new()
var drawing=false
var g
var air
var lamp
var active=[]
var clock=0.
var last=0.
var force=0.
var pulse=0.
var light_power=0.
var flash=0.
var shake_side=1.
var view_dir=Vector3.FORWARD
func build(stage):
	g=stage.g
	air=stage.air
	var mi=MeshInstance3D.new()
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.mesh=brush
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override=mat
	stage.add_child(mi)
	lamp=OmniLight3D.new()
	lamp.omni_range=5.
	lamp.shadow_enabled=false
	lamp.visible=false
	stage.add_child(lamp)
func advance(delta:float,reset:bool,freeze=false):
	var now=g.s.time
	if reset or now<last or now-last>1.:
		active.clear()
		strokes.clear()
		techniques.clear()
		clock=0.
		force=0.
		light_power=0.
		flash=0.
		last=now
	clock+=minf(.08,now-last) if not freeze else delta*.59
	last=now
	pulse+=delta
	force*=exp(-delta*12.)
	light_power*=exp(-delta*10.)
	flash*=exp(-delta*8.)
	for i in range(active.size()-1,-1,-1):
		if clock-active[i].t>=active[i].life:active.remove_at(i)
func add_event(ev):
	var key=ev[0]
	if not LIVES.has(key):return false
	var q=ev[1]
	var dir=ev[2]
	var p=g.p
	if q.distance_squared_to(p.pos)>32.*32.:return true
	if key=="wind" and absf(dir.y)>.8:return false
	if key=="wind" and p.get("h_id",0) in [7,14,15]:return true
	if key=="dragon_echo":
		# The return pulse takes over the first front. Don't leave a second
		# stationary dragon hanging over the person delivering the blow.
		for i in range(active.size()-1,-1,-1):
			if active[i].kind=="dragon":active.remove_at(i)
	var forward=Vector3(dir.x,0.,dir.z).normalized()
	if forward==Vector3.ZERO:forward=p.face
	if key in ["cut","palm","sweep"] and p.get("h_move","")!="":return true
	var strength=FORCE.get(key,.0)
	if key=="hit" and p.get("school_h",0)!=0:strength=.31
	if key=="cyclone" and p.get("h_move","")=="L16":strength=.72
	if key=="crash":strength*=maxf(.0,1.-q.distance_to(p.pos)/8.)
	if key in ["hit","impact","crack"] and q.distance_squared_to(p.pos)>16.:strength*=.20
	if strength>force+.003 and strength>.0:
		force=strength
		pulse=.0
		shake_side=-1. if forward.dot(g.right_dir())<-.2 else 1.
	if key=="ready":strength=.44
	if strength>flash and strength>=.35:
		flash=strength
		light_power=strength*(.64 if g.config.get("reduce_flash",false) else 3.74)
		lamp.position=q+UP*.89 if key in ["mountain","meteor","dive","reflect","burst","ready","ignite"] else q
		var from_technique=p.get("h_id",0)>0 and key in ["impact","finisher","peak","ready","burst"]
		lamp.light_color=AQUA if key in ["parry","reflect","nine","vortex","blades","flash","cyclone"] else AMBER.lerp(EMBER,strength*.73)
		if from_technique:lamp.light_color=Effects.MID[p.school_h]
		lamp.omni_range=2.5+3.6*strength
	if key=="hit" or key=="impact":
		var nearby=0
		for e in active:
			if e.kind in ["hit","impact"] and clock-e.t<.01:
				nearby+=1
				if nearby>=(9 if g.config.detail else 5):return true
	if active.size()>=60:
		for i in range(active.size()):
			if active[i].kind in ["hit","impact","dart","debris","fruit","crash","slash"]:
				active.remove_at(i)
				break
		if active.size()>=60:active.pop_front()
	var sword=p.atk in ["blade","wave","flurry","nine","flash","blades"] or (p.atk in ["aircut","riposte"] and p.get("strike_skill",p.skill)==3)
	if p.atk=="":sword=p.skill==3
	var distance=.0
	if key=="mountain":distance=12.
	elif key in ["dragon","dragon_echo"]:distance=9.
	elif key=="qi":distance=5.68
	elif key=="wind":distance=3.47
	elif key in ["palm","cut","sweep","finisher"]:
		distance=2.68 if sword else 2.06
		if key=="sweep":distance+=.17
		if key=="finisher":distance+=.39
		if p.atk=="riposte":distance=3.72
		if p.atk=="aircut":distance=3.35
		if p.atk=="point":distance=1.89
	if key in ["mountain","dragon","dragon_echo","qi"]:
		var from=q+UP if key!="qi" else q
		distance*=g.land.trace(from,from+forward*distance,.02)
	active.append({"kind":key,"q":q,"v":dir,"dir":forward,"t":clock,"life":LIVES[key],
		"sword":sword,"reach":distance,"move":p.get("h_move",""),"born":g.s.time,"start":g.s.tick-maxi(0,p.get("h_frame",0)-p.get("h_wind",0)),"hot":p.get("burn",0.)>0.,"last":p.atk=="flurry" and key=="finisher"})
	return true
func push(wing:Vector3,axis:Vector3):
	if force<.013 or pulse>.2:return Vector3.ZERO
	# Bound the lens deflection by the physical arm length; short wall booms
	# must never amplify the same shake into a snap.
	var kick=wing*cos(71.*pulse)*.065*shake_side+UP*sin(53.*pulse+.23)*.054
	var zoom=axis*(.119 if force<.39 else -.176)
	return force*(kick+zoom)*(1.-smoothstep(.08,.2,pulse))
func fov(p):
	var value=force*(4.6 if force>.39 else -3.4)
	match p.get("h_id",0):
		13:value-=4.2*smoothstep(.0,.18,p.atk_t)
		14:value+=3.5
		15,16:value+=4.4*(1.-smoothstep(.15,.52,p.atk_t))
		5,17,19:value+=2.85*sin(PI*clampf(p.atk_t/.37,.0,1.))
	if p.atk=="flurry" or p.get("burn",0.)>0.:value+=2.8
	if p.get("perfect",0.)>.0 or p.get("counter",0.)>.0:value-=2.83
	return value
func draw(direction:Vector3):
	view_dir=direction
	brush.clear_surfaces()
	drawing=false
	lamp.light_energy=light_power
	var clean=g.config.get("clean_fx",false)
	lamp.visible=light_power>.09 and g.config.detail and not clean
	for e in active:
		if clean and e.kind not in ["dart","fruit"]:continue
		var age=clock-e.t
		var u=clampf(age/e.life,0.,1.)
		match e.kind:
			"hit","impact","parry","clash","crack","crash","peak","spark","finisher","nine":strokes.contact(self,e,u)
			"cyclone":strokes.whirlwind(self,e,u)
			"dragon","dragon_echo":
				wave(e,u)
				styles.dragon.draw(self,e,u)
			"cut","sweep","qi","palm","wind":strike(e,u)
			"reflect","burst","meteor","dive","mountain":wave(e,u)
			"debris","fruit":splinters(e,u)
			"ignite","ready":charge(e,u)
			"slash","dart","dodge":trail(e,u)
			_:styles.effect(self,e,u)
	techniques.paint(self)
	strokes.paint(self)
	if not clean:
		aura()
		threats()
	for arr in g.s.get("arrows",[]):
		var tip=arr.pos
		var d=arr.vel.normalized()
		air.beam(tip-d*.72,tip,.031,Ink.INK,"mark")
		air.beam(tip-d*.14,tip,.069,Ink.RED,"taper")
		streak(tip-d*1.53,tip-d*.5,.061,AMBER,.81)
		if arr.get("reflected",false) or g.p.get("reflect",0.)>.0:
			streak(tip-d*2.76,tip,.087,AQUA,.9)
	if drawing:brush.surface_end()
func vertex(point:Vector3,color:Color):
	brush.surface_set_color(color)
	brush.surface_add_vertex(point)
func ribbon(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color,intensity:float,inner=.0):
	if not drawing:
		brush.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		drawing=true
	var bright=Color(tint,intensity)
	var faint=Color(tint,inner*intensity)
	vertex(a,bright)
	vertex(b,bright)
	vertex(c,faint)
	vertex(a,bright)
	vertex(c,faint)
	vertex(d,faint)
func streak(a:Vector3,b:Vector3,size:float,tint:Color,opacity:float):
	var perp=(b-a).cross(view_dir).normalized()*size
	ribbon(b+perp,b-perp,a-perp*.03,a+perp*.03,tint,opacity)
# Two nested sweeps share a narrow, bright edge. Reversing the tilt and
# leading point makes the backhand legible even without a combo counter.
func arc(q:Vector3,d:Vector3,r:float,start:float,span:float,w:float,tilt:float,shade:Color,edge:Color,alpha:float,steps:int):
	var a=Vector3.ZERO
	var tail=Vector3.ZERO
	var axis=d.rotated(UP,start)
	for i in range(steps+1):
		var x=float(i)/steps
		var blade=axis.rotated(UP,span*x)
		var taper=sin(x*PI)
		var b=q+blade*r+UP*tilt*(2.*x-1.)
		var curl=b-blade*w*taper-UP*w*.19*taper
		if i>0:
			ribbon(a,b,curl,tail,shade,alpha*.68)
			ribbon(a,b,b.lerp(curl,.15),a.lerp(tail,.15),edge,alpha,.56)
		a=b
		tail=curl
func strike(e,u):
	var swung=e.kind in ["sweep","finisher"]
	var teal=e.kind in ["cut","qi"] or (swung and e.sword)
	var sense=-1. if e.kind=="sweep" else 1.
	var finish=e.kind=="finisher"
	var tint=AQUA if teal else AMBER
	var shade=BLUE if teal else EMBER
	if e.hot or e.last:
		tint=AMBER
		shade=CINNABAR
	var q=e.q
	var d=e.dir
	var fade=1.-u*u
	if teal or swung:
		var length=e.reach*(.91+.09*sin(u*PI))
		if e.kind=="qi":length=lerpf(minf(1.95,e.reach),e.reach,1.-pow(1.-u,5.))
		var half=.84 if e.kind=="qi" else 1.18
		var tilt=(.39 if finish else -.31)*sense
		var width=(.69 if finish else .51)*fade
		var center=(u-.42)*.41*sense
		arc(q,d,length,center-half*sense,half*2.*sense,width,tilt,shade,tint,fade,18)
		arc(q+UP*.07,d,length*1.015,center-.48*sense,1.38*sense,width*.24,tilt*.57,tint,CREAM,fade,12)
		if finish:
			streak(q-d*.6,q+d*length,.13*fade,CREAM,fade)
			if e.last:arc(q,d,length*.82,-1.,2.2,width,-tilt,CINNABAR,AMBER,fade,12)
	else:
		var heavy=e.kind=="wind"
		var point=q+d*((.87+u*.13)*e.reach)
		var fan=(.97 if heavy else .46)*(.43+u)
		for j in range(6 if heavy else 3):
			var wind=UP.rotated(d,float(j)*2.4)*fan
			streak(q+wind*.36+d*.5,point+wind,.057*fade,AMBER if e.hot else AQUA,fade)
		arc(q,d,e.reach*(.84+u*.16),-.92,1.84,fade*.36,.095,shade,tint,fade,13)
func threats():
	# A short, readable weapon glint precedes impact even with the HUD hidden.
	for a in g.n.values():
		if not a.active or not a.attacking or a.pos.distance_squared_to(g.p.pos)>400.:continue
		var t=a.atk_t-a.wind
		if t<-.16 or t>.137:continue
		var d=a.aim
		var side=Vector3(-d.z,0.,d.x)
		var shoulder=a.pos+UP*1.29
		if t<.0:
			var center=shoulder+side*.35+d*.65
			if a.attack=="arrow":center=shoulder+d*.78
			elif a.attack=="cleave":center=shoulder+UP*.61+side*.16
			elif a.attack in ["thrust","stab"]:center=shoulder+d*1.24+side*.09
			if a.attack in ["cut","stab","cleave","thrust"] and a.weapon in ["sword","spear"]:
				center=HPose.enemy(a)[1]
			var flash_size=.109+.17*sin(PI*(-t/.16))
			for signum in [-1.,1.]:
				streak(center+side*signum*flash_size,center,.041,CREAM,1.)
				streak(center+UP*signum*flash_size,center,.024,AMBER,1.)
		elif a.attack!="arrow":
			var fade=1.-t/.137
			if a.attack in ["cut","stab","cleave","thrust"] and a.weapon in ["sword","spear"]:
				var previous=HPose.enemy(a,maxf(.0,a.atk_t-.058))
				var now=HPose.enemy(a)
				ribbon(previous[1],now[1],now[1].lerp(now[0],.32),previous[1].lerp(previous[0],.32),EMBER,fade*.48)
				streak(previous[1],now[1],fade*.038,CREAM,fade)
				continue
			if a.attack in ["thrust","stab"]:
				streak(shoulder,shoulder+d*(3.18 if a.attack=="thrust" else 2.24),fade*.077,EMBER,fade)
			elif a.attack=="cleave":
				streak(shoulder+UP*.75,shoulder+d*2.54-UP*.24,fade*.099,EMBER,fade)
			else:arc(shoulder,d,1.93,-.97,1.94,.26*fade,-.24,CINNABAR,EMBER,.84*fade,10)
func trail(e,u):
	var fade=1.-u*u
	var q=e.q
	var end=e.v
	if e.kind=="dart":
		var head=q.lerp(end,minf(1.,u*1.56+.115))
		var tail=q.lerp(end,clampf(u*1.56-.54,0.,1.))
		streak(tail,head,.047*fade,AMBER,fade)
		air.beam(head,head-(end-q).normalized()*.18,.034*fade,CREAM,"mark")
	elif e.kind=="slash":
		var point=q.lerp(end,.46)
		streak(q,point,.18*fade,CINNABAR,fade)
		streak(end,point,.18*fade,CINNABAR,fade)
		air.beam(q.lerp(point,u),end.lerp(point,u),.056*fade,CREAM,"mark")
		if absf(q.y-end.y)>.65:
			var line=(end-q).normalized()
			air.beam(q-line*.47*fade,end+line*.35*fade,.021*fade,AMBER,"mark")
			for i in range(5):
				var spark=UP.rotated(view_dir,1.26*i+e.t)
				streak(point+spark*.073,point+spark*(u*1.16+.31),.068*fade,AMBER,fade)
		streak(q-UP*.06,end+UP*.06,.05*fade,AMBER,fade)
	else:
		for i in range(5):
			var v=UP*(.3+.27*i)
			var path=g.p.pos-q
			streak(q+v+path*u,g.p.pos+v*.85,.094*fade,AQUA,fade)
		arc(q+UP*.078,e.dir,1.23*sqrt(u),-2.4,4.8,.43*fade,.0,BLUE,AQUA,fade,16)
func splinters(e,u):
	var t=u*e.life
	if e.kind=="debris" and u<.45:
		var fade=1.-u/.45
		arc(e.q-UP*.53,e.dir,.48+u*3.3,-1.46,3.1,.46, -.095,Ink.WOOD,CREAM,.68*fade,12)
		for j in range(6):
			var ray=e.dir.rotated(UP,sin(j*2.4)*1.17)+UP*sin(j*1.8)*.57
			streak(e.q+ray*.119,e.q+ray*(.42+u*3.8),.05*fade,AMBER,fade)
	for i in range(15 if g.config.detail else 8):
		var vel=Vector3(cos(i*2.4)*3.4,1.7+fmod(i*4.65,3.7),sin(i*2.4)*3.7)
		var at=e.q+(vel+e.dir*1.7)*t-UP*9.8*t*t
		if at.y<e.q.y-.61:continue
		if e.kind=="fruit" and i%2:
			air.orb(at,.16,Ink.GOLD if i%3 else Ink.RED,"low")
		else:
			var size=Vector3(.061,.055,.21+fmod(i*.522,.36))*(1.-u*u)
			air.cube(at,size,Ink.WOOD if i%2 else Ink.BROWN,Basis(UP,6.*i+t*4.)*Basis(Vector3.RIGHT,t*(8.+i)))
func wave(e,u):
	var release=e.kind=="burst" and e.move in ["S15","P15","L16"]
	var family=0 if e.move.begins_with("S") else (1 if e.move.begins_with("P") else 2)
	var big=release or e.kind in ["meteor","mountain","dragon","dragon_echo"]
	var forward=e.kind in ["mountain","dragon","dragon_echo"]
	var water=g.land.is_river(e.q) and e.q.y<.3
	var wet=water or (g.s.rain>.14 and not g.land.shelter(e.q))
	var snow=g.s.climate==5
	var bamboo=e.q.z< -105. and e.q.z> -127. and e.q.x>95. and e.q.x<134.
	var reach=e.reach if forward else {"meteor":6.,"dive":3.1,"burst":3.25,"reflect":3.8}[e.kind]
	if reach<.15:return
	var extent=PI*.25 if forward else PI
	var fade=1.-smoothstep(.18,1.,u)
	var radius=reach*(.105+.895*(1.-pow(1.-u,3.6)))
	if e.kind in ["dragon","dragon_echo"]:
		radius=minf(reach,(1+g.s.tick-e.start)*.5)
		extent=atan2(2.7,maxf(2.9,radius))
	var q=e.q+UP*.091
	if release:
		# The wave originates a little above the hand. Put the cracking floor
		# and flying stones on the real surface directly beneath it.
		var floor_y=g.land.ground(e.q,e.q.y+.05)[0]
		if e.q.y-floor_y<1.91:q.y=floor_y+.08
		else:big=false
	var cold=e.kind=="reflect"
	var tint=BLUE if cold else CINNABAR
	var edge=AQUA if cold else AMBER
	if release:
		tint=Effects.DARK[family]
		edge=Effects.MID[family]
	var segments=24 if forward else 40
	for i in range(2 if g.config.detail else 1):
		var lead=(.98-i*.36)*radius
		var h=(.19 if i==0 else .08)*sin(u*PI)
		var width=minf(lead*.8,1.08 if big else .67)*fade
		arc(q+UP*h,e.dir,lead,-extent,2.*extent,width,.0,tint,edge,fade,segments)
		if wet or snow:arc(q+UP*.057,e.dir,lead+.23,-extent,2.*extent,width*.41,.0,BLUE,CREAM,fade,segments)
	if big:
		for i in range(4):
			var x=-extent+fmod(i*1.88+u*.36,1.6*extent)
			var h=.33+u*(1.15+i*.11)
			var tilt=.23 if i%2 else -.23
			arc(q+UP*h,e.dir,radius*(.71+.061*i),x,extent*.59,.43*fade,tilt,tint if release else EMBER,CREAM,fade,10)
		if forward:
			for side in [-1.,1.]:
				var fan=e.dir.rotated(UP,extent*.7*side)
				for j in range(4):
					var wind=fan.rotated(UP,.068*j*side)
					streak(q+e.dir*.49+UP*(.59+j*.117),q+wind*radius+UP*(.48+j*.24),.14*fade,AMBER,fade)
		else:
			for i in range(7):
				var edge_dir=e.dir.rotated(UP,.89*i)
				var ray=q+edge_dir*.36
				streak(ray+UP*(4.43*fade)+edge_dir*.34,ray,.159*fade,edge,fade)
	if release and not big:return
	# Local droplets, leaves, snow or split stones follow the same pressure front.
	var count=(44 if big else 23) if g.config.detail else 16
	for j in range(count):
		var step=fmod(j*.61803,1.)
		var ray=e.dir.rotated(UP,(2.*step-1.)*extent)
		var height=(.34+fmod(j*.3331,1.1))*(1.46 if big else .75)*4.*u*(1.-u)
		var at=q+ray*radius*(.47+fmod(j*.8123,.58))+UP*height
		var airborne=1.-u*u
		if wet:
			air.beam(at,at+(ray*.17+UP*(.5-u))*.58,.045*airborne,AQUA if j%3 else CREAM,"mark")
		elif snow:
			air.orb(at,.17*airborne,Ink.SNOW,"bead")
		else:
			var size=Vector3(.073,.039,.236) if bamboo else Vector3(.133,.104,.149)
			var chip=Ink.SAGE if bamboo else (Ink.SLATE if j%3 else Ink.HAZE)
			air.cube(at,size*airborne,chip,Basis(UP,j*5.18)*Basis(Vector3.RIGHT,u*17.+j))
		if j%4==0:streak(at-ray*.72,at,.047*fade,CREAM if wet else edge,fade)
	if not wet and big and not snow:
		for i in range(10):
			var line=e.dir.rotated(UP,extent*(fmod(i*1.217,2.)-1.))
			var a=q+line*.26-UP*.051
			var b=a+line*(.47+fmod(i*.498,1.))
			air.beam(a,b,fade*.033,Ink.INK,"mark")
			air.beam(b,b+line.rotated(UP,.44)*.45,fade*.016,Ink.INK,"mark")
func charge(e,u):
	if e.move in ["S13","L13","P13"]:return
	var q=g.p.pos
	var ignite=e.kind=="ignite"
	var deep=CINNABAR if ignite else Effects.DARK[g.p.school_h]
	var light=AMBER if ignite else Effects.MID[g.p.school_h]
	for i in range(3):
		var h=.12+.29*i+u*.96
		var r=.4+(1.32 if ignite else .74)*sqrt(u)
		arc(q+UP*h,g.p.face,r,u*4.+i*2.,PI,.38*(1.-u),.46,deep,light,1.-u,13)
func aura():
	var p=g.p
	if p.hp<=0. or p.down>0.:return
	if p.get("h_move","")=="":styles.aura(self,p)
	var burn=p.get("burn",0.)>0.
	var full=p.get("rage",.0)>=100.
	var reflect=p.get("reflect",0.)>0.
	var powering=p.atk in ["mountain","flurry","stars","meteor"] and not p.did_hit
	var charging=p.charging and p.charge>.16
	if reflect:
		arc(p.pos+UP*.97,p.face,1.02,-1.21,2.42,.247,.68,BLUE,AQUA,.84,21)
		arc(p.pos+UP*.97,p.face,1.02,-1.21,2.42,.247,-.68,BLUE,AQUA,.84,21)
	if g.s.get("clash",0.)>0. and g.n.has("blade"):
		var mid=p.pos.lerp(g.n.blade.pos,.5)+UP*1.537
		for i in range(3):
			var v=UP.rotated(view_dir,clock*17.+i*2.1)
			streak(mid+v*.44,mid,.042,CREAM,.86)
	if not burn and not full and not powering and not charging:return
	if burn or full:
		for i in range(13 if burn else 7):
			var u=fposmod(clock*(1.61 if burn else .94)+.618*i,1.)
			var r=.3+.37*(1.-u)
			var v=p.face.rotated(UP,2.4*i+u*.78)*r
			var tip=p.pos+v+UP*(.23+u*1.71)
			var size=sin(u*PI)*(.027 if burn else .018)
			streak(tip-UP*.197,tip,size,EMBER if i%2 else AMBER,1.)
			air.orb(tip,size*1.53,AMBER,"bead")
		if burn:
			for i in range(2):
				arc(p.pos+UP*.53,p.face,.58,clock*6.8+i*PI,2.37,.13,.423,CINNABAR,EMBER,.73,9)
	if charging or powering:
		var charge=clampf(p.atk_t/maxf(.01,p.wind),.0,1.) if powering else clampf(p.charge/.55,0.,1.)
		var at=p.pos+UP*.96+p.face*.32
		for i in range(11 if powering else 6):
			var d=p.face.rotated(UP,i*2.4)
			var h=.24+sin(i*3.71)*.59
			var reach=(1.-charge)*1.21+.27
			streak(at+UP*h+d*(reach+.62),at+d*reach,.032*charge,AMBER if powering else AQUA,.93)
