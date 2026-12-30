extends "res://view/ink.gd"
## Procedural articulated figures. Limb lengths stay fixed while the feet follow an alternating stride.
const HPose=preload("res://view/h_pose.gd")
const FWD=Vector3.FORWARD
const SIDE=Vector3.RIGHT
const ZAX=Vector3.BACK
const SCARLET=Color("e5272e")
const CLOTH=Color("343842")
const SILK=Color("454a56")
const BOOT=Color("292e37")
const TRIM=Color("cab57f")
const OFFICER=Color("26364b")
const GUILD=Color("8e6947")
const CIV=Color("e3e0db")
const LEAF=Color("418c80")
var g
var tailor=preload("res://view/j_actor_forms.gd").new()
var middle=false
var mid_keys={}
var ribbons=[]
var scarf_mesh
var scarf_node
var used=0
var last_pos=Vector3.INF
var last_t=-1.
var elapsed=0.
var palette={}
var current=0
var scarf_mat
var heat=0.
const FIRE=Color("ff672f")
const BRONZE=Color("966a3b")
const RUST=Color("ac4840")
func _init(bank=null,bake=false):
	super(bank,bake)
	palette={"marshal":OFFICER,"palace":OFFICER,"jailer":OFFICER,"thief":INK,"brawler":Color("365d6d"),"escort":GUILD,
		"guild":GUILD,"receiver":INDIGO,"master":Color("717883"),"duelist":LEAF,"witness":Color("b08a4b"),"friend":WOOD,
		"patient":Color("5c697a"),"fake":CLOTH,"soldier":Color("4b5361"),"vendor":Color("bd8677"),"doctor":SAGE,
		"inn":Color("9c6973"),"office":INDIGO,"healer":SAGE,"abbot":PALE,"clerk":Color("a7b5b3")}
func build(game):
	g=game
	if not library.has("j_atlas"):tailor.install(library)
	mid_keys=library.j_mid_keys
	# Shared low-poly variants retain the exact dimensions and pose for both color and shadow passes.
	for key in ["skirt","taper","post","cap","rod"]:
		var mesh=library[key].duplicate()
		mesh.radial_segments=8 if key=="rod" else 10
		mesh.rings=0
		library["far_"+key]=mesh
	scarf_node=MeshInstance3D.new()
	scarf_mesh=ImmediateMesh.new()
	scarf_node.mesh=scarf_mesh
	var cloth=StandardMaterial3D.new()
	cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
	cloth.albedo_texture=library.j_atlas
	cloth.roughness=.7
	cloth.metallic_specular=.26
	cloth.emission_enabled=true
	cloth.emission=FIRE
	scarf_mat=cloth
	scarf_node.material_override=cloth
	add_child(scarf_node)
func coat(role):return palette.get(role,Color("beb9b1"))
func draw_all(game,delta,focus=-1.):
	g=game
	var p=g.p
	var s=g.s
	elapsed=s.time
	var burning=p.get("burn",0.)>0.
	heat=1. if burning else (.82 if p.get("rage",0.)>=100. else .4*smoothstep(74.,99.,p.get("rage",0.)))
	if g.config.get("clean_fx",false):heat=.0
	scarf_mat.emission_energy_multiplier=heat*(.12+.07*sin(elapsed*11.))
	scarf_mat.albedo_color=Color(1.36,.96,.91).lerp(Color("ffd8ae"),heat*.41)
	current+=1
	begin()
	used=0
	scarf_mesh.clear_surfaces()
	var pos=p.pos
	if p.ride:horse(pos,p.face,p.stride,p.mounted_speed,Color("ccc6be"))
	else:horse(s.horse,Vector3.FORWARD,elapsed*16. if s.spooked>0. else 0.,6. if s.spooked>0. else 0.,Color("ccc6be"))
	if focus<0 or focus>.49:hero(p,delta)
	var camera=get_viewport().get_camera_3d()
	var cam_pos=camera.position if camera else pos
	var view_target=pos+UP*1.16-cam_pos
	var depth=view_target.length()
	var view_axis=view_target.normalized()
	var range_limit=92. if g.config.detail else 58.
	for a in g.n.values():
		if not a.active or (a.id=="brother" and s.brother=="back"):continue
		var distance=pos.distance_squared_to(a.pos)
		if distance>range_limit*range_limit:continue
		if camera and not (s.scene==21 and a.id=="gang0"):
			var d=a.pos+UP*(a.get("launch",.0)+1.25)-cam_pos
			var along=d.dot(view_axis)
			if along>=-.2 and along<=depth-.44:
				var radius=lerpf(1.08,.61,clampf(along/maxf(.15,depth),.0,1.))
				if (d-view_axis*along).length_squared()<radius*radius or d.length_squared()<1.68:continue
		# Keep animated faces and fingers in reach of the camera. The crowd
		# beyond it shares four simple costume meshes and retains silhouettes.
		var near=minf(distance,cam_pos.distance_squared_to(a.pos))
		var limit=13. if a.role in ["soldier","villager"] else 19.
		if not g.config.detail:limit*=.77
		var basic=near>limit*limit and a.get("launch",.0)<=.0
		middle=near>6.9*6.9
		if basic:figure(a)
		else:fighter(a)
	
	middle=false
	crowd_detail=false
	reset()
	flush()
func piece(kind:String,pos:Vector3,frame:Basis=ID,tint:Color=Color.WHITE,sz:Vector3=Vector3.ONE):
	var id=mid_keys.get(kind,"j_"+kind) if middle else "j_"+kind
	append(id,pos,sz,tint,frame)
func axial(dir:Vector3)->Basis:
	var y=dir.normalized()
	if y.length_squared()<.5:return ID
	var x=y.cross(UP if absf(y.y)<.96 else ZAX).normalized()
	return Basis(x,y,x.cross(y))
func segment(key:String,a:Vector3,b:Vector3,tint:Color=Color.WHITE):
	var v=b-a
	if v.length_squared()<.00001:return
	var y=v.normalized()
	var x=y.cross(ZAX if absf(y.z)<.95 else SIDE).normalized()
	var girth=.86 if key in ["sleeve","cuff","forearm","vamb"] else .94 if key in ["thigh","calf","shin"] else 1.
	piece(key,(a+b)*.5,Basis(x,y,x.cross(y)),tint,Vector3(girth,v.length(),girth))
func visage(a,style):
	if style=="assassin":return "masked"
	if style in ["captain","brute"]:return "captain"
	if style=="archer":return "arrow"
	match a.role:
		"duelist":return "qing"
		"abbot","master":return "master"
		"inn","witness","guild","marshal","jailer","patient","escort","vendor":return a.role
		"palace":return "guard"
		"soldier":return "flag" if a.weapon=="flag" else "arrow" if a.weapon=="bow" else "soldier"
		"thief":return "masked"
		"fake":return "hero"
		"brawler":return "straw" if a.order%2==0 else "escort"
		"carrier","porter":return "porter"
		"fisher","ferryman":return "river"
		"healer","doctor":return "healer"
		"clerk","office":return "runner"
		"receiver","trader":return "trader"
		"friend":return "river" if a.id=="sailor" else "porter"
		"student","apprentice":return "runner"
	return ["vendor","trader","porter","river","runner","healer"][a.order%6]
func simple(tint,warrior,phase):
	var breath=sin(elapsed*1.73+phase)*.012
	piece("far_army" if warrior else "far_robe",Vector3.ZERO,ID,tint,Vector3(1.,1.+breath*.5,1.))
	piece("far_guard" if warrior else "far_head",UP*breath)
func figure(a):
	origin(a.pos,-atan2(a.face.x,-a.face.z),.96+fmod(a.order*.037,.084))
	var color=coat(a.role) if a.role!="villager" else [Color("908479"),Color("798c82"),Color("856654")][a.order%3]
	if a.down>0.:
		xf=xf*Transform3D(Basis(SIDE,1.35),Vector3(0.,.19,-.63))
	var flag_up=a.weapon=="flag" and a.disarm<=0. and g.s.flag
	simple(color,a.role in ["marshal","jailer","palace","soldier"] and not flag_up,a.order)
	if flag_up:flag(Vector3(.34,.1,0.),.96,WINE)
	elif a.disarm<=0. and a.role in ["soldier","marshal","jailer","palace","brawler","thief","escort"]:
		match a.weapon:
			"spear":piece("spear",Vector3(.32,.82,-.12),Basis(SIDE,-.31))
			"bow":piece("bow",Vector3(-.32,.97,-.15))
			"shield":piece("shield",Vector3(.127,1.06,-.29),axial(FWD))
			"sword":piece("dao",Vector3(.31,.94,-.11),axial(Vector3(.35,-.56,-.73)))
	if g.s.rain>=.5 and not g.land.shelter(a.pos) and a.role=="villager" and a.flee<=0.:
		cyl(Vector3(.09,2.01,0),1.24,.274,PALE if a.order%2 else HAZE,ID,"cap")
		cyl(Vector3(.19,1.53,.01),.032,.92,WOOD)
func base(a,is_player,delta):
	var up=Vector3.UP
	var yaw=-atan2(a.face.x,-a.face.z)
	var root=a.pos
	var fallen=a.down>0.
	var launch=a.get("launch",0.) if not is_player else 0.
	var impact=a.get("impact",a.push)
	if impact.length_squared()<.01:impact=a.push
	var part=a.get("h_part","chest")
	var steel=part=="blade"
	var braced=(not is_player and a.get("h_parry",0)>g.s.tick)
	var broken=a.poise<=.1 if is_player or a.has("poise") else false
	var getting_up=1.-smoothstep(.0,.23,a.down) if fallen and a.hp>0. else .0
	var struggle=g.s.get("clash",0.)>0. and (is_player or a.id=="blade")
	var style=a.get("style","")
	var yields=not is_player and a.intent=="yield" and not fallen
	var stunned=not is_player and a.stun>.4 and not fallen and not struggle
	var speed=Vector3(a.vel.x,0.,a.vel.z).length() if is_player else a.speed
	var run=clampf(speed/7.2,0.,1.)
	var phase=a.stride
	var on_floor=a.ground if is_player else a.leap<=.0
	var walling=is_player and a.wall>=0
	var ascent=walling and a.get("ascent",false)
	var crown=clampf(a.get("crown",.0),.0,1.) if ascent else .0
	var airborne=not on_floor and not walling
	var hanging=is_player and a.hang
	var riding=is_player and a.ride
	var stealth=is_player and a.stealth
	var swimming=a.swim if is_player else a.has("swimming")
	var roll=is_player and a.roll>0. and not airborne and not riding
	var blocking=a.block if is_player else a.guard
	var deflect=braced or (is_player and (a.get("counter",0.)>.0 or a.get("reflect",0.)>.0))
	var attacking=a.atk!="" if is_player else a.attacking
	var hero_strike=is_player and a.get("h_move","")!="" and not fallen and not (walling or hanging or riding or roll or struggle)
	var enemy_strike=not is_player and attacking and a.attack in ["stab","cleave","cut","thrust"] and not fallen and not struggle and a.disarm<=.0 and launch<=.0 and a.weapon in ["sword","spear"]
	var school=a.get("school_h",-1)
	var posture=a.get("h_posture","")
	var posed=hero_strike or enemy_strike
	var guarding=(not attacking and not posed and not airborne and not falling_or_busy(a,is_player) and not blocking and not deflect and not struggle and not winding_or_loaded(a,is_player) and not yields and not stunned and not fallen and not hanging and not walling and not braced and not stealth and not roll and not riding and not swimming and launch<=.0)
	if guarding:guarding=(a.combat>.0 or g.s.scene in [18,19,20,21,22] or a.lock!="") if is_player else (a.role in ["brawler","duelist","soldier","thief","marshal"] and a.disarm<=.0 and a.pos.distance_squared_to(g.p.pos)<51.)
	var hp=HPose.visual(a,g.s.tick) if hero_strike else HPose.enemy_pose(a) if enemy_strike else {}
	if hero_strike:yaw=-atan2(a.dir.x,-a.dir.z)
	elif enemy_strike:yaw=-atan2(a.aim.x,-a.aim.z)
	var breathing=sin(elapsed*2.56+(0. if is_player else a.order))*.012
	var offset=Vector3.ZERO
	var rot=Basis(UP,yaw)
	var recoil=rot.inverse()*Vector3(impact.x,0.,impact.z).normalized()
	if recoil.length_squared()<.001:recoil=ZAX
	# First take the weight through the struck shoulder or hip. The
	# supporting leg and hand catch up with it on the way back to guard.
	var stagger=smoothstep(.0,.15,a.hit)
	var force=clampf(.47+maxf(a.push.length(),impact.length())*.079,.46,1.)
	if broken:force=1.
	var recoil_weight=stagger*force
	var recoil_sign=signf(recoil.x) if absf(recoil.x)>.16 else (-1. if is_player or a.order%2==0 else 1.)
	var bend=0.
	if is_player and a.under>=0 and a.ground and a.surface=="bamboo":
		var key=g.land.blocks[a.under].key
		if key.begins_with("cane"):bend=-.14*sin(g.s.bamboo[int(key.right(1))]*14.)*g.s.bamboo[int(key.right(1))]
	if not is_player and a.id=="brother" and g.s.brother!="safe":fallen=true
	if is_player and a.vault>0.:
		offset+=Vector3(0,-.46,.43)*(a.vault/.27)
	if launch>.001:
		# Integrate the same parabolic throw used for the body's height.
		# At the apex the hip leads, with the hands and feet trailing.
		var vy=a.get("lift_speed",0.)
		var speed0=sqrt(vy*vy+44.*launch)
		var flight=clampf(.5-vy/(2.*maxf(.1,speed0)),.0,1.)
		var arc=sin(PI*flight)
		var spin=arc*(.68+speed0*.13)
		if fallen:spin+=1.4*smoothstep(.35,1.,flight)
		var roll_axis=UP.cross(recoil).normalized()
		var tumble=Basis(roll_axis,spin)*Basis(UP,sin(a.order*2.4)*arc*1.64)*Basis(ZAX,recoil_sign*.43*arc)
		rot=rot*tumble
		offset=UP*(.83-.57*smoothstep(.64,1.,flight) if fallen else .83)-tumble*UP*.83
		phase=flight*PI*2.+a.order
		run=0.
	elif fallen:
		# Roll around the hips, then settle on the side facing away from the blow.
		var drop=1.-smoothstep(.0,.245,a.hit)*.83
		if impact.length_squared()<.001:drop=1.
		drop*=1.-smoothstep(.02,1.,getting_up)
		var tumble=Basis(UP.cross(recoil).normalized(),1.42*drop)*Basis(UP,recoil_sign*.46*drop)
		rot=rot*tumble
		offset=UP*(.85-.61*drop-.24*sin(getting_up*PI))-tumble*UP*.78
		phase=0.
		run=0.
	elif ascent:
		phase=a.wall_time*PI*6.
		run=1.
		var fold=sin(crown*PI)
		var tilt=Basis(SIDE,-.06-.51*fold)
		rot=rot*tilt*Basis(ZAX,.135*sin(phase)*(1.-crown))
		offset=Vector3(.067*sin(phase),.044*absf(cos(phase)),.103+.31*fold)
	elif walling:
		var side=signf(a.wall_norm.dot(rot.x))
		rot=rot*Basis(ZAX,-side*.93)*Basis(SIDE,-.15)
		offset=Vector3(-side*.215,.21,0.)
		run=1.
	elif hanging:offset=Vector3(0,-.8,.074)
	elif riding:offset=Vector3(0,.605,.05)
	elif swimming:
		rot=rot*Basis(SIDE,-.94)
		offset=Vector3(.0,-.53,.73)
	elif roll:
		var stage=1.-a.roll/.32
		var angle=-stage*TAU
		rot=rot*Basis(SIDE,angle)
		offset=Vector3(0,.61,0)-Basis(SIDE,angle)*Vector3(0,.76,0)
	xf=Transform3D(rot,root+UP*launch+Basis(UP,yaw)*offset)
	var stride=sin(phase)
	var lift=absf(cos(phase))*.063*run
	var swing=run*.075*cos(phase)
	var crouch=.31 if stealth else 0.
	if roll:crouch=.43
	if is_player and a.landing>0. and on_floor:crouch+=.19*sin(clampf(a.landing/.19,0.,1.)*PI)
	var center=Vector3(swing*.27,.852+lift-crouch+bend,0.)
	if airborne and not hanging:center.y+=.104
	var lean=-.24*run if on_floor else -.28
	if stealth:lean-=.26
	if blocking:lean-=.18
	if ascent:lean=-.076-.06*cos(phase)
	if launch>.0:lean=.24
	if is_player and a.load=="brother":lean=-.37
	if riding:lean=-.23
	if hanging:lean=.22
	if fallen:lean=.07
	var thrust=0.
	var prep=0.
	var kind=""
	var twist=0.
	var weight=0.
	var chain=clampi(a.get("chain",1),1,3)
	# A school keeps its weapon drawn for the entire engagement.
	var sword=(a.get("strike_skill",a.skill) if attacking else a.skill)==3 if is_player else a.weapon=="sword" and a.disarm<=0.
	if is_player and a.atk in ["point","pull","ignite","burst","meteor","reflect","dive","dragon","vortex","roar","shell","ray","cyclone","darts"]:sword=false
	if is_player and a.atk in ["nine","blades","flash"]:sword=true
	if is_player and school>=0:sword=school==0
	if walling or hanging or swimming or riding or (is_player and a.vault>.0):sword=false
	var winding=is_player and a.charging
	if attacking:
		kind=a.atk if is_player else a.attack
		var progress=a.atk_t/maxf(.01,a.wind)
		weight=1.-smoothstep(a.wind+a.rec*.24,a.wind+a.rec,a.atk_t)
		prep=clampf(progress*1.9,0.,1.)*weight
		if kind in ["heavy","wave"]:prep=weight
		thrust=smoothstep(.58,1.,progress)
		if kind=="dragon":thrust=smoothstep(.71,1.,progress)
		if kind=="ray" and a.did_hit:
			thrust=.81+.19*cos((a.atk_t-a.wind)*TAU/.11667)
			prep=1.-smoothstep(.59,.74,a.atk_t-a.wind)
		if kind=="blades" and a.did_hit:
			thrust=smoothstep(.24,.45,a.atk_t-a.wind)
			prep=1.-smoothstep(.99,1.32,a.atk_t-a.wind)
		if kind=="flurry" and a.did_hit:
			chain=1 if a.get("slice",1)%2 else 2
			thrust=.5+.5*cos(PI*clampf(1.-a.get("slash_cd",0.)/.082,.0,1.))
			if a.get("slice",0)==13:thrust=1.
		if kind=="riposte":chain=3
	elif winding:
		prep=minf(1.,a.charge*3.2)
		kind="wave" if sword else "heavy"
	var power=kind in ["heavy","wave","mountain","meteor","cleave","dive","dragon","roar","vortex"]
	var both=kind in ["mountain","burst","reflect","ignite","stars","dragon","roar","vortex","blades","shell"]
	var flying=kind in ["meteor","dive","aircut","flash","cyclone"]
	var overhead=kind=="cleave" and not sword
	var reverse=chain==2 and kind in ["blade","palm","flurry"]
	var stab=kind in ["point","stab","thrust","riposte","nine"] or (chain==3 and kind=="blade")
	var turn=-1. if reverse else 1.
	if struggle:
		lean=-.39+.03*sin(elapsed*45.)
		twist=.46
		center.y-=.16
	elif prep>0. and not fallen:
		var drive=thrust*prep
		lean=lerpf(lean,.16-.54*thrust,prep)
		if both:lean=lerpf(lean,.03-.53*thrust,prep)
		twist=turn*prep*(-.81+1.59*thrust)
		if both:twist*=.19
		if kind=="arrow":twist=-.79*prep
		if kind in ["ignite","burst","reflect"]:lean=lerpf(-.52,.19,thrust)*prep
		if flying:lean-=prep*.48
		center+=Vector3(0.,-prep*(.22 if power else .104)+drive*.058,prep*.086-drive*.24)
		match kind:
			"dragon":
				twist=prep*lerpf(-1.14,.26,thrust)
				lean=prep*lerpf(.07,-.56,thrust)
				center+=Vector3(.121*prep-.25*drive,-.096*prep+.085*drive,.134*prep-.25*drive)
			"roar":
				lean=prep*lerpf(-.48,.34,thrust)
				center.y+=.141*drive
			"blades","shell":
				lean=prep*lerpf(.19,-.16,thrust)
				twist=prep*lerpf(-.32,.69,thrust)
			"cyclone","vortex":
				# The articulated kick already rotates both legs, including
				# the ankle defining the contact edge. Never spin it twice.
				if not hero_strike:
					var rotation=smoothstep(.0,.47 if kind=="cyclone" else .37,a.atk_t)
					xf.basis=rot*Basis(UP,TAU*rotation*(3. if kind=="cyclone" else 1.))
				lean=prep*(.43 if kind=="cyclone" else -.26)
			"ray","dart","darts":
				twist=prep*lerpf(-.93,.99,thrust)
				lean=prep*lerpf(.14,-.26,thrust)
			"flash":
				twist=prep*lerpf(-.74,1.09,thrust)
				lean=prep*lerpf(.17,-.86,thrust)
	elif stunned:lean=-.51
	elif yields:center.y-=.15
	elif deflect:
		lean=-.22
		twist=.78
		center.y-=.093
	elif blocking:
		twist=-.49
		center.y-=.091
	elif is_player and a.get("master_air",false) and airborne:
		lean=-.38
		twist=.66
	var tilt=Basis.IDENTITY
	if guarding:
		var depth=.83 if posture=="retreat" else .47
		center.y-=.053+sin(elapsed*3.6)*.008
		lean-=.102
		twist+=(-.51 if school!=2 else .39)*(1.-.47*run)
		if posture=="probe":lean-=.11;center.z-=.068
		if posture=="retreat":lean+=.26;center.y-=depth*.069
		if posture=="brace":center.y-=.098
	if stagger>0. and not fallen:
		# The struck segment receives the impulse before the hips shift.
		var amount=.31 if (blocking or steel) else (.24 if part=="leg" else .87)
		tilt=Basis(UP.cross(recoil).normalized(),recoil_weight*amount)
		twist+=recoil_sign*recoil_weight*(.74 if part=="chest" else .38)
		center-=UP*recoil_weight*(.22 if part in ["leg","hip"] else .079)
		if part=="leg":lean-=recoil_weight*.58
		if part=="hip":lean-=recoil_weight*.28
		center+=recoil*recoil_weight*(.058 if steel or blocking else .151)
	var torso=tilt*Basis(SIDE,lean)*Basis(UP,-.18*stride*run+twist)
	if posed:
		center=hp.center
		torso=hp.torso
		breathing=.0
		prep=hp.prep
		thrust=hp.drive
		run=0.
	var contact=defense_point(a,is_player,xf) if sword and not posed and not fallen and (deflect or blocking or (steel and stagger>.0)) else null
	var torso_top=center+torso*Vector3(0,.505+breathing,0.)
	var chest=center+torso*Vector3(0,.321,0.)
	var neck=torso_top+torso*UP*.098
	var fabric=(Color("909f9c") if a.wear else Color("333b4e")) if is_player else coat(a.role)
	if style=="brute":fabric=Color("4c4140")
	if style=="assassin":fabric=INK
	if style=="captain":fabric=Color("314969")
	if style=="archer":fabric=Color("3a645d")
	if not is_player and a.role=="villager":fabric=[Color("908479"),Color("798c82"),Color("856654")][a.order%3]
	# Wraps are attached to the pelvis. The torso can twist independently,
	# carrying the scabbard and hilt with it even in an aerial sword cut.
	var face="hero" if is_player else visage(a,style)
	if g.s.scene==22 and not is_player and a.id=="gang0":
		face="straw"
		fabric=Color("f0e2c8")
	var armored=face in ["guard","soldier","captain","flag","arrow"] or style=="brute"
	var traveler=face in ["hero","qing","masked","straw","escort","guild","jailer","marshal"]
	var hips=hp.pelvis if hero_strike else ID
	var head=hp.head if hero_strike else ID.slerp(torso,.35)
	var flare=.26*prep+.36*recoil_weight+(.62*hp.flare if hero_strike else .0)
	var long_coat=not (is_player or armored or traveler)
	var skirt_scale=Vector3(1.,1.56 if long_coat else 1.,1.)
	piece("body",center,torso,fabric)
	piece("armour" if armored else "lapel",center,torso)
	if traveler or face=="porter":piece("harness",center,torso)
	piece("sash",center,torso)
	if is_player or face in ["guild","trader","porter","escort"]:piece("bag",center,hips)
	piece("rear",center,hips*Basis(SIDE,-run*.38-flare*.46),fabric,skirt_scale)
	if not riding:piece("tabard",center,hips*Basis(SIDE,.09+.21*run+.25*flare),fabric.lightened(.35) if not is_player else Color.WHITE)
	var skull=(hp.skull if hero_strike else neck+head*UP*.171)-head*UP*.049
	if not fallen and not posed:
		skull+=recoil*recoil_weight*(.132 if part=="head" else .041)
	segment("neck",torso_top,skull)
	piece("face_"+face,skull,head)
	piece("hair",skull,head)
	if armored:
		piece("helm",skull,head)
		if face in ["guard","captain"]:piece("plume",skull,head)
	elif face in ["jailer","marshal","witness","runner"]:
		piece("clothcap",skull,head)
	elif face in ["straw","river"]:
		piece("strawhat",skull,head)
	else:
		piece("bun",skull,head)
		if face in ["inn","qing","vendor","healer"]:piece("pins",skull,head)
		if face=="master":piece("beard",skull,head)
		if face=="masked":piece("mask",skull,head)
	if face in ["hero","qing"] and not (is_player and a.load in ["brother","grain"]):
		piece("back",center,torso)
		var pommel=center+torso*Vector3(.382,.789,.161)
		piece("silk",pommel,Basis(SIDE,-.21-.72*run-.28*flare)*Basis(ZAX,.12*sin(phase+elapsed*3.)+.26*flare))
	if face=="hero" and (not is_player or not a.wear):
		piece("scarf",center,torso)
		var flutter=.15*sin(elapsed*3.86+phase)+.2*flare
		piece("streamer",center+hips*Vector3(-.091,.111,.128),hips*Basis(SIDE,-.35*run-.285*flare)*Basis(UP,flutter))
		if is_player:
			var knot=center+torso*Vector3(-.104,.539,.118)
			var tension=maxf(hp.flare,.36*prep) if hero_strike else run
			ribbon(xf*knot,rot,tension,delta)
	# Two-bone leg positions. Heel strike and foot lift use opposite phases.
	var bow_grip=Vector3.ZERO
	for side in [-1.,1.]:
		var cycle=phase+(PI if side>0 else 0.)
		var t=sin(cycle)
		var fwd=Vector3(.123*side,.092+maxf(0.,cos(cycle))*.31*run,-t*.465*run+.081*side*(1.-run))
		if (prep>.0 or struggle or blocking or deflect) and not fallen:
			var plant=1. if struggle or deflect else maxf(prep,.67 if blocking else .0)
			fwd=fwd.lerp(Vector3(.245*side,.092,turn*side*(.34 if power else .25)),plant*(1.-run*.5))
			if kind=="dragon":fwd=fwd.lerp(Vector3(.362*side,.092,.438*side-.111),prep)
		if airborne:
			fwd=Vector3(.17*side,.38+(.25 if side>0 else -.12),-.266 if side>0 else .456)
			if flying:fwd=Vector3(.19*side,.461-.18*side,.442+.227*side)
		if walling:fwd=Vector3(.165*side,.13+.24*maxf(0.,cos(cycle)),-t*.51)
		if ascent:
			fwd=Vector3(.182*side,.297+.286*t,-.398+.232*maxf(.0,cos(cycle)))
			fwd=fwd.lerp(Vector3(.134*side,.44+.233*side,.38-.49*side),sin(crown*PI))
		if launch>.0:fwd=Vector3(.26*side,.26+.13*t,.45*t)
		if kind=="cyclone":fwd=Vector3(.253*side,.83,-.756) if side>0. else Vector3(-.218,.18,.392)
		if is_player and a.get("master_air",false) and airborne and not attacking:
			fwd=Vector3(.177*side,.58 if side<0. else .35,-.36 if side<0. else .63)
		if riding:fwd=Vector3(.385*side,.31,-.125)
		if stealth:fwd.z+=side*.112
		if hanging:fwd=Vector3(side*.144,.068,.138+.08*side)
		if roll:fwd=Vector3(side*.148,.266,-.14)
		if guarding and run<.8:
			fwd=fwd.lerp(Vector3(.225*side,.092,side*(.21 if posture!="probe" else .29)),1.-run)
		if stagger>.0 and not posed and not fallen and not airborne:
			var stumble=(1.-stagger)*recoil_weight*3.1
			if side==recoil_sign:fwd+=recoil*stumble*.28+UP*stumble*.11
			if part=="leg" and side!=recoil_sign:fwd+=UP*recoil_weight*.31+recoil*recoil_weight*.21
		if fallen and getting_up>.0:fwd+=Vector3(side*.15,.016,.19*side)*sin(getting_up*PI)
		if enemy_strike:fwd=planted_foot(hp,side,airborne)
		var hip=center+Vector3(.113*side,0,0)
		fwd=hip+(fwd-hip).limit_length(.869)
		var knee=joint(hip,fwd,.445,.426,Vector3(.28*side,0,-1.))
		var sole=Basis(SIDE,-.12+cos(cycle)*.23*run)
		if hero_strike:
			fwd=hp.ankle if side>0. else hp.left_ankle
			knee=hp.knee if side>0. else hp.left_knee
			sole=hp.spin*Basis(UP,-.39*side+hp.torque*.34)*Basis(SIDE,-.16*hp.cocked)
			if hp.kick and side>0.:
				sole=Basis.looking_at(hp.toe,UP if absf(hp.toe.y)<.97 else SIDE)
		elif enemy_strike:
			sole=Basis(UP,-.39*side+hp.torque*.34)*Basis(SIDE,-.16*hp.cocked)
		elif not is_player and braced:sole=Basis(UP,-.31*side)
		var bend_skirt=clampf((hip.z-knee.z)*.91,-.23,.55)
		var flap=hips*Basis(ZAX,side*(.045+.18*flare+(.43 if riding else .0)))*Basis(SIDE,bend_skirt+.14*run)*Basis(UP,.0 if side>0. else 1.68)
		piece("skirt",center,flap,fabric,skirt_scale)
		segment("thigh",hip,knee,fabric.darkened(.14))
		segment("calf",knee,fwd,Color("454047"))
		if traveler or armored:segment("shin",knee,fwd)
		piece("boot",fwd,sole)
		# Elbow pole vectors bend the arms away from the body.
		var shoulder=torso_top+torso*Vector3(.239*side,-.011,0.)
		var wrist=shoulder+Vector3(.085*side,-.55+.17*run,.31*t*run-.074)
		if airborne:wrist=shoulder+Vector3(.54*side,-.123,.27*side)
		if walling:wrist=shoulder+Vector3(.417*side,-.137,.33*t-.042)
		if ascent:wrist=shoulder+Vector3(.064*side,.129-.341*t,-.415+.16*maxf(.0,cos(cycle)))
		if is_player and airborne and a.get("master_air",false):wrist=shoulder+Vector3(.49*side,.22*side,.26*side)
		if hanging:wrist=shoulder+Vector3(0,.21,-.347)
		if riding:wrist=shoulder+Vector3(-.076*side,-.335,-.455)
		if rolling_or_swim(roll,swimming):wrist=shoulder+Vector3(.044*side,.2,-.29)
		if blocking:wrist=shoulder+Vector3(-side*.131,.093*side,-.446+.074*side)
		if deflect:wrist=shoulder+Vector3(.153*side,.16*side,-.443-.064*side)
		if launch>.0:wrist=shoulder+Vector3(.425*side,.276+.157*t,-.31)
		elif struggle:wrist=shoulder+Vector3(.12*side,.088+.035*side,-.497)
		elif yields:wrist=shoulder+Vector3(.24*side,.475,-.104)
		elif stunned:wrist=shoulder+Vector3(.21*side,-.43,.07)
		elif prep>0. and not fallen:
			var hand=Vector3(.129*side,-.174,-.349)
			if kind=="arrow":
				hand=Vector3(-.145,-.031,-.547) if side<0. else Vector3(-.17,.068,-.14-.42*thrust)
			elif kind=="dragon":
				hand=Vector3(.077-side*.17,-.19+.114*side,-.31+.21*side)
				hand=hand.lerp(Vector3(-side*.097,.096+.087*side,-.598),thrust)
			elif kind=="roar":
				hand=Vector3(-side*.16,-.1,-.28).lerp(Vector3(.539*side,-.23,.14),thrust)
			elif kind=="vortex":
				hand=Vector3(.495*side,.188*side,-.139).lerp(Vector3(-.23*side,.28*side,-.41),thrust)
			elif kind=="shell":
				hand=Vector3(-.222*side,.014,-.314)
			elif kind=="blades":
				hand=Vector3(.16*side,.503,-.202).lerp(Vector3(-.11*side,.051,-.536),thrust)
			elif kind in ["ray","dart","darts","point"]:
				hand=Vector3(.14,.124,.287).lerp(Vector3(-.104,.06,-.59),thrust) if side>0. else Vector3(.12,.00,-.35).lerp(Vector3(-.255,-.23,.427),thrust)
			elif kind=="flash":
				hand=Vector3(.23,.51,.09).lerp(Vector3(-.292,-.269,-.432),thrust) if side>0. else Vector3(-.426,.131,.332)
			elif kind=="cyclone":hand=Vector3(.46*side,.11*side,.228*side)
			elif overhead:
				hand=Vector3(side*.04,.53,-.18).lerp(Vector3(-side*.082,-.18,-.551),thrust)
			elif both or kind=="heavy":
				if kind in ["burst","ignite","reflect","stars"]:
					hand=Vector3(-.186*side,.0,-.28).lerp(Vector3(.57*side,.155,-.103),thrust)
				else:hand=Vector3(.081*side,-.292,.064).lerp(Vector3(.017*side,.09,-.59),thrust)
			elif flying and kind!="aircut":
				hand=Vector3(side*.27,.05,.52) if side<0. else Vector3(.157,-.42,-.39)
			elif side>0. and sword:
				if stab:hand=Vector3(.12,-.18,.185).lerp(Vector3(-.113,.067,-.591),thrust)
				elif kind in ["wave","cleave"]:hand=Vector3(.084,.48,.18).lerp(Vector3(-.165,.036,-.576),thrust)
				else:hand=Vector3(.408*turn,.17*turn,-.114).lerp(Vector3(-.287*turn,-.153*turn,-.508),thrust)
			elif not sword and side==turn:
				if reverse:
					hand=Vector3(-.46,.10,-.081).lerp(Vector3(.328,-.077,-.476),thrust)
				elif chain==3 and kind=="palm":
					hand=Vector3(.08,-.31,.25).lerp(Vector3(-.26,.17,-.38),thrust)
				else:hand=Vector3(.125*side,-.227,.31).lerp(Vector3(-.123*side,.014,-.585),thrust)
			else:hand+=Vector3(side*.17,.103,.66)*thrust
			wrist=wrist.lerp(shoulder+hand,prep)
		elif stagger>.0 and not blocking:
			# Never recoil in a symmetric T-pose: the sword arm folds back
			# first while the free hand checks the struck side of the body.
			var displaced=Vector3(.35,.136,.289) if side>0. else Vector3(.18,-.18,-.27)
			if part=="leg":displaced=Vector3(.31*side,.09,-.29)
			wrist=wrist.lerp(shoulder+displaced,stagger)
		if side<0. and not is_player and a.weapon=="bow":
			if not attacking:wrist=shoulder+Vector3(-.026,-.264,-.317)
			bow_grip=wrist
		if is_player and a.load=="brother":wrist=shoulder+Vector3(.027,-.47,.247)
		if is_player and side>0. and g.bag_held():wrist=Vector3(.424,1.06,-.219)
		if is_player and side>0. and a.aim>0.:wrist=shoulder+Vector3(.11,.28,.34)
		if is_player and side>0. and a.throw>0.:wrist=shoulder+Vector3(0,.22,-.514)
		if guarding:
			wrist=ready_grip(wrist,shoulder,side,school,posture,run,a)
		if steel and stagger>.0 and not posed:
			wrist+=Vector3(.19*side,.12*side,.26)*stagger
		if contact!=null and side>0.:
			# Raise the guard from below and across the line of the blow.
			# The wielder must reach it through the elbow, never a detached blade.
			var below=contact+Vector3(.315,-.129,.04)
			wrist=wrist.lerp(below,.83)
		if fallen and getting_up>.0:
			var brace=rot.inverse()*(root+FWD*.25+SIDE*side*.35+UP*.047-xf.origin)
			wrist=wrist.lerp(brace,sin(PI*getting_up))
		if posed:
			if side>0.:wrist=hp.wrist
			elif hero_strike:wrist=hp.left_wrist
			elif enemy_strike and a.attack=="thrust":wrist=hp.wrist-hp.edge*.46
			else:wrist=shoulder+Vector3(.093,-.073,-.372).lerp(Vector3(-.37,.138,.379),hp.drive)
		wrist=shoulder+(wrist-shoulder).limit_length(.603)
		var elbow_pole=Vector3(.43*side,-.47,.758)
		if side>0. and chain==3 and kind=="palm":elbow_pole=Vector3(.67,-.05,-.73)
		var elbow=(hp.elbow if side>0. else hp.left_elbow) if hero_strike else joint(shoulder,wrist,.304,.3,elbow_pole)
		segment("sleeve",shoulder,elbow,fabric)
		segment("forearm",elbow,wrist)
		segment("cuff",elbow,wrist,fabric)
		if traveler or armored:segment("vamb",elbow,wrist)
		if armored:piece("pauldron",shoulder,torso)
		var closed=(sword and side>0.) or riding or (not is_player and a.weapon in ["spear","bow","shield","flag"] and a.disarm<=.0)
		var hand_frame=axial(wrist-elbow)
		if is_player and school==1 and not g.loaded() and hero_strike and side>0.:
			hand_frame=Basis.looking_at(hp.edge,UP if absf(hp.edge.y)<.96 else SIDE)
			piece("hand",wrist+hp.edge*.042,hand_frame)
		else:piece("grip" if closed else "hand",wrist,hand_frame)
		if is_player and not g.config.get("clean_fx",false) and (kind in ["mountain","burst","reflect","ignite","dragon","shell"] or (heat>.6 and a.skill==2)):
			var glow=clampf(maxf(prep,heat),0.,1.)
			orb(wrist,.122*glow,HONEY if prep>.42 else SCARLET,"bead")
		if is_player and side>0. and (kind in ["point","ray"] or (kind=="dart" and a.get("schools",[0,1,1,1,1])[4]==2)):
			var finger=(wrist-elbow).normalized()
			beam(wrist,wrist+finger*.195,.052,CYAN,"mark")
			orb(wrist+finger*.195,.074,SNOW,"bead")
		if side>0.:
			var edge=Vector3(.74,-.334,-.617) if is_player and not attacking else Vector3(.09,.29,-.95)
			if struggle:edge=Vector3(-.538,.77,-.356)
			elif deflect:edge=Vector3(-.89,.19,-.41)
			elif blocking:edge=Vector3(-.71,.65,-.27)
			elif prep>.0:
				if stab:edge=edge.lerp(FWD,prep)
				elif kind=="blades":edge=edge.lerp(FWD.rotated(SIDE,1.41-thrust*1.25),prep)
				elif kind=="flash":edge=edge.lerp(FWD.rotated(SIDE,1.19-thrust*1.77).rotated(UP,-1.07+thrust*1.64),prep)
				elif kind in ["wave","cleave"]:edge=edge.lerp(FWD.rotated(SIDE,1.91-thrust*2.19),prep)
				else:edge=edge.lerp(FWD.rotated(SIDE,.35*turn*(1.-2.*thrust)).rotated(UP,turn*(-1.21+thrust*1.58)),prep)
			if guarding and sword:edge=Vector3(.78,-.27,-.70).lerp(edge,run)
			if posed:edge=hp.edge
			elif contact!=null and wrist.distance_squared_to(contact)>.011:edge=wrist.direction_to(contact)
			elif steel and stagger>.0:edge=edge.rotated(UP,-.36*stagger).rotated(SIDE,.37*stagger)
			if is_player:
				if sword and not g.loaded():
					var lit=not g.config.get("clean_fx",false)
					blade(wrist,edge.normalized(),lit and (heat>.89 or kind=="flurry"),lit and (a.get("nine",0.)>.0 or thrust>.48 or deflect))
			elif a.role in ["escort","marshal","thief","palace","jailer","duelist","brawler","soldier"] and a.disarm<=0. and not yields:
				match a.weapon:
					"sword":blade(wrist,edge.normalized(),a.id=="blade" and g.s.duel and g.s.get("duel_round",1)>=3,false,a.role!="duelist")
					"bow":bow(bow_grip,wrist,prep*(1.-thrust))
					"spear":
						var tip=hp.edge if posed else FWD.rotated(SIDE,.96*(1.-prep))
						var length=wrist.distance_to(hp.tip) if posed else 2.08+thrust*.3
						piece("spear",wrist,axial(tip),Color.WHITE,Vector3(1.,length/2.08,1.))
					"flag":
						if g.s.flag:flag(wrist-UP*.61,.96,WINE)
					"shield":
						piece("shield",wrist+FWD*.186,axial(FWD))
	if is_player:
		if a.load=="brother":
			var aid=chest+Vector3(0.,-.236,.371)
			var carried=Basis(SIDE,-.215)*Basis(ZAX,.15)
			var face_pos=aid+carried*Vector3(-.081,.701,.0)
			piece("body",aid,carried,INDIGO)
			piece("lapel",aid,carried)
			piece("sash",aid,carried)
			for part_name in ["face_patient","hair","bun"]:piece(part_name,face_pos,carried*Basis(SIDE,-.51))
			for side in [-1.,1.]:
				var l=aid+carried*Vector3(.213*side,.475,.0)
				var e=chest+Vector3(.34*side,.292,.105)
				var h=chest+Vector3(.302*side,.19,-.178)
				segment("sleeve",l,e,INDIGO)
				segment("forearm",e,h)
				segment("cuff",e,h,INDIGO)
				piece("hand",h,axial(h-e))
				var k=chest+Vector3(.314*side,-.474,.122)
				var f=k+Vector3(.02*side,-.334,.232)
				segment("thigh",aid+SIDE*side*.105,k,INDIGO)
				segment("calf",k,f,GRAPH)
				piece("boot",f,Basis(SIDE,-.41))
		elif a.load=="grain":
			ball(chest+Vector3(0,.024,.344),Vector3(.63,.83,.56),PALE)
			beam(chest+Vector3(-.36,0,.37),chest+Vector3(.36,0,.37),.073,BROWN)
func rolling_or_swim(roll,swimming):return roll or swimming
func hero(p,dt):base(p,true,dt)
func fighter(a):base(a,false,.0167)
func bow(grip,wrist,draw):
	var nock=(grip+ZAX*.2).lerp(wrist,draw)
	piece("bow",grip)
	for side in [-1.,1.]:
		var tip=grip+UP*.678*side+ZAX*.243
		beam(tip,nock,.006,PALE)
	if draw>.11:piece("arrow",nock,axial(grip-nock))
func blade(wrist,dir,hot=false,keen=false,dao=false):
	var frame=axial(dir)*Basis(UP,.44 if dao else .91)
	piece("dao" if dao else "jian",wrist,frame)
	if not dao and (keen or hot):
		var bevel=frame.x*.027
		var end=wrist+frame.y*1.188
		var glow=HONEY if hot else CYAN
		beam(wrist+frame.y*.138+bevel,end+bevel*.09,.018,glow,"mark")
		beam(wrist+frame.y*.17,end,.015,SNOW,"mark")
		beam(wrist+frame.y*.138-bevel,end-bevel*.09,.016,glow,"mark")
func joint(a:Vector3,b:Vector3,l1:float,l2:float,pole:Vector3)->Vector3:
	var delta=b-a
	var d=clampf(delta.length(),.032,l1+l2-.001)
	var x=(d*d+l1*l1-l2*l2)/(2.*d)
	var y=sqrt(maxf(0.,l1*l1-x*x))
	var dir=delta.normalized()
	return a+dir*x+pole.slide(dir).normalized()*y
func ribbon(anchor:Vector3,rot:Basis,run,delta):
	var rebuild=last_pos.distance_squared_to(anchor)>3. or ribbons.is_empty() or elapsed<last_t
	var update=elapsed!=last_t or rebuild
	last_pos=anchor
	last_t=elapsed
	var dt=clampf(delta,.004,.035)
	if rebuild:ribbons=[[],[]]
	var corner=tailor.st("red",.0,.0)
	var span=tailor.st("red",1.,1.)-corner
	for j in range(2):
		var chain=ribbons[j]
		var sign1=1. if j==0 else -1.
		var prev=anchor
		var last_row=[]
		scarf_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in range(13):
			var u=k/12.
			var target=anchor+rot*Vector3((-.58+sin(u*5.-elapsed*4.)*.28+sign1*.2)*u, (.163+sin(7.*u-elapsed*6.+j)*.121)*u-.56*u*u*(1.-run)+sign1*.103*u, (1.17+run*.71)*u*(.92 if j>0 else 1.))
			if heat>.0:
				target+=rot*Vector3(.22*sin(14.*u-elapsed*13.+j),.61+.27*sin(9.*u-elapsed*17.+j),.42)*heat*u
			if rebuild:chain.append(target)
			if k==0:chain[k]=anchor
			elif update:
				var q=chain[k].lerp(target,clampf(dt*(14.8-4.*u),.04,.83))
				var step=(.116+run*.058+.039*heat)*(1. if j==0 else .91)
				chain[k]=prev+(q-prev).normalized()*step
			var center=chain[k]
			var width=(.076+.024*sin(u*PI))*(.62 if k==0 else .51 if k==12 else .84 if j>0 else 1.)
			var dir=rot*Vector3(.45+cos(u*6.+elapsed*4.)*.67,.78+sin(u*7.-elapsed*5.)*.25,0).normalized()
			var wind=rot*Vector3(-.38,.0,1.) if k==0 else center-prev
			var normal=wind.cross(dir).normalized()
			var row=[]
			for i in range(5):
				var v=i*.25
				var fold=.015*sin(13.*v+u*3.8-elapsed*3.7+j)
				var edge=wind*(.43*sin(v*17.)-.13) if k==12 else Vector3.ZERO
				row.append(center+dir*width*(1.-2.*v)+normal*fold+edge)
				if k==0 or i==0:continue
				var face=wind.cross(row[i-1]-row[i]).normalized()
				for code in [0,1,3,0,3,2]:
					var now=code%2
					var col=i-1+(code>>1)
					scarf_mesh.surface_set_normal(face)
					scarf_mesh.surface_set_uv(corner+Vector2((k-1+now)/12.,col*.25)*span)
					scarf_mesh.surface_add_vertex(row[col] if now else last_row[col])
			last_row=row
			prev=center
		scarf_mesh.surface_end()
func horse(pos,dir,phase,speed,tint):
	if not g.p.ride and g.p.pos.distance_squared_to(pos)>110.*110.:return
	preload("res://view/j_prop_mount.gd").draw(self,pos,dir,phase,speed,tint,g.p.ride)

func falling_or_busy(a,is_player):
	return a.stun>.0 or a.hit>.0 or (is_player and (a.evade>.0 or a.vault>.0))
func winding_or_loaded(a,is_player):
	return is_player and (a.charging or g.loaded() or a.throw>.0 or a.aim>.0)

func ready_grip(rest,shoulder,side,school,posture,run,a):
	var hand=Vector3(.049*side,-.219,-.38)
	if school==1:hand=Vector3(-.04*side,.07*side-.099,-.31+.168*side)
	elif school==2:hand=Vector3(.064*side,.14*side-.05,-.28-.056*side)
	elif side<0.:hand=Vector3(.083,.098,-.45)
	if a.get("weapon","")=="shield":hand=Vector3(-.16*side,-.12,-.466)
	if a.get("weapon","")=="bow":return rest
	if posture=="probe" and side>0.:hand+=Vector3(.04,-.18,.075)
	if posture=="retreat":hand+=Vector3(.08*side,-.18,.062)
	if posture=="brace":hand=Vector3(-.13*side,.12*side,-.407)
	return (shoulder+hand).lerp(rest,.91*run)

# Anchor the supporting foot ahead of the hip for a step-in. When the body
# drives forward keep the sole at floor height, never extending the shank.
func planted_foot(hp,side,airborne):
	var anticipation=hp.cocked
	var lift=sin(PI*clampf(anticipation,0.,1.))
	var rear=side<0.
	var step_len=.40 if hp.heavy else .31
	var x=(.148+.089*hp.prep)*side
	var y=.092
	var z=-.115*side
	if rear:z+=step_len*.55*hp.prep
	else:z-=step_len*hp.prep;y+=.099*lift
	if airborne:
		y+=.28 if rear else .43
		z+=.45 if rear else -.077
	if not airborne:
		var budget=.866*.866-pow(hp.center.y-y,2)-pow(.113*side-x,2)
		var foot_room=sqrt(maxf(0.,budget))
		z=clampf(z,hp.center.z-foot_room,hp.center.z+foot_room)
	return Vector3(x,y,z)


func defense_point(a,player,transform_pose):
	var events=g.s.get("h_trace",[])
	for i in range(events.size()-1,maxi(-1,events.size()-7),-1):
		var ev=events[i]
		if g.s.tick-ev.tick>5:break
		if not player and a.id!=ev.id:continue
		if ev.result not in ["被挡","被反制","格挡","精防","交刃","截招"]:continue
		if ev.point.distance_squared_to(a.pos)>6.25:continue
		return transform_pose.affine_inverse()*ev.point
	return null

