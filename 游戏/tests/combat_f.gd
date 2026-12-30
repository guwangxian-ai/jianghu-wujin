extends SceneTree
## Targeted tests with deterministic spacing. Group fights using the original spawns run in encounters_f.gd.
const Game=preload("res://core/game.gd")
const Store=preload("res://core/record.gd")
var g
var checks=[]
var errors=[]
var out
var store
func _init():
	out=ProjectSettings.globalize_path("res://../验收/F版")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.substr(6)
	store=Store.new(out+"/运行测试/战斗")
	g=Game.new()
	root.add_child(g)
	inputs()
	counter()
	finishing()
	sky()
	other()
	var result={"build":g.BUILD,"seed":g.s.seed,"checks":checks,"failures":errors}
	var f=FileAccess.open(out+"/日志/战斗专项.json",FileAccess.WRITE)
	if f:f.store_string(JSON.stringify(result,"\t"));f.close()
	else:errors.append("report write")
	print("COMBAT_F ",checks.size()-errors.size(),"/",checks.size(),"  ",errors)
	g.free()
	quit(1 if errors else 0)
func check(ok,name,value=""):
	checks.append([name,ok,str(value)])
	if not ok:errors.append(name)
	print("PASS " if ok else "FAIL ",name," ",value)
func tick(input={}):
	while g.frame_pause>0.:g.step({})
	g.step(input)
func wait_ticks(count,input={}):
	for i in range(count):tick(input)
func setup(num=1,hp=130.):
	g.setup(8)
	g.p.pos=g.at(31,39)
	g.p.yaw=PI*.5
	g.p.face=Vector3.RIGHT
	g.p.skill=3
	for a in g.n.values():a.active=false
	for i in range(num):
		var a=g.n["gang"+str(i)]
		a.active=true
		a.pos=g.p.pos+Vector3(1.42+i*.23,0.,.29*i)
		a.face=Vector3.LEFT
		a.max_hp=hp
		a.hp=hp
		a.guard=false
		a.cool=999.
		a.stun=30.
		a.style=""
	return g.n.gang0
func inputs():
	for slot in [2,3]:
		var a=setup(1,170.)
		g.p.skill=slot
		var stages=[]
		for i in range(82):
			tick({"attack":i in [0,20,42]})
			if g.p.atk!="" and g.p.chain not in stages:stages.append(g.p.chain)
		check(stages==[1,2,3] and g.p.combo==3 and g.s.stats.attack==3,"三连 + 提前输入 "+str(slot),[stages,g.p.combo,a.hp,g.s.stats.attack])
		check(g.p.rage==42. and g.s.combat_log.get("破架",0)==1,"破架只结算一次 "+str(slot),g.p.rage)
		wait_ticks(120)
		check(g.p.combo==0,"连击过期 "+str(slot))
	var a=setup(3)
	g.p.skill=2
	wait_ticks(40,{"attack":true})
	check(g.p.rage==16. and a.hp<130. and g.n.gang1.hp<130. and g.n.gang2.hp<130.,"一掌三人只回一份怒气",g.p.rage)
	check(g.p.qi<71. and g.p.combo==1,"重掌花内力",g.p.qi)
	a=setup()
	g.p.yaw=-PI*.5
	tick({"attack":true})
	wait_ticks(35)
	check(g.p.rage==0 and g.p.combo==0,"挥空不计怒气")
	a=setup()
	a.intent="yield"
	tick({"attack":true})
	wait_ticks(15)
	check(a.hp==130. and g.p.rage==0,"投降者不会被自动追击")
	a=setup()
	a.down=1.
	tick({"attack":true})
	wait_ticks(20)
	check(g.p.rage==0 and a.hp==130.,"倒地不能刷怒")
	a=setup()
	a.role="vendor"
	tick({"attack":true})
	wait_ticks(18)
	check(a.hp<130. and g.p.rage==0,"伤及无辜不回怒")
	a=setup()
	g.p.rage=90.
	tick({"rage":true})
	check(g.p.rage==90 and g.p.atk=="","怒气不足拒绝出招")
	wait_ticks(600)
	check(g.p.rage<90. and g.p.rage>89.,"脱战十秒后开始衰减",g.p.rage)
func incoming(a,advance):
	a.stun=0.
	a.cool=0.
	a.attacking=false
	a.weapon="sword"
	a.pos=g.p.pos+Vector3(1.82,0,0)
	g.fight.wind_up(a,"hero")
	a.wind=advance/60.
func counter():
	var a=setup()
	incoming(a,1)
	tick({"tap":["guard"],"up":["guard"]})
	check(g.p.hp==100. and g.p.rage==20,"定格期间按下并松开招架")
	a=setup()
	incoming(a,1)
	tick({"guard":true,"rage":true})
	check(g.p.hp==100. and g.p.rage==20,"解围失败仍保留防守")
	a=setup()
	incoming(a,2)
	wait_ticks(2,{"guard":true})
	check(g.p.counter>0. and g.p.rage==20 and g.p.hp==100.,"精准招架",g.p.counter)
	tick({"guard":true,"attack":true})
	wait_ticks(6,{"guard":true})
	check(a.hp<115 and g.p.rage==34. and g.p.hp==100.,"持防时左键快速反击",[a.hp,g.p.rage])
	a=setup()
	incoming(a,11)
	wait_ticks(11,{"axis":Vector2(1.,0.),"evade":true})
	check(g.p.perfect>0. and g.p.rage==16. and g.p.hp==100.,"极限闪避检测原刀路",[g.p.rage,g.p.pos])
	tick({"attack":true})
	wait_ticks(9)
	check(a.hp<130. and g.s.combat_log.has("反击"),"闪避可反打",a.hp)
	a=setup()
	wait_ticks(18,{"axis":Vector2(1.,0.),"evade":true})
	check(g.p.rage==0.,"空闪不回怒")
	a=setup()
	g.p.rage=50.
	incoming(a,4)
	tick({"reflect":true})
	wait_ticks(9)
	check(a.hp<100 and g.p.rage==0. and g.p.hp==100.,"乾坤回澜接刀破架",a.hp)
	a=setup()
	g.p.rage=50.
	incoming(a,4)
	tick({"reflect":true})
	tick({"axis":Vector2(1.,0.),"evade":true})
	wait_ticks(12)
	check(g.p.hp==100 and a.hp<100 and g.p.rage==0,"回澜窗口侧移不吞怒",a.hp)
	a=setup()
	g.p.rage=50.
	tick({"reflect":true})
	wait_ticks(34)
	check(g.p.rage==40. and g.p.reflect<=0.,"反弹失手扣10")
	a=setup()
	a.pos=g.p.pos+Vector3(7.,0,0)
	g.s.arrows.append({"pos":a.pos+Vector3.UP,"vel":Vector3.LEFT*22.,"ttl":.9,"origin":a.id,"target":"hero"})
	g.p.rage=50.
	tick({"reflect":true})
	wait_ticks(25)
	check(g.p.hp==100 and g.p.rage==0 and a.hp<130 and g.s.arrows.is_empty(),"反弹飞箭",a.hp)
	for side in [true,false]:
		a=setup()
		a.pos=g.p.pos+Vector3.LEFT*8.
		g.s.arrows.append({"pos":g.p.pos+Vector3.LEFT*2.+Vector3.UP,"vel":Vector3.RIGHT*22.,"origin":a.id,"target":"hero","ttl":.7})
		wait_ticks(14,{"axis":Vector2(1.,0.) if side else Vector2(0.,1.),"evade":true})
		check((g.p.rage==16 and g.p.hp==100.) if side else (g.p.rage==4 and g.p.hp==91.),"箭路垂直与平行 "+str(side),[g.p.rage,g.p.hp])
	a=setup()
	for i in range(4):
		g.fight.hit_hero(a,3.)
	check(g.p.rage==8.,"挨打回怒封顶",g.p.rage)
	a=setup()
	g.p.rage=65.
	g.p.stun=.16
	tick({"rage":true,"guard":true})
	wait_ticks(6)
	check(g.p.rage==15. and a.hp==130. and a.push.length()>6. and g.p.stun==0.,"半怒解围打断受击，不返怒",[g.p.rage,a.push])
func finishing():
	var a=setup(4)
	g.p.skill=2
	g.p.rage=100.
	tick({"rage":true})
	wait_ticks(20)
	check(a.hp==85. and a.down>0. and a.launch>0. and g.p.rage==0.,"山河破击飞并破架",[a.hp,a.down,a.pos])
	check(g.n.gang3.hp==85. and g.s.combat_log.get("破架")==1,"群体破架一次反馈")
	wait_ticks(38)
	check(g.p.pos.distance_to(a.pos)>5.,"山河破打开缺口",a.pos)
	a=setup(2,200.)
	g.p.rage=100.
	tick({"rage":true})
	wait_ticks(26)
	var mid=g.snapshot()
	var success=store.save(g)
	wait_ticks(93)
	var original=[a.pos,a.hp,g.p.pos,g.p.rage,g.s.combat_log]
	var saved=store.load_game(1)
	check(success and not saved.is_empty() and mid.p.atk=="flurry","惊鸿途中存档",store.error)
	if not saved.is_empty():
		g.restore(saved)
		wait_ticks(93)
		a=g.n.gang0
		check(original==[a.pos,a.hp,g.p.pos,g.p.rage,g.s.combat_log],"读档不会重扣怒气、重复斩击",g.s.combat_log)
	check(g.p.rage==0. and g.s.combat_log.get("命中")==13 and g.p.atk=="" and a.disarm>0.,"惊鸿十三式连续命中和缴械",[g.s.combat_log,g.p.atk])
	a=setup()
	g.p.pos=g.at(51,38.3)
	g.p.yaw=PI
	a.pos=g.at(51,35.5)
	g.p.rage=100.
	tick({"rage":true})
	wait_ticks(25)
	check(g.p.rage==100 and a.hp==130. and g.p.atk=="","隔墙不追击、不扣怒")
	a=setup()
	a.pos.y+=1.88
	g.p.rage=100.
	tick({"rage":true})
	check(g.p.rage==100 and g.p.atk=="","过大高差禁止追击，不扣怒")
	a=setup(4)
	g.p.rage=100.
	tick({"rage":true,"art4":true})
	wait_ticks(21)
	check(g.n.gang3.hp<130 and g.n.gang0.disarm>0. and g.p.rage==0.,"漫天星雨多目标缴械")
	a=setup()
	g.p.rage=100.
	tick({"burn":true})
	wait_ticks(20)
	wait_ticks(38,{"attack":true})
	check(g.p.burn>6. and g.p.rage==0 and g.p.qi==82. and a.down>0.,"燃心强化破架、减耗、禁回怒",[g.p.burn,g.p.qi,a.down])
	wait_ticks(450)
	check(g.p.burn==0.,"燃心限时结束")
func sky():
	var a=setup()
	tick({"jump":true})
	wait_ticks(4)
	tick({"attack":true})
	wait_ticks(11)
	check(a.hp<130. and g.p.rage==15.,"凌空横斩",a.hp)
	tick({"jump":true})
	check(g.p.vault_foe and g.p.vel.y>6.,"踏敌借力",g.p.vel)
	a=setup()
	tick({"jump":true})
	wait_ticks(7)
	wait_ticks(22,{"attack":true})
	check(g.p.ground and g.p.hp==100. and a.hp<130. and g.p.rage==15.,"俯冲落地命中",[g.p.pos,g.p.atk,a.hp])
	a=setup()
	g.p.rage=100.
	tick({"art1":true,"rage":true})
	wait_ticks(36)
	check(g.p.ground and g.p.hp==100. and a.hp<100. and g.p.rage==0.,"踏风天外流星起跳落地",[g.p.pos,a.hp])
	a=setup()
	g.p.pos=g.at(31.,39.,9.)
	g.p.ground=false
	g.p.rage=100.
	tick({"rage":true})
	wait_ticks(58)
	check(g.p.hp==100 and g.p.ground and a.hp==78.,"高落差伤害封顶，不二次摔伤",[g.p.hp,a.hp])
	g.setup(1)
	for i in range(80):
		tick({"run":true,"axis":Vector2(0,1),"jump":i==25})
		if g.p.wall>=0:break
	check(g.p.wall>=0,"实地贴墙")
	tick({"art3":true,"attack":true})
	tick()
	check(g.p.atk=="aircut" and g.p.wall<0 and g.p.wall_strike>0.,"蹬墙出剑",[g.p.atk,g.p.wall])
func other():
	var a=setup()
	g.p.pos=g.at(40,26)
	g.motion.sample_floor()
	g.p.yaw=0.
	g.p.rage=100.
	tick({"art2":true,"rage":true})
	wait_ticks(27)
	check(not g.s.broken,"隔楼绝招不能毁摊")
	a=setup()
	g.p.pos=g.at(40,39.)
	g.p.yaw=PI
	a.pos=g.at(40,37.8)
	g.p.rage=100.
	tick({"art2":true,"rage":true})
	wait_ticks(28)
	check(g.s.broken and g.s.debt==0,"摊主不在场，物损留痕但不凭空定责")
	a=setup()
	g.p.pos=g.at(40,39.)
	g.p.yaw=PI
	g.n.vendor.active=true
	g.n.vendor.pos=g.at(41.2,38.4)
	g.n.vendor.stun=3.
	a.pos=g.at(40,37.8)
	g.p.rage=100.
	tick({"art2":true,"rage":true})
	wait_ticks(28)
	check(g.s.broken and g.s.debt==6,"掌风殃及棚架，赔六文",[g.s.debt,g.s.broken])
	a=setup()
	g.p.pos=g.at(31.,42.6)
	a.pos=g.p.pos+Vector3(1.4,0,0)
	wait_ticks(39,{"attack":true,"art2":true})
	check(g.s.splinters.has(0),"木凳可击碎",g.s.splinters)
	g.p.rage=80.
	g.p.hp=0.
	tick()
	check(g.p.rage==0. and g.p.burn==0.,"落败清除本场怒气")
	g.setup(8)
	g.story.quick_fight()
	g.p.rage=100.
	g.retry()
	check(g.p.rage==30. and g.s.quick_fight and g.s.wave==1,"快打重试重建初始局面")
	var old=g.snapshot()
	for key in g.Fight.HERO_FIELDS:old.p.erase(key)
	for key in g.Fight.WORLD_FIELDS:old.s.erase(key)
	for key in g.Stories.DEFAULTS:old.s.erase(key)
	check(store.valid(old) and old.p.rage==0 and old.s.arrows==[],"旧快照补齐战斗状态")
	var bad=g.snapshot()
	bad.s.arrows=[{"vel":"error"}]
	check(not store.valid(bad),"无效箭矢拒绝载入")
