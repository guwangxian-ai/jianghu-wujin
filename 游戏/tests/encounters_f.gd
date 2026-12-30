extends "res://tests/playthrough.gd"
## Drive playable encounters by simulation input without touching save slots.
## The last fixtures isolate morale and pursuit without replaying the whole town.
func check(ok,label,detail=null):
	rows.append([label,ok,str(detail) if detail!=null else ""])
	if not ok:fails+=1
	print("PASS " if ok else "FAIL ",label," ",detail if detail!=null else "")
func _init():
	for arg in OS.get_cmdline_user_args():
		if arg=="--trace":trace=true
		if arg.begins_with("--out="):out=arg.substr(6)
	g=Sim.new()
	root.add_child(g)
	duel()
	street()
	field()
	consequences()
	if not out.is_empty():
		var file=FileAccess.open(out+"/日志/交锋专项.json",FileAccess.WRITE)
		if not file:
			push_error("交锋专项报告写入失败")
			fails+=1
		else:
			file.store_string(JSON.stringify({"build":g.BUILD,"seed":g.s.seed,"checks":rows,"failures":fails},"\t"))
			file.close()
	print("ENCOUNTERS ",rows.size()-fails," / ",rows.size())
	g.free()
	quit(1 if fails>0 else 0)
func duel():
	g.setup(4)
	check(use("npc_blade") and choose("duel_three") and g.s.duel_round==1,"三式入口")
	var rounds=[]
	var bind={}
	for i in range(1800):
		if not g.s.duel:break
		if g.s.duel_round not in rounds:rounds.append(g.s.duel_round)
		var a=g.n.blade
		var block=a.attacking and not a.struck and a.wind-a.atk_t<=.12
		var action={"axis":Vector2(0,1) if distance(a.pos)>1.54 else Vector2.ZERO,"yaw":direction(a.pos),"guard":block,"attack":not block and i%16<3}
		if g.s.duel_round==2 and g.s.clash_ready:action.attack=false
		if g.s.clash>0.:
			if bind.is_empty():bind=g.snapshot()
			action={"point":g.s.clash<.9}
		step(action)
		if trace and i%80==0:print("   ",g.s.tick," ",g.s.duel_round," ",pos()," ",g.p.hp," ",a.pos," ",a.hp," ",a.poise," ",g.p.rage)
	check(rounds==[1,2,3] and g.s.token and g.s.complete and g.s.renown==1 and not g.s.duel,"三阶段胜负和声望",[rounds,g.s.tick,g.p.hp,g.journal.slice(-5)])
	check(not bind.is_empty(),"近身架剑")
	if bind.is_empty():return
	for key in ["attack","evade","point","rage","timeout"]:
		g.restore(bind)
		for i in range(90):
			if g.s.clash<=0.:break
			var frame={}
			if i==18 and key!="timeout":frame[key]=true
			step(frame)
		var ok=false
		match key:
			"attack":ok=g.n.blade.poise<=40.
			"evade":ok=g.p.evade>0.
			"point":ok=g.n.blade.stun>1.
			"rage":ok=g.p.rage==bind.p.rage-50. and g.n.blade.hp<bind.people.blade.hp
			"timeout":ok=g.p.stun>0. and g.p.poise<bind.p.poise
		check(ok and g.s.clash==0.,"架剑分支 "+key,g.journal[-1])
func street():
	g.setup(8)
	g.story.quick_fight()
	check(g.s.quick_fight and g.p.rage==30 and g.s.wave==1 and g.p.lock=="gang0","街战快打")
	var reserve=false
	var highest=0
	var orders=[]
	var arrows=0
	var first_full=-1
	var gap={}
	for i in range(2400):
		if g.s.brawl!=1:break
		if g.s.wave_due>0. and gap.is_empty():gap=g.snapshot()
		if g.s.wave==2:reserve=true
		var who=""
		var near=500.
		var block=false
		var defense=""
		for j in range(4):
			var a=g.n["gang"+str(j)]
			if not g.fight.available_enemy(a):continue
			var d=distance(a.pos)
			if d<near:
				near=d
				who=a.id
			if a.attacking and a.attack not in orders:orders.append(a.attack)
			if a.attacking and not a.struck and a.wind-a.atk_t<.13 and d<2.6:
				block=true
				defense=a.id
		if not g.s.arrows.is_empty():arrows+=1
		if who=="":
			step({})
			continue
		var action={"axis":Vector2(0,1) if near>1.6 else Vector2.ZERO,"yaw":direction(g.n[defense if block else who].pos),"guard":block,"attack":not block and i%17<3}
		if g.p.rage>=100. and not block and g.p.atk=="":
			action.rage=true
			action.attack=false
		step(action)
		if first_full<0 and g.p.rage>=100.:first_full=g.s.tick
		highest=maxi(highest,g.people.active_attacks)
		if trace and i%90==0:print("   ",g.s.tick," ",g.s.wave," ",pos()," ",g.p.hp," ",g.p.rage," ",g.s.morale," ",who," ",g.p.atk)
	check(reserve and g.s.complete and g.s.feud==1 and g.s.brawl==2,"两波援军及积怨",[g.s.tick,g.p.hp,orders,arrows,g.s.combat_log])
	check(g.s.combat_log.get("惊鸿十三式",0)>0 and highest<=2,"满怒用剑与双人攻势上限",[highest,first_full])
	var lingering=gang_count()
	run_steps(135)
	check(lingering>0 and gang_count()==0,"胜负先结算，击飞后再退场",lingering)
	check(not gap.is_empty(),"第一波收势")
	if not gap.is_empty():
		g.restore(gap)
		run_steps(115)
		check(g.s.wave==2 and g.s.brawl==1 and g.n.gang3.weapon=="bow" and g.n.gang1.style=="brute","间歇读档不跳波")
		var arrows_seen=false
		for i in range(180):
			step()
			for shot in g.s.arrows:
				if shot.origin=="gang3" and shot.target=="hero":arrows_seen=true
		check(arrows_seen,"弓手放箭",g.s.volley_at)
	g.retry()
	check(g.s.quick_fight and g.s.wave==1 and g.s.morale==100 and g.p.rage==30 and g.p.hp==100.,"重试保留快打，重置士气")
func gang_count():
	var total=0
	for j in range(4):
		if g.n["gang"+str(j)].active:total+=1
	return total
func field():
	g.setup(6)
	var flag=g.n.troop95
	g.fight.hit_npc(flag,0.,7.,Vector3.RIGHT,2.,"hero","pull")
	run_steps(12)
	var retreating=0
	var surrender=0
	for id in g.people.troops:
		var a=g.n[id]
		if a.intent=="rout" and not g.fight.hostile(a):retreating+=1
		if a.intent=="yield" and not g.fight.hostile(a):surrender+=1
	check(not g.s.flag and g.s.morale<=28 and retreating>0 and surrender>0,"断旗使守军溃逃及求饶",[g.s.morale,retreating,surrender])
	play(6)
	check(g.s.complete and g.s.witness_ok and g.s.renown==1,"护送目标仍须出阵")
func consequences():
	g.setup(8)
	play(8)
	check(g.s.renown==1 and g.s.feud==0 and g.s.cash==17,"和平护摊")
	g.p.hp=40.
	g.life.talk("vendor")
	var helped=choose("honor_fruit")
	g.life.talk("vendor")
	var repeat=false
	for option in g.dialog.actions:
		if option[1]=="honor_fruit":repeat=true
	g.life.close()
	check(helped and not repeat and g.p.hp==70.,"口碑回礼每日一次")
	g.setup(8)
	g.s.feud=2
	g.people.deploy_gang(1)
	check(g.n.gang1.style=="brute" and g.n.gang2.weapon=="bow","积怨改变后续兵种")
	g.setup(8)
	var k=g.law.incident("assault",pos(),2,"vendor")
	g.law.confirm(k,"guard2",pos())
	g.law.confirm(k,"guard2",pos())
	check(g.s.renown==-1 and g.s.market_harm,"指认损声望且单案只算一次")
	g.p.combat=8.
	var before=watch_count()
	for i in range(120):g.law.reinforce(.05)
	check(watch_count()==before+1 and g.s.watch_called,"追捕哨声调来一名巡捕")
	g.law.stand_down()
	check(g.s.watch_time==0. and not g.s.watch_called,"追捕结束清除增援")
func watch_count():
	var total=0
	for id in g.people.officers:
		if g.n[id].intent=="pursue":total+=1
	return total
