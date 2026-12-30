extends SceneTree
## Fixed-step deterministic replay checks. No test writes to the player's save folder.
const Sim=preload("res://core/game.gd")
const Store=preload("res://core/record.gd")
const F=Vector2.UP*-1.
const B=Vector2.UP
const L=Vector2.LEFT
const R=Vector2.RIGHT
const TAP={"tap":["attack"],"up":["attack"]}
var g=Sim.new()
var book
var passed=0
var failed=0
var trace=false
var replay={}
var inputs=[]
var out=""
func check(ok,label,detail=""):
	if ok:passed+=1
	else:failed+=1
	print("PASS " if ok else "FAIL ",label," ",detail)
func launch(stage=21,school=0,drill=1,full=false):
	g.setup(stage,271207,school,full,drill)
	inputs=[]
func step(d={}):
	while g.frame_pause>0.:g.step({})
	if d:inputs.append([g.s.tick+1,d])
	g.step(d)
	if trace and g.s.h_trace and g.s.h_trace[-1].tick==g.s.tick:print(g.s.h_trace[-1])
func advance(count):
	for i in range(count):step()
func pin_foe(distance=1.33):
	var a=g.n.gang0
	a.pos=g.p.pos+g.forward()*distance
	a.face=-g.forward()
	a.stun=5.
	a.guard=false
	return a
func tap(d=Vector2.ZERO):
	step({"axis":d,"tap":["attack"],"up":["attack"]})
func _init():
	for arg in OS.get_cmdline_user_args():
		if arg=="--trace":trace=true
		if arg.begins_with("--out="):out=arg.substr(6)
	book=Store.new("user://h-test/")
	trial_4()
	input_test()
	chain_test()
	posture_test()
	ultimate_test()
	live_combos()
	rate_test()
	edge_test()
	if out!="":
		var target=out.path_join("回放")
		DirAccess.make_dir_recursive_absolute(target)
		var file=FileAccess.open(target.path_join("十路与绝招.json"),FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(replay,"\t"))
			file.close()
		else:check(false,"写入回放")
	print("BLADE ",passed," ok, ",failed," failures")
	g.free()
	quit(1 if failed>0 else 0)
func record(key,fixture=""):
	replay[key]={"stage":g.s.scene,"school":g.p.school_h,"drill":g.s.drill,"seed":g.s.seed,"full":g.s.practice_full,
		"fixture":fixture,"inputs":JSON.from_native(inputs),"contacts":JSON.from_native(g.s.h_trace),
		"ticks":g.s.tick,"log":g.s.combat_log.duplicate(true)}
func summary():
	var row=[]
	for e in g.s.h_trace:row.append("%d %s %s %s"%[e.tick,e.move,e.result,e.id])
	return row
func action(id):
	match id:
		1:tap()
		2:tap(F)
		3:tap(B)
		4:tap(R)
		5,6,7:
			step({"axis":F if id==5 else B})
			step()
			tap(B if id==7 else F)
		8,9:
			step({"jump":true})
			tap(B if id==9 else Vector2.ZERO)
		11:
			for i in range(18):step({"attack":true})
			step()
func trial_4():
	for drill in range(1,5):
		launch(21,0,drill)
		step(TAP)
		advance(9)
		var expected=["","直击","被挡","挥空","被反制"][drill]
		check(g.s.h_trace and g.s.h_trace[0].result==expected,"试剑四解 "+expected,summary())
		check(book.valid(g.snapshot()),"快照校验")
		advance(50)
		record("四解"+str(drill))
func input_test():
	for school in range(3):
		var prefix="SPL"[school]
		for id in [1,2,3,4,5,6,7,8,9,11]:
			launch(21,school)
			pin_foe(1.34)
			action(id)
			check(g.p.h_move==prefix+str(id),prefix+str(id)+" 输入",g.p.h_move)
			advance(31)
			if trace:print(prefix,id,summary())
		launch(21,school)
		step({"tap":["art1","art2","art3","art4","school","ward","chase","burn","reflect","rage"]})
		check(g.p.school_h==school and g.p.skill==3-school and not g.p.atk,"锁派与禁怒")
	launch()
	step({"events":[["f",true,F,1],["f",false,Vector2.ZERO,2],["f",true,F,3],["attack",true,F,4],["attack",false,F,5]],"tap":["f","f","attack"],"up":["attack"]})
	check(g.p.h_move=="S5" and g.p.h_input==4,"同帧按松再按")
	launch()
	for i in range(10):step({"axis":F})
	tap(F)
	check(g.p.h_move=="S2","长按不得识别前前")
	launch()
	for i in range(12):step({"attack":true})
	step()
	advance(12)
	check(g.s.h_trace.is_empty() and g.p.atk=="","未蓄满收势")
	launch()
	g.p.qi=0.
	action(5)
	check(g.p.atk=="","内力不足不变招")
	for count in [1,3,5,7,8,9,10,11,17,18,36]:
		launch()
		pin_foe()
		for i in range(count):step({"attack":true})
		step()
		advance(28)
		var id=g.s.h_trace[0].move if g.s.h_trace else ""
		check(id==("S1" if count<=10 else ("S11" if count>=18 else "")), "按住 %d 步"%count,summary())
func chain_test():
	launch()
	step(TAP)
	advance(10)
	step(TAP)
	advance(13)
	step(TAP)
	advance(16)
	check(g.s.combat_log.get("手动连击")==3 and g.s.stats.attack==3,"01 连点三剑",summary())
	record("01连续")
	launch()
	tap()
	advance(36)
	check(g.s.stats.attack==1 and g.s.combat_log.get("命中")==1,"01 停手",summary())
	record("01停手")
	for late in [false,true]:
		launch()
		tap()
		advance(10 if not late else 15)
		tap(F)
		advance(13)
		check(g.s.h_trace.size()>=2 and g.s.h_trace[1].result==("被挡" if late else "直击") and g.s.h_trace[1].tick==(25 if late else 20),"02 输入窗",summary())
		record("02晚" if late else "02早")
	for flank in [true,false]:
		launch(21,0,6)
		tap()
		advance(22)
		if flank:
			step({"lock":true})
			for i in range(30):
				var aim=g.n.gang0.pos-g.p.pos
				step({"axis":R+F*.27,"yaw":atan2(aim.x,-aim.z)})
		tap(R)
		advance(16)
		check(g.s.h_trace.size()>=2 and g.s.h_trace[1].result==("直击" if flank else "被挡"),"03 侧绕" if flank else "03 挡刀",summary())
		record("03侧" if flank else "03正")
	for near in [true,false]:
		launch()
		pin_foe(1.23 if near else 3.4)
		tap(B)
		advance(15)
		tap(F)
		advance(12)
		check(g.s.h_trace and g.s.h_trace[0].result==("直击" if near else "挥空"),"04 退撩",summary())
		record("04撩"+str(near),"固定靶距 "+str(1.23 if near else 3.4))
	for safe in [true,false]:
		launch(21,0,7)
		if safe:
			advance(41)
			for i in range(9):step({"axis":R})
			step({"lock":true})
		else:advance(36)
		action(5)
		advance(28)
		check(g.s.h_trace.size()>0 and (g.p.hp==100. if safe else g.p.hp<100.),"05 抢长兵",summary())
		record("05错步" if safe else "05硬冲")
	launch()
	tap()
	advance(6)
	g.step({"tap":["attack"],"up":["attack"]})
	advance(35)
	check(g.s.stats.attack==2,"停顿期一次输入只出一次剑",summary())
	launch()
	tap()
	advance(6)
	var snapshot=g.snapshot()
	var hp=g.n.gang0.hp
	g.restore(snapshot)
	advance(15)
	check(g.n.gang0.hp==hp and g.s.combat_log.get("命中")==1,"接触时读档不补伤")
func posture_test():
	for low in [false,true]:
		launch(21,0,6)
		if low:g.n.gang0.poise=25.
		action(6)
		advance(22)
		action(7)
		advance(16)
		step({"jump":true})
		tap()
		advance(15)
		check((g.s.combat_log.get("挑起",0)>0)==low,"06 破架挑飞",summary())
		record("06低" if low else "06满","初始架势 "+str(25 if low else 60))
	for early in [true,false]:
		launch(21,0,7)
		for i in range(10):step({"axis":F})
		advance(20 if early else 37)
		for i in range(22 if early else 5):step({"guard":true})
		step({"tap":["attack"],"guard":true})
		advance(18)
		check((g.s.combat_log.get("精防",0)>0)==not early and (early or g.s.h_trace[-1].result=="直击"),"07 精防反击",summary())
		record("07久按" if early else "07精防")
	for low in [false,true]:
		launch()
		pin_foe(1.42)
		step({"jump":true})
		if not low:advance(16)
		tap()
		advance(15)
		check(g.s.h_trace and g.s.h_trace[0].result==("直击" if low else "挥空"),"08 截空",summary())
		record("08低" if low else "08高","固定靶距1.42")
	for near in [false,true]:
		launch()
		pin_foe(1.34 if near else 3.)
		step({"jump":true})
		advance(21)
		tap(B)
		advance(20)
		check(g.s.h_trace and g.s.h_trace[0].result==("直击" if near else "挥空"),"09 落剑",summary())
		record("09近" if near else "09远","固定靶距 "+str(1.34 if near else 3.))
	for wall in [true,false]:
		launch()
		if wall:
			g.p.pos=Vector3(25.7,0.,-30.13)
			g.p.yaw=-PI*.5
		pin_foe(1.39)
		action(11)
		advance(37)
		check(g.s.combat_log.get("撞墙",0)==(1 if wall else 0),"10 逼墙",summary())
		record("10墙" if wall else "10空","固定靶距1.39，靠墙"+str(wall))
func ultimate_test():
	for amount in [29,30,59,60,99,100]:
		launch(18,0)
		g.p.rage=float(amount)
		var input={"rage":true}
		if amount<=30:input.axis=L
		elif amount<=60:input.guard=true
		step(input)
		var ready=amount in [30,60,100]
		check(g.p.rage==(0. if ready else float(amount)) and (g.p.atk!="")==ready,"怒气阈值 "+str(amount),g.p.h_move)
	for school in range(3):
		for mode in ["完整","停手","落空"]:
			launch(18,school,0,true)
			var a=pin_foe(1.41 if mode!="落空" else 4.)
			for i in range(1,12):g.n["gang"+str(i)].active=false
			step({"rage":true})
			if school==1:
				advance(15)
				if mode=="完整":tap()
				elif mode=="落空":tap(B)
				advance(10)
				if mode=="完整":tap()
			elif school==0:
				for n in range(3 if mode=="完整" else 1):
					if mode=="停手":break
					a.pos=g.p.pos+g.forward()*1.42
					a.stun=0.
					a.cool=0.
					a.aim=-g.forward()
					g.fight.wind_up(a,"hero")
					a.atk_t=a.wind-.135
					tap(F if mode=="完整" else B)
					advance(8)
					tap()
					advance(28)
			elif mode!="停手":
				tap(F if mode=="完整" else B)
				advance(9)
				if mode=="完整":tap(R)
				advance(8)
				if mode=="完整":tap(B)
			advance(24)
			var expected=[3,2,3][school] if mode=="完整" else 0
			check(g.s.combat_log.get("命中",0)==expected,"绝招"+str(school)+mode,summary())
			record("绝招"+str(school)+mode,"单目标固定夹具，剑法每轮重建敌手刺击")
	launch(20,1,0,true)
	step({"rage":true})
	advance(15)
	tap()
	advance(15)
	tap()
	advance(31)
	check(g.s.combat_log.get("掌浪命中",0)>0 and g.s.combat_log.get("截箭",0)>0,"百人阵送掌",g.s.combat_log)
	record("掌破军阵")


func live_combos():
	for school in [0,2]:
		launch(18,school,0,true)
		for i in range(60):
			var tick=i+1
			if tick==1:step({"rage":true})
			elif school==0 and tick in [37,50]:tap()
			elif school==2 and tick in [2,12,21]:tap({2:F,12:R,21:B}[tick])
			else:step()
		var ids=[]
		for contact in g.s.h_trace:
			if contact.result in ["直击","截招"] and not ids.has(contact.move):ids.append(contact.move)
		check(ids==(["S14","S15"] if school==0 else ["L14","L15","L16"]),"酒楼实战 "+g.fight.special_name(),summary())
		record("酒楼"+g.fight.special_name())
func rate_test():
	# Compare the actual contact dictionaries using three virtual render clocks.
	# The simulation itself stays at 60 Hz, including hit stop.
	var reference=[]
	for fps in [30,60,120]:
		launch()
		var budget=0
		for render in range(fps*2):
			budget+=60
			while budget>=fps:
				budget-=fps
				var input=TAP if g.frame_pause<=0. and g.s.tick+1 in [1,12,26] else {}
				g.step(input)
		var result=[g.s.tick,g.s.h_trace.duplicate(true),g.p.hp,g.n.gang0.hp,g.n.gang0.poise]
		if not reference:reference=result
		check(result==reference and g.s.combat_log.get("最长真连")==3,"按 %d 帧分批驱动同一输入"%fps,summary())
func edge_test():
	for school in range(3):
		launch(21,school,7)
		for i in range(12):step({"axis":F})
		advance(35)
		for i in range(5):step({"guard":true})
		tap()
		advance(10)
		check(g.s.h_trace and g.s.h_trace[-1].move=="SPL"[school]+"10" and g.s.h_trace[-1].result=="直击","三派精防反击 "+str(school),summary())
		launch(21,school,1)
		var start_pos=g.p.pos
		step({"point":true})
		advance(6)
		step({"point":true})
		check(g.p.qi==85. and g.p.h_tech_cd==241 and (school!=2 or absf(start_pos.distance_to(g.p.pos)-1.4)<.005),"Q 技扣费与冷却 "+str(school),g.p.pos-start_pos)
	launch()
	g.fight.freeze(3)
	g.fight.freeze(7)
	g.fight.freeze(2)
	check(roundi(g.frame_pause*60)==7,"同一步多人停顿取最长")
	step()
	g.fight.freeze(9)
	check(roundi(g.frame_pause*60)==5,"三十步内停顿封顶十二步")
	launch()
	var a=pin_foe()
	a.weapon="shield"
	a.face=g.forward()
	a.guard=true
	tap()
	advance(10)
	check(a.hp<a.max_hp and g.s.h_trace[0].result=="直击","背盾可刺",summary())
	launch()
	g.p.pos=Vector3(23.12,0.,-30.13)
	g.p.yaw=-PI*.5
	a=pin_foe(1.43)
	tap()
	advance(10)
	check(a.hp==a.max_hp and g.s.h_trace and g.s.h_trace[0].result=="碰壁","薄墙阻断剑路",summary())
	launch()
	tap()
	advance(5)
	tap()
	var state=g.snapshot()
	check(book.valid(state),"接触步含缓存可存")
	state.p.h_queue.cmd.aim=Vector3.INF
	check(not book.valid(state),"无效缓存方向拒绝载入")
	launch(20,1,0,true)
	step({"rage":true})
	advance(15)
	tap()
	advance(16)
	state=g.snapshot()
	var first=g.s.combat_log.get("掌浪命中",0)
	check(first>0 and book.valid(state) and state.p.rage==0.,"掌浪快照保留目标和扣费",first)
	advance(21)
	var counts=g.s.combat_log.duplicate(true)
	g.restore(state)
	advance(21)
	check(g.s.combat_log==counts and g.p.rage==0.,"掌浪读档不重复命中")
	for status in ["受创","破架","倒地","失衡"]:
		launch(18,1,0,true)
		g.p.stun=.25
		match status:
			"破架":g.p.h_break=24
			"倒地":g.p.down=.3
			"失衡":g.p.h_balance=12
		step({"guard":true,"rage":true})
		check(g.p.rage==(40. if status=="受创" else 100.),status+"中尝试六十怒解围",g.p.rage)

