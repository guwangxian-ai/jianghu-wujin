extends SceneTree
## Reproducible combat fixtures. Use the same input, movement, timing, strike and
## collision code as the playable encounters. No calls to damage or cast helpers.
const Sim=preload("res://core/game.gd")
const Records=preload("res://core/record.gd")
const V=Vector3.RIGHT
var g
var records
var rows=[]
var failures=[]
var events={}
func _init():
	var out=ProjectSettings.globalize_path("res://../验收/G版")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out+"/日志"))
	records=Records.new(out+"/运行测试/武学/")
	g=Sim.new()
	root.add_child(g)
	loadout()
	buffer()
	techniques()
	finishes()
	tricks()
	heavy()
	inner()
	pursuit()
	saves()
	var log=FileAccess.open(out+"/日志/武学专项.json",FileAccess.WRITE)
	if log:
		log.store_string(JSON.stringify({"build":g.BUILD,"seed":g.s.seed,"checks":rows,"failures":failures},"\t"))
		log.close()
	else:failures.append("写入报告失败")
	print("SCHOOLS ",g.BUILD," ",rows.size()-failures.size(),"/",rows.size(),"  ",failures)
	g.free()
	quit(1 if failures else 0)
func check(ok,title,observation):
	rows.append([title,bool(ok),str(observation)])
	if not ok:failures.append(title)
	print("PASS " if ok else "FAIL ",title,"  ",observation)
func tick(frame={}):
	for i in range(30):
		if g.frame_pause<=0.:break
		g.step({})
	g.step(frame)
	for effect in g.effects:events[effect[0]]=events.get(effect[0],0)+1
	g.effects.clear()
	g.sounds.clear()
func wait_ticks(count,frame={}):
	for i in range(count):tick(frame)
func stage(gaps=[1.5]):
	g.setup(8)
	g.p.pos=g.at(31,39.)
	g.p.yaw=PI*.5
	g.p.face=V
	g.p.skill=3
	events={}
	for a in g.n.values():a.active=false
	for i in range(gaps.size()):
		var a=g.n["gang"+str(i)]
		a.active=true
		a.pos=g.p.pos+V*gaps[i]
		a.face=Vector3.LEFT
		a.max_hp=600.
		a.hp=600.
		a.guard=false
		a.weapon="sword"
		a.cool=99.
		a.stun=20.
		a.style=""
	return g.n.gang0
func incoming(a,ticks=2):
	a.attacking=true
	a.attack="cut"
	a.target="hero"
	a.aim=(g.p.pos-a.pos).normalized()
	a.struck=false
	a.atk_t=0.
	a.wind=ticks/60.
	a.rec=.3
func arrow(distance):
	g.s.arrows.append({"pos":g.p.pos+Vector3.UP+V*distance,"vel":-V*4.,"target":"hero","origin":"gang0","ttl":2.})
func ultimate(slot,option):
	g.fight.equip(slot-1,option)
	g.p.rage=100.
	tick({"art"+str(slot):true,"rage":true})
func loadout():
	stage()
	var choices=[]
	for row in range(9):
		var names=[]
		var ok=true
		for idx in range(1,g.fight.option_count(row)+1):
			g.fight.equip(row,idx)
			names.append(g.fight.option_name(row,idx))
			if g.fight.explanation(row,idx)=="" or names[-1]=="" or g.fight.selected(row)!=idx:ok=false
		g.fight.equip(row,0)
		g.fight.equip(row,99)
		choices.append(names.size())
		check(ok and g.fight.selected(row)==names.size(),"搭配 · "+g.fight.LOADOUT[0][row],names)
	check(choices==[2,4,4,3,3,4,4,9,5],"九栏搭配完整",choices)
	for slot in range(1,5):
		tick({"art"+str(slot):true,"school":true})
		tick()
	check(g.p.schools==[0,1,1,1,1],"Y 只切换当前门类并能循环",g.p.schools)
	tick({"art3":true,"attack":true})
	g.fight.equip(2,3)
	tick({"school":true})
	check(g.p.schools[3]==1 and g.p.atk=="blade","蓄势和出招中不得换招",g.p.atk)
func buffer():
	for slot in [2,3]:
		var a=stage()
		var stages=[]
		for i in range(88):
			tick({"art"+str(slot):i==0,"attack":i in [0,3,7]})
			if g.p.atk!="" and g.p.chain not in stages:stages.append(g.p.chain)
		var expected=8.+9.+12. if slot==2 else 13.+14.+17.
		check(stages==[1,2,3] and g.s.stats.attack==3 and g.p.manual==3 and a.hp==600.-expected,"快速三点 · "+str(slot),[stages,a.hp,g.p.manual])
	stage()
	for i in range(90):tick({"attack":i in [0,3,7],"guard":i>=12 and i<=28})
	check(g.s.stats.attack==1 and g.p.queued_taps==0,"举刀防守清空后两击",g.s.stats.attack)
	stage()
	for i in range(112):tick({"attack":i in [0,3,5,7,9,11,13]})
	check(g.s.stats.attack==3 and g.p.atk=="","连续猛点最多预存两击",g.s.stats.attack)
	stage()
	g.fight.equip(1,2)
	g.p.rage=100.
	for i in range(77):tick({"art2":i==0,"attack":i in [0,3,5],"rage":i==7})
	check(g.s.stats.attack==2 and g.s.combat_log.get("降龙十八掌")==1 and g.p.queued_taps==0 and g.p.rage==0.,"连点途中按 V，前一击命中后优先发绝招",[g.s.stats.attack,g.s.combat_log])
func techniques():
	var a=stage()
	g.fight.equip(2,2)
	incoming(a,23)
	tick({"attack":true})
	wait_ticks(27)
	check(a.hp==579. and g.p.hp==100. and not a.attacking and g.s.combat_log.get("破式")==1,"独孤轻剑迎刃截招",[a.hp,g.s.combat_log])
	for school in [1,2,3]:
		a=stage([5.,8.])
		g.fight.equip(3,school)
		tick({"art4":true,"attack":true})
		wait_ticks(11)
		var expected=[593.,591.,587.][school-1]
		check(a.hp==expected and g.n.gang1.hp==(591. if school==2 else 600.),"远攻轻击 · "+g.fight.option_name(3,school),[a.hp,g.n.gang1.hp])
	stage()
	g.p.rage=99.
	tick({"rage":true})
	check(g.p.rage==99. and g.s.stats.attack==0,"未满怒保留怒气",g.p.rage)
	stage()
	g.p.qi=17.
	g.p.qi_time=0.
	tick({"point":true})
	tick({"chase":true})
	check(g.s.stats.attack==0 and g.p.qi==17. and g.p.pos.x==31.,"内力不足不追身、不发奇招",[g.p.qi,g.p.pos])
func finishes():
	var a=stage([2.,9.,17.,-2.])
	a.guard=true
	arrow(6.)
	ultimate(2,2)
	wait_ticks(29)
	var staggered=a.hp<600. and g.n.gang1.hp==600. and g.n.gang2.hp==600.
	wait_ticks(40)
	check(staggered and g.n.gang2.hp<600. and g.n.gang3.hp==600. and g.s.arrows.is_empty() and g.s.combat_log.get("掌浪命中")==3 and g.p.rage==0.,"降龙十八掌逐排破盾、消箭、排除背后",g.s.combat_log)
	a=stage([2.,-2.])
	g.s.horse=g.p.pos+V*7.
	arrow(7.)
	ultimate(2,4)
	wait_ticks(16)
	check(a.hp<600. and g.n.gang1.hp<600. and g.s.arrows.is_empty() and g.s.spooked>0.,"狮子吼前后震敌、截箭惊马",[a.hp,g.n.gang1.hp,g.s.spooked])
	a=stage([2.])
	ultimate(1,2)
	wait_ticks(12)
	var airborne=not g.p.ground
	wait_ticks(45)
	check(airborne and g.p.ground and events.get("sweep",0)>=3 and a.hp<=534. and a.down>0.,"风神腿三段回旋、末段击倒",[a.hp,events])
	a=stage([1.5])
	incoming(a,30)
	ultimate(3,2)
	wait_ticks(9)
	var opened=not a.attacking and a.disarm>0. and a.hp<=569. and g.p.nine>0.
	wait_ticks(29)
	incoming(a)
	wait_ticks(3)
	tick({"attack":true})
	check(opened and g.p.atk=="riposte" and g.p.hp==100. and g.s.combat_log.has("截招"),"独孤九剑截断起手、再破来招接反击",g.s.combat_log)
	a=stage([3.,4.,6.,7.])
	for i in range(4):g.n["gang"+str(i)].poise=500.
	ultimate(3,3)
	wait_ticks(26)
	var quiet=a.hp==600.
	wait_ticks(70)
	check(quiet and events.get("flyingblade",0)==16 and a.hp<600. and g.n.gang3.disarm>0. and g.s.volley.is_empty(),"万剑归宗聚剑后十六击、缴械",[a.hp,events])
	a=stage([12.])
	ultimate(3,4)
	wait_ticks(5)
	var lift=not g.p.ground
	wait_ticks(45)
	check(lift and g.p.pos.x>40. and a.hp<520. and a.disarm>0. and g.p.ground,"天外飞仙腾空追身落剑",[g.p.pos,a.hp])
	a=stage([5.,9.])
	a.poise=400.
	g.n.gang1.poise=400.
	ultimate(4,2)
	wait_ticks(51)
	check(events.get("ray",0)==6 and a.hp<500. and g.n.gang1.hp<500. and g.s.volley.is_empty(),"六脉神剑六道指劲贯穿两人",[a.hp,g.n.gang1.hp,events])
	a=stage([3.,11.])
	g.n.gang1.weapon="bow"
	ultimate(4,3)
	wait_ticks(21)
	check(a.hp==600. and g.n.gang1.hp<500.,"小李飞刀优先截杀远处弓手",[a.hp,g.n.gang1.hp])
	a=stage([3.,11.])
	g.n.gang1.weapon="bow"
	g.p.lock=a.id
	ultimate(4,3)
	wait_ticks(21)
	check(a.hp<500. and g.n.gang1.hp==600.,"锁定优先于弓手",[a.hp,g.n.gang1.hp])
	a=stage([1.4,4.])
	ultimate(2,3)
	wait_ticks(40)
	var before=g.n.gang1.hp
	a.pos=g.p.pos+V*1.4
	incoming(a)
	wait_ticks(3)
	check(g.p.hp==100. and g.n.gang1.hp<before and g.s.combat_log.has("卸劲转移"),"乾坤大挪移把来招转给旁敌",[g.p.hp,before,g.n.gang1.hp])
	a=stage()
	g.p.rage=59.
	tick({"ward":true})
	var locked=g.p.atk=="" and g.p.rage==59.
	tick()
	g.p.rage=60.
	tick({"ward":true})
	wait_ticks(23)
	incoming(a)
	wait_ticks(3)
	check(locked and g.p.hp==100. and g.p.rage==0. and g.p.shell>0. and a.hp<600.,"金刚护体六十怒门槛、反震",[a.hp,g.p.hp,g.p.shell])
	wait_ticks(365)
	a.pos=g.p.pos+V*1.5
	incoming(a)
	wait_ticks(4)
	check(g.p.shell==0. and g.p.hp<100.,"护体六秒后恢复正常受击",[g.p.hp,g.p.shell])
	for style in [[3,2],[3,3],[3,4],[4,2],[4,3]]:
		a=stage()
		g.p.pos=g.at(51.,38.4)
		g.p.yaw=PI
		a.pos=g.at(51.,35.5)
		ultimate(style[0],style[1])
		wait_ticks(50)
		check(g.p.rage==100. and g.p.atk=="" and a.hp==600. and g.p.pos.z< -37.,"隔墙保怒 · "+g.fight.option_name(style[0]-1,style[1]),[g.p.rage,a.hp])
func tricks():
	for tech in range(1,10):
		var a=stage([14.] if tech==5 else ([5.8] if tech==8 else [1.46,-1.55]))
		g.fight.equip(7,tech)
		if tech==1:a.stun=.31
		if tech==4:incoming(a,20)
		if tech==6:
			for k in range(4):arrow(6.+k)
		if tech==7:incoming(a,9)
		if tech==9:arrow(2.5)
		tick({"point":true})
		wait_ticks(11)
		var ok=false
		match tech:
			1:ok=a.stun>1.5
			2:
				ok=a.disarm>0. and g.p.charge_bonus>0.
				wait_ticks(23)
				var hp=a.hp
				tick({"attack":true})
				wait_ticks(13)
				ok=ok and g.p.charge_bonus==0. and hp-a.hp>20.
			3:ok=a.down>0. and g.n.gang1.down>0.
			4:ok=not a.attacking and absf(a.push.z)>10.
			5:ok=a.disarm>0. and a.hp<600.
			6:ok=g.s.arrows.size()==1 and g.s.combat_log.get("截箭")==3
			7:ok=g.p.hp==100. and g.p.counter>0. and a.disarm>0.
			8:
				wait_ticks(35)
				ok=a.disarm>0. and a.pos.distance_to(g.p.pos)<2.
			9:
				arrow(2.8)
				tick()
				ok=g.p.umbrella>1. and g.s.arrows.is_empty() and g.s.combat_log.get("截箭")==2
		check(ok and g.p.qi<=82.,"奇招 · "+g.fight.option_name(7,tech),[a.hp,a.pos,a.stun,g.p.qi,g.s.combat_log])
func heavy():
	for slot in [2,3]:
		for style in range(1,5):
			var a=stage([3. if style==3 else 2.2,-1.5])
			if slot==2 and style==2:a.guard=true
			if slot==3 and style==2:incoming(a,48)
			g.fight.equip(slot+3,style)
			tick({"art"+str(slot):true,"attack":true})
			wait_ticks(37,{"attack":true})
			var ok=a.hp<600. and g.p.qi==70.
			if slot==2:
				if style==2:ok=ok and a.hp<570. and g.p.hp==95.
				if style==3:ok=ok and g.p.pos.x>32.5 and a.push.length()>10.
				if style==4:ok=ok and absf(g.p.pos.z+39.)>.8 and g.p.armor>0.
			else:
				if style==2:ok=ok and not a.attacking and a.hp<560.
				if style==3:ok=ok and g.n.gang1.disarm>0.
				if style==4:ok=ok and a.down>0. and a.push.length()>10.
			check(ok,"蓄力 · "+g.fight.option_name(slot+3,style),[a.hp,g.p.pos,g.p.hp,g.p.qi])
func inner():
	var hp=[]
	var qi=[]
	for idx in [1,2]:
		var a=stage()
		g.fight.equip(8,idx)
		g.p.qi=30.
		g.p.qi_time=0.
		incoming(a)
		wait_ticks(53)
		hp.append(g.p.hp)
		qi.append(g.p.qi)
	check(hp[0]==90. and hp[1]>hp[0] and qi[0]==30. and qi[1]>qi[0],"吐纳与九阳减伤、回复对照",[hp,qi])
	for idx in [3,4]:
		stage([1.4,1.7])
		g.fight.equip(8,idx)
		g.p.qi=30.
		g.p.qi_time=0.
		g.p.hp=60.
		tick({"attack":true})
		wait_ticks(15)
		var ok=g.p.qi==39. if idx==3 else g.p.hp==63. and g.p.drain>0.
		check(ok,"命中回复 · "+g.fight.option_name(8,idx),[g.p.hp,g.p.qi,g.p.drain])
	stage()
	g.fight.equip(8,4)
	g.p.drain=17.
	tick({"attack":true})
	wait_ticks(15)
	check(g.p.stun>0. and g.p.drain==0.,"吸星过量反噬",[g.p.stun,g.p.drain])
	for idx in [1,5]:
		var a=stage()
		g.fight.equip(8,idx)
		for i in range(76):
			tick({"art2":i in [0,54],"art3":i==27,"attack":i in [0,27,54]})
		check(g.p.chain==(3 if idx==5 else 1),"掌剑互换 · "+g.fight.option_name(8,idx),[g.p.chain,a.hp])
func pursuit():
	var a=stage([5.5])
	tick({"chase":true})
	wait_ticks(5)
	check(g.p.pos.x>34. and a.hp<600. and g.p.qi==82.,"5 六米内突进追身",[g.p.pos,g.p.qi,a.hp])
	a=stage([6.8])
	tick({"chase":true})
	check(g.p.pos.x==31. and g.p.qi==100. and a.hp==600.,"追身超距不耗内力",g.p.qi)
	a=stage()
	a.poise=5.
	g.p.qi=0.
	g.p.qi_time=0.
	tick({"attack":true})
	wait_ticks(12)
	var broken=g.p.break_time>0. and a.down>0.
	var before=a.hp
	tick({"chase":true})
	wait_ticks(5)
	check(broken and g.p.qi==0. and g.s.combat_log.get("破架追击")==1 and a.hp<before,"破架后零内力收招追击",[a.hp,g.p.qi,g.s.combat_log])
func saves():
	stage([4.,7.,10.])
	g.fight.equip(4,2)
	g.fight.equip(5,3)
	g.fight.equip(6,4)
	g.fight.equip(7,8)
	g.fight.equip(8,5)
	ultimate(3,3)
	wait_ticks(48)
	var saved=not g.s.volley.is_empty() and records.save(g)
	check(saved,"剑雨未尽时存盘",records.error)
	if not saved:return
	wait_ticks(60)
	var result=outcome()
	var loaded=records.load_game(1)
	check(not loaded.is_empty(),"原样读回武学与剩余剑势",records.error)
	if loaded.is_empty():return
	g.restore(loaded)
	wait_ticks(60)
	check(result==outcome() and g.p.rage==0. and g.s.volley.is_empty(),"读盘后无重扣怒气、重发剑雨",result)
	for key in ["schools","flight","inner","tech","form","edge"]:
		var data=loaded.duplicate(true)
		if key=="schools":data.p.schools[2]=99
		else:data.p[key]=99
		check(not records.valid(data),"拒绝越界搭配 · "+key,key)
	loaded.s.volley[0].kind="invalid"
	check(not records.valid(loaded),"拒绝损坏的剑雨状态",loaded.s.volley[0].kind)
	stage()
	var old=g.snapshot()
	for key in ["schools","flight","inner","tech","form","edge","air_chase","ascent","crown","wall_origin"]:old.p.erase(key)
	old.s.erase("volley")
	check(records.valid(old) and old.p.schools==[0,1,1,1,1] and old.p.flight==1 and old.s.volley.is_empty(),"缺少新武学字段时补入基础搭配",old.p.get("schools"))
func outcome():
	return [g.p.schools,g.p.flight,g.p.form,g.p.edge,g.p.tech,g.p.inner,g.p.rage,g.n.gang0.hp,g.n.gang1.hp,g.n.gang2.hp,g.s.combat_log]
