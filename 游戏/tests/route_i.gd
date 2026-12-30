extends SceneTree
## Deterministic I battle routes. Only live movement and button input after setup.
## Godot --headless --path 游戏 --script res://tests/route_i.gd -- [--all] [--trace] [--scene=19] [--school=2]
const Sim=preload("res://core/game.gd")
const FORWARD=Vector2(0.,1.)
const DEFAULT_SCHOOLS={18:0,19:2,20:1}
var g=Sim.new()
var trace=false
var crossed=0
var east=false
var cast_ticks=[]

func _init():
	var scene=0
	var school=-1
	var all=false
	for arg in OS.get_cmdline_user_args():
		if arg=="--trace":trace=true
		if arg=="--all":all=true
		if arg.begins_with("--scene="):scene=arg.substr(8).to_int()
		if arg.begins_with("--school="):school=arg.substr(9).to_int()
	var failures=0
	if scene not in [0,18,19,20] or school not in [-1,0,1,2]:failures+=1
	else:
		for i in DEFAULT_SCHOOLS:
			if scene and scene!=i:continue
			var styles=[0,1,2] if all else [DEFAULT_SCHOOLS[i] if school<0 else school]
			for style in styles:
				if not run_route(i,style):failures+=1
	g.free()
	print("ROUTES_I failures=", failures)
	quit(1 if failures else 0)

func facing(pos):
	var v=pos-g.p.pos
	return atan2(v.x,-v.z)

func run_to(pos):
	return {"yaw":facing(pos),"axis":FORWARD,"run":true}

func duel(a):
	var p=g.p
	var d=p.pos.distance_to(a.pos)
	var keys={"yaw":facing(a.pos)}
	if p.h_id in [13,14,15,16]:return keys
	if p.rage>=100. and d<6.5:keys.rage=true
	elif p.stun>0. or p.down>0. or p.evade>0.:return keys
	elif p.counter>0.:keys.attack=true
	elif a.attacking and a.target=="hero" and not a.struck and a.wind-a.atk_t<.06 and d<2.8 and p.atk=="":keys.guard=true
	elif p.atk=="" and d>1. and d<5. and p.i_q==0:keys.point=true
	elif p.atk=="" and d<7. and p.i_e==0:keys.pull=true
	elif p.atk=="" and d>2.12:return run_to(a.pos)
	elif (p.atk=="" or (p.h_frame==10 and p.chain<6)) and not g.frame.get("attack",false):keys.attack=true
	return keys

func hall():
	var target=null
	var best=INF
	for j in range(12):
		var a=g.n["gang"+str(j)]
		if not g.story.standing(a):continue
		var score=a.pos.distance_to(g.p.pos)
		if a.attacking and not a.struck:score-=.76
		if score<best:
			best=score
			target=a
	return duel(target) if target!=null else {}

func chase():
	var p=g.p
	var a=g.n.gang0
	if g.s.pursuit_street or a.get("h_falling",false):
		if p.pos.y>1.25:return run_to(Vector3(p.pos.x,0.,-40.65))
		if a.pos.y<1.25:return duel(a)
		return run_to(Vector3(48.,0.,-40.6))
	if p.pos.z<=-47.4:east=true
	if p.pos.x>39.8 or (a.get("engaged",false) and absf(p.pos.y-a.pos.y)<1.6):return duel(a)
	var keys={"yaw":PI*.5 if east else 0.,"axis":FORWARD,"run":true,"jump":g.s.tick==14}
	if east and crossed<2 and p.pos.x>23.7+12.*crossed and p.ground:
		keys.jump=true
		crossed+=1
	if a.phase==2 and not p.ground and p.pos.x>36.45 and p.i_q==0:keys.point=true
	return keys

func army():
	var p=g.p
	var witness=g.n.witness
	var keys={"yaw":PI*.5}
	if g.s.tick<33:
		keys.guard=g.s.tick>=18
	elif cast_ticks.is_empty():
		if p.rage>=100.:keys.rage=true
		elif p.i_e==0:keys.pull=true
		elif p.atk=="":keys.point=p.i_q==0
		if p.atk=="" and p.pos.x<138.5:
			keys.axis=FORWARD
			keys.run=true
		elif p.atk=="" and not keys.get("point",false):keys.attack=true
	elif p.atk=="" and p.pos.x<173.:
		if p.pos.distance_to(witness.pos)<6.5 or p.pos.x>171.:
			return run_to(Vector3(175.,0.,-20.))
	return keys

func run_route(scene,school):
	g.setup(scene,271207,school,false)
	var p=g.p
	var s=g.s
	var witness=g.n.witness
	var start_fury=p.rage
	crossed=0
	east=false
	cast_ticks=[]
	var start_ok=start_fury==[0.,30.,60.][scene-18] and not s.practice_full
	var frames=0
	for f in range(2600):
		if s.act==0:break
		var keys={}
		if g.frame_pause<=0.:
			match scene:
				18:keys=hall()
				19:keys=chase()
				20:keys=army()
		var before=p.rage
		g.step(keys)
		frames+=1
		if p.rage<before:cast_ticks.append(s.tick)
		if trace and (f%60==0 or p.rage<before):
			print(" @",s.tick," ",p.pos," hp=",p.hp," fury=",p.rage," ",p.h_move," left=",s.remaining," foe=",g.n.gang0.pos," ",g.n.gang0.hp," witness=",witness.pos," ",witness.hp)
	var ok=start_ok and s.complete and not s.act_fail and p.hp>0.
	match scene:
		18:ok=ok and g.n.inn.hp>0.
		19:ok=ok and s.combat_log.get("直上",0)>0 and s.combat_log.get("翻檐",0)>0
		20:
			ok=ok and witness.hp>0. and p.pos.x>=171.5 and witness.pos.x>=171.7
			ok=ok and absf(p.pos.z+20.)<=4.4 and absf(witness.pos.z+20.)<=4.4
	print("ROUTE ",scene," ",g.H_NAMES[school]," start=",start_fury," ok=",ok," ticks=",s.tick," frames=",frames," hp=",p.hp," rage=",p.rage," left=",s.remaining," cast_ticks=",cast_ticks)
	if not ok:print(" last signal=",g.fail_reason," hero=",p.pos," foe=",g.n.gang0.pos," t=",s.tick)
	if scene==20:print("escort ",p.pos," ",witness.pos," hp=",witness.hp)
	print(" ",s.combat_log)
	return ok
