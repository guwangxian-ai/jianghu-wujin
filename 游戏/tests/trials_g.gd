extends "res://tests/playthrough.gd"
## Start from menu-equivalent setups. The three runs send movement and combat inputs only.
const Store=preload("res://core/record.gd")
const Props=preload("res://view/props.gd")
const Town=preload("res://view/town.gd")
var book
func check(ok,label,data=null):
	rows.append([label,ok,str(data) if data!=null else ""])
	if not ok:fails+=1
	print("PASS " if ok else "FAIL ",label," ",data if data!=null else "")
func _init():
	for arg in OS.get_cmdline_user_args():
		if arg=="--trace":trace=true
		if arg.begins_with("--out="):out=arg.substr(6)
	g=Sim.new()
	root.add_child(g)
	book=Store.new()
	inn()
	chase()
	first_flash()
	army()
	master()
	wine()
	if not out.is_empty():
		var file=FileAccess.open(out+"/日志/武侠三战.json",FileAccess.WRITE)
		if not file:
			push_error("三战日志写入失败")
			fails+=1
		else:
			file.store_string(JSON.stringify({"build":g.BUILD,"seed":g.s.seed,"checks":rows,"failures":fails},"\t"))
			file.close()
	print("G TRIALS ",rows.size()-fails," / ",rows.size())
	g.free()
	quit(1 if fails>0 else 0)
func inn():
	g.setup(18)
	check(g.s.act==18 and g.s.remaining==12 and g.p.rage==100. and g.fight.special_kind()=="blades" and book.valid(g.snapshot()),"酒楼满怒迎战十二刀")
	var furniture=Props.new()
	root.add_child(furniture)
	var hall=Town.new(furniture.library)
	root.add_child(hall)
	hall.begin()
	hall.wine_hall()
	hall.flush()
	hall.free()
	furniture.update(g)
	var all_clear=true
	for i in range(12):
		var a=g.n["gang"+str(i)]
		if not g.land.fits(a.pos,.212,1.57):
			all_clear=false
			print("起点重叠 ",a.id," ",a.pos)
	check(all_clear,"刀客落点不与桌椅重叠")
	step({"rage":true})
	run_steps(105)
	furniture.update(g)
	check(g.s.inn_ruin.size()>=6 and not g.land.named.inn_frag0.on and book.valid(g.snapshot()),"万剑归宗击碎桌凳，残片入档",[g.s.inn_ruin.size(),g.s.remaining,g.s.combat_log])
	furniture.free()
	for i in range(1800):
		if g.s.act==0:break
		var goal=g.story.act_target()
		if not goal.is_finite():break
		var block=false
		var facing=goal
		for j in range(12):
			var a=g.n["gang"+str(j)]
			if a.active and a.attacking and not a.struck and a.wind-a.atk_t<.13 and distance(a.pos)<2.65:
				block=true
				facing=a.pos
				break
		step({"axis":Vector2(0.,1.) if distance(goal)>1.63 and not block else Vector2.ZERO,"yaw":direction(facing),"guard":block,"attack":not block and i%17<3,"rage":not block and g.p.rage==100. and g.p.atk=="" and i%7==0})
		if trace and i%100==0:print("堂中 ",g.s.tick," ",g.p.hp," ",g.s.remaining," ",pos()," ",goal)
	check(g.s.complete and not g.s.act_fail and g.s.renown>=1,"酒楼退敌结算",[g.s.tick,g.p.hp,g.s.remaining,g.s.combat_log])
	g.retry()
	check(g.s.act==18 and g.land.named.inn_frag0.on and g.s.inn_ruin.is_empty() and g.s.remaining==12 and g.p.rage==100.,"酒楼重试复原人和物")
	run_steps(130,{"axis":Vector2(0.,-1.),"run":true})
	check(g.s.act_fail and not g.s.complete,"离开酒楼判败",pos())
	# Isolate a body impact rather than using the large area attack's direct damage.
	g.retry()
	var a=g.n.gang8
	g.fight.hit_npc(a,18.,40.,Vector3.FORWARD,14.,"hero","heavy")
	run_steps(30)
	check(g.s.inn_ruin.has(8) and not g.land.named.inn_frag8.on and a.pos.z< -36.,"击飞撞穿木屏，街巷通路打开",a.pos)
func chase():
	g.setup(19)
	var set_dressing=Props.new()
	root.add_child(set_dressing)
	set_dressing.update(g)
	set_dressing.free()
	check(g.s.act==19 and g.s.phase==2 and g.s.climate==6 and g.p.flight==2 and g.fight.special_kind()=="flash" and book.valid(g.snapshot()),"雷雨夜街面起跑")
	var takeoffs=0
	var duel=false
	var climb=false
	var leap=false
	var event=false
	var heading=false
	for i in range(400):
		if pos().z<=-47.35:heading=true
		var jump=i==0
		if heading and takeoffs<2 and pos().x>24.+12.*takeoffs and g.p.ground:
			jump=true
			takeoffs+=1
		var a=g.n.gang0
		if a.leap>0.:leap=true
		if g.p.ascent:climb=true
		if a.attacking and a.leap>0. and not g.p.ground and pos().y>5.:
			duel=true
			if not event and a.atk_t>.01:event=true
		step({"axis":Vector2(0.,1.),"yaw":PI*.5 if heading else 0.,"jump":jump,"run":true,"rage":event})
		if trace and i%16==0:print("飞檐 ",i," ",pos()," ",a.pos," ",g.s.beat," ",a.phase," ",a.attack," ",a.hp," ",g.p.atk)
		if g.p.ground and pos().x>=40.5 and pos().y>4.:break
	check(climb and leap and g.s.beat==3 and takeoffs==2,"正面上墙，追过两条街巷",[pos(),g.s.beat,takeoffs])
	check(duel and g.n.gang0.hp<g.n.gang0.max_hp and g.s.combat_log.get("天外飞仙",0)>0,"空中回剑与天外飞仙交锋",[g.n.gang0.hp,g.s.combat_log,g.journal.slice(-5)])
	for i in range(420):
		if g.s.act==0:break
		var goal=g.n.gang0.pos
		step({"axis":Vector2(0.,1.) if distance(goal)>1.46 else Vector2.ZERO,"yaw":direction(goal),"attack":i%16<3})
	check(g.s.complete and not g.s.act_fail and pos().y>3.8,"第三座屋脊截下夜行人",[g.s.tick,pos(),g.n.gang0.pos,g.n.gang0.hp])
	g.retry()
	check(g.s.act==19 and g.s.beat==0 and pos()==at(21.,40.) and g.n.gang0.hp==g.n.gang0.max_hp,"追杀重试返回街面")
func first_flash():
	# A player can press V at the earliest cue, releasing movement before the counter.
	g.setup(19)
	var east=false
	var first=false
	var second=false
	var done=false
	for i in range(390):
		if pos().z<=-47.35:east=true
		var cmd={"yaw":PI*.5 if east else 0.,"axis":Vector2(0,1),"jump":i==0,"run":true}
		if pos().x>24. and not first:
			cmd.jump=true
			first=true
		if pos().x>36. and not second:
			cmd.jump=true
			second=true
		if g.s.beat==3:
			cmd={"yaw":direction(g.n.gang0.pos),"rage":not done}
			done=true
		step(cmd)
	check(done and g.n.gang0.hp<g.n.gang0.max_hp and g.p.under==g.land.named.north_shop_roof.id,"最早提示时放飞仙，松手也能站上对面屋顶",[pos(),g.n.gang0.pos,g.p.under,g.s.combat_log])
	g.retry()
	walk(18.,38.,.32)
	run_steps(200,{"axis":Vector2(-1.,0.),"yaw":0.,"run":true})
	check(g.s.act_fail and not g.s.complete,"偏离北街追杀失败",pos())
func army():
	g.setup(20)
	check(g.s.act==20 and g.s.soldiers==100 and g.s.arrows.size()==10 and g.n.troop4.guard and g.fight.special_kind()=="dragon" and g.p.rage==100. and book.valid(g.snapshot()),"百人开阵，十弩齐发")
	step({"rage":true})
	run_steps(90)
	check(g.s.beat==1 and g.s.remaining<85 and g.s.arrows.is_empty() and g.p.hp==100. and g.s.combat_log.get("掌浪命中",0)>=18,"迎箭破盾，掌浪推开中路",[g.s.remaining,g.p.hp,g.s.morale,g.s.combat_log])
	var lane=true
	for id in g.people.troops:
		var a=g.n[id]
		if g.story.standing(a) and a.pos.x<150. and absf(a.pos.z+20.)<1.:lane=false
	check(lane,"中路实际无站立敌人")
	for i in range(1200):
		if g.s.act==0:break
		var toward=at(175.,20.)
		var move=distance(toward)>1. and g.n.witness.pos.x>pos().x-8.5
		step({"axis":Vector2(0.,1.) if move else Vector2.ZERO,"yaw":direction(toward),"run":true,"evade":move and i%74==0})
		if trace and i%120==0:print("破阵 ",pos()," ",g.n.witness.pos," ",g.n.witness.hp," ",g.p.hp)
	check(g.s.complete and g.s.witness_ok and not g.s.act_fail,"护送谢六穿过东门",[g.s.tick,pos(),g.n.witness.pos,g.n.witness.hp,g.p.hp])
	g.retry()
	check(g.s.act==20 and g.s.remaining==100 and g.n.troop4.guard and g.s.arrows.size()==10,"重试还原战阵和箭雨")
	run_steps(135,{"axis":Vector2(0.,1.),"run":true})
	check(pos().x<141. and g.p.hp<100. and g.s.beat==0,"不出手硬闯会受箭而被盾兵拦住",[pos(),g.p.hp,g.s.beat])
	g.retry()
	run_steps(110,{"axis":Vector2(0.,-1.),"run":true})
	check(g.s.act_fail and g.s.battle==3 and not g.s.complete,"离阵失败可重试",[pos(),g.s.battle])
func master():
	g.setup(4)
	if not use("npc_blade") or not choose("duel_three"):
		check(false,"叶青约战入口")
		return
	for i in range(1450):
		if not g.s.duel:break
		var goal=g.n.blade.pos
		step({"yaw":direction(goal),"axis":Vector2(0.,1.) if distance(goal)>1.57 else Vector2.ZERO,"attack":i%14<3})
	var read=false
	for entry in g.journal:
		if entry[1]=="识破":read=true
	check(read and not g.s.token,"三式能识破反复轻击",[g.s.duel_round,g.p.hp,g.journal.slice(-5)])
func wine():
	g.setup(0)
	walk(25.,31.,.28)
	turn(25.,32.8)
	step({"attack":true})
	run_steps(39)
	check(g.s.inn_ruin.has(0) and g.s.renown<0 and book.valid(g.snapshot()),"自由江湖损物留案并扣声望",[pos(),g.s.inn_ruin,g.s.renown])
	var before=g.s.cash
	var cost=g.s.inn_ruin.size()*3
	walk(30.35,31.35,.26)
	turn(31.55,31.4)
	check(use("npc_inn") and choose("restore_inn") and g.s.cash==before-cost and g.s.inn_ruin.is_empty(),"向掌柜赔桌案可恢复",[pos(),g.s.cash])
	# Isolate both delayed feud outcomes, preserving the normal in-world dialogue and timers.
	g.setup(0)
	g.story.market_result(false)
	var pending=g.snapshot()
	walk(30.35,31.35,.26)
	turn(31.55,31.4)
	check(use("npc_inn") and choose("inn_peace") and g.s.raid_at==0. and g.s.feud==0,"托掌柜说和，免去寻仇",g.s.cash)
	g.restore(pending)
	run_steps(2530)
	check(g.s.brawl==1 and g.s.raid and g.s.brawl_engaged and g.n.gang0.active and distance(g.n.gang3.pos)<6.,"未说和时青衣帮循仇堵门",[g.s.time,g.n.gang3.pos])
