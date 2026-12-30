extends SceneTree
const Sim=preload("res://core/game.gd")
const Store=preload("res://core/record.gd")
var g=Sim.new()
var crossed=0
var cast_ticks=[]
var east=false
const FORWARD=Vector2(0.,1.)
const DEFAULT_SCHOOLS={18:0,19:2,20:1}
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


func _init():
	root.add_child(g)
	var fails=0
	var store=Store.new("user://sunset-test/"+str(OS.get_process_id()))
	for full in [false,true]:
		for m in 3:
			g.setup(22,271207,m,full)
			var p=g.p
			var s=g.s
			var casts=[]
			if not store.save(g):
				print("BAD SAVE ",store.error)
				fails+=1
			var slot=store.load_game(1)
			if slot.size():
				g.restore(slot)
				p=g.p
				s=g.s
			else:fails+=1
			var initial=p.rage
			for i in 4800:
				if s.act==0:break
				var k=chase() if g.frame_pause<=0 else {}
				var before=p.rage
				g.step(k)
				if full and m==1 and s.tick%30==0:print("TRACE ",s.tick," ",p.pos," ",g.n.gang0.pos," ",s.pursuit_street," ",p.h_move)
				if before>p.rage:casts.append(s.tick)
			var ok=initial==(100. if full else 70.) and s.complete and not s.act_fail and p.hp>0. and casts.size()>0
			print("Sunset ",g.H_NAMES[m]," fury=",initial," frames=",s.tick," casts=",casts," hp=",p.hp," foe=",g.n.gang0.hp," ok=",ok," ",g.fail_reason)
			if not ok:fails+=1
	print("SUNSET failures=",fails)
	g.free()
	quit(0 if fails==0 else 1)
