extends SceneTree
## Design T01–T10 and regression guards. No graphics, no production saves.
const Sim=preload("res://core/game.gd")
const Records=preload("res://core/record.gd")
const STEP=1./60.
var g
var report=[]
var passed=0
var failed=0
var path=""
var start=0
var record
func _init():
	start=Time.get_ticks_msec()
	path=ProjectSettings.globalize_path("res://../验收")
	for item in OS.get_cmdline_user_args():
		if item.begins_with("--out="):path=item.trim_prefix("--out=")
	record=Records.new(path+"/运行测试/regression/")
	g=Sim.new()
	root.add_child(g)
	wall()
	throw_case()
	vision()
	priority()
	drop_first()
	witness()
	hearing()
	brake()
	save_tests()
	autonomy()
	extra()
	var data={"build":g.BUILD,"seed":271207,"engine":Engine.get_version_info().string,"elapsed_ms":Time.get_ticks_msec()-start,"pass":passed,"fail":failed,"checks":report}
	var f=FileAccess.open(path+"/日志/T01-T10.json",FileAccess.WRITE)
	if f:f.store_string(JSON.stringify(data,"\t"));f.close()
	print("REGRESSION  ",passed," passed / ",failed," failed in ",data.elapsed_ms," ms")
	g.free()
	quit(1 if failed>0 else 0)
func check(ok,id,title,detail=""):
	var row={"case":id,"test":title,"pass":bool(ok),"detail":str(detail),"tick":g.s.tick,"scene":g.s.scene}
	report.append(row)
	if ok:passed+=1
	else:failed+=1
	print("PASS " if ok else "FAIL ",id," ",title,"  ",detail)
func fast(count,input={}):
	for j in range(count):g.step(input)
func isolate(keep=[]):
	for a in g.n.values():a.active=a.id in keep
func start_throw(offset=0.,rain=false):
	g.setup(12)
	g.s.cart.t=33.18+offset-STEP
	if rain:
		g.sky.force(2,70.)
		g.s.wet=.68
		g.s.slip=true
	g.p.aim=1.
	g.cargo.launch(g.cargo.aim_velocity())
func wall():
	g.setup(1)
	var run={"axis":Vector2(0,1),"run":true}
	fast(25,run)
	g.step({"axis":Vector2(0,1),"run":true,"jump":true})
	fast(37,run)
	check(g.p.wall==g.land.named.training.id,"T01","顺墙接入",g.p.pos)
	fast(7,run)
	g.step({"axis":Vector2(0,1),"run":true,"jump":true})
	fast(8,run)
	check(g.p.wall<0 and g.p.no_wall>0. and g.p.vel.z>2.,"T01","离墙与同面冷却",[g.p.no_wall,g.p.vel])
	fast(29,run)
	check(g.s.complete and g.p.ground,"T01","连续输入落到对檐",g.p.pos)
	g.setup(1)
	g.p.pos=g.at(12,16.93)
	g.p.yaw=0.
	fast(10,run)
	g.step({"axis":Vector2(0,1),"run":true,"jump":true})
	fast(37,run)
	check(g.s.stats.wall==0,"T01","直撞拒绝接墙",g.fail_reason)
	g.setup(1)
	g.p.load="brother"
	for i in range(61):g.step({"jump":i==20,"axis":Vector2(0,1),"run":true})
	check(g.s.stats.wall==0 and not g.p.hang,"T01","背人禁跑墙、抓檐")
	g.setup(1)
	g.p.wall_count=2
	g.p.ground=false
	g.p.air_time=.19
	g.p.pos=g.at(11,19.33,1.1)
	g.p.vel=Vector3.RIGHT*8.
	g.p.run=true
	g.motion.find_wall(Vector3.RIGHT)
	check(g.p.wall==-1,"T01","两次接墙上限")
func throw_case():
	for offset in [-4.,0.,4.]:
		start_throw(offset)
		var y2=0.
		for i in range(70):
			g.step({})
			if i==14:y2=g.s.bag.pos.y-.12
			if g.s.bag.status!="air":break
		var expected="truck" if offset==0. else "ground"
		check(g.s.bag.status==expected and g.s.bag.v==3,"T02","偏移 %+d 秒 → %s"%[int(offset),expected],"车程 %.3f 位置 %s 袋底 %.3f"%[g.s.cart.t,str(g.s.bag.pos),y2])
		if offset==0.:
			check(absf(g.s.cart.t-34.)<=.018 and y2>2.4,"T02","碰撞时间和净空")
	g.setup(12)
	g.p.aim=.72
	var preview=g.cargo.predict()
	check(preview.size()>8 and preview[-1].z> -32.61,"T02","抛物线到首个碰撞点",preview[-1])
	g.p.pos=g.at(48,54)
	g.p.yaw=0.
	g.cargo.launch(g.cargo.aim_velocity())
	fast(22)
	check(g.s.bag.pos.z> -55.9,"T02","三米高墙拦截",g.s.bag.pos)
	start_throw()
	g.s.bag.safe=g.at(48,39)
	g.s.bag.pos=g.at(58,28,1.1)
	g.s.bag.vel=Vector3.ZERO
	fast(150)
	check(g.s.bag.status=="ground" and g.s.bag.pos.x<55.,"T02","落水同岸回收",g.s.bag.pos)
func vision():
	g.setup(12)
	isolate(["guard2","esc1"])
	var police=g.n.guard2
	police.pos=g.at(47,39)
	police.face=Vector3.RIGHT
	var escort=g.n.esc1
	escort.pos=g.at(48,32.6)
	escort.face=Vector3.RIGHT
	police.hold=4.
	escort.hold=4.
	var k=g.law.incident("robbery",g.p.pos)
	for i in range(18):
		g.s.tick+=3;g.s.time+=.05
		g.law.step()
	check(g.s.heat==1 and g.s.cases[k].known,"T03","捕快亲见并识别",g.s.cases[k].origin)
	escort.face=Vector3.RIGHT
	escort.clue=Vector3.INF
	g.s.cart.t=33.18-STEP
	g.p.aim=1.
	g.cargo.launch(g.cargo.aim_velocity())
	fast(52)
	g.people.escort(escort,STEP)
	check(g.s.bag.status=="truck" and escort.clue.distance_to(g.s.bag.pos)<.26 and police.clue.distance_to(g.p.pos)<.28,"T03","人货分追",[police.clue,escort.clue])
	var last=escort.clue
	escort.pos=g.at(51,39)
	escort.face=Vector3.BACK
	escort.listening=0.
	g.s.bag.pos=g.at(51,32.6,1.02)
	g.people.escort(escort,STEP)
	check(escort.clue==last and not g.law.sees_bag(escort),"T03","矮墙后只查最后位置",escort.clue)
	g.setup(12)
	isolate(["guard1"])
	g.n.guard1.pos=g.at(51,33)
	g.n.guard1.face=Vector3.FORWARD
	g.n.guard1.hold=5.
	g.law.incident("robbery",g.p.pos)
	fast(152)
	check(g.s.heat==0,"T03","没有视觉或口述，只查声音")
func priority():
	g.setup(11)
	isolate(["thief"])
	g.p.pos=g.at(51,39)
	g.n.thief.pos=g.at(51,39)
	g.cargo.switch_to("ground","",g.at(51,39,.12))
	var v=g.s.bag.v
	for who in ["thief","hero","hero"]:g.cargo.ask(who,v)
	g.cargo.resolve()
	g.cargo.ask("thief",v)
	g.cargo.resolve()
	check(g.bag_held() and g.s.bag.v==v+1,"T04","同距按固定编号、拒绝旧版本",g.s.bag.owner)
	g.p.pos=g.at(94,12)
	for i in range(3):g.cargo.submit("sell","hero",v+1)
	g.cargo.resolve()
	g.cargo.deliver("sell","hero",v+1)
	check(g.s.cash==44 and g.s.deals.size()==1,"T04","重复交割只付一次",g.s.cash)
	g.setup(11)
	g.p.pos=g.at(51,39)
	g.n.thief.pos=g.at(50.35,39)
	g.cargo.switch_to("ground","",g.at(50.25,39,.12))
	for id in ["hero","thief"]:g.cargo.ask(id,g.s.bag.v)
	g.cargo.resolve()
	check(g.s.bag.owner=="thief","T04","近者优先于编号",g.s.bag.owner)
func drop_first():
	g.setup(12)
	g.p.pos=g.at(94,12)
	g.cargo.submit("sell","hero",g.s.bag.v)
	g.p.down=1.1
	g.cargo.objects()
	g.cargo.resolve()
	check(g.s.bag.status=="air" and g.s.deals.is_empty(),"T05","击倒优先于交割")
	start_throw()
	fast(49)
	g.cargo.vehicles()
	g.cargo.scheduled_unload=true
	g.cargo.objects()
	check(g.s.bag.status=="truck","T05","卸货前同一步刚落车",g.s.bag.status)
	g.cargo.resolve()
	check(g.s.truck.gone and g.s.bag.status=="ground" and g.s.bag.pos.x==81.,"T05","同刻离场先卸货",g.s.bag.pos)
func witness():
	g.setup(11)
	var one=g.law.incident("mistake",g.p.pos)
	g.law.confirm(one,"guard1",g.p.pos)
	var two=g.law.incident("assault",g.p.pos,2,"vendor")
	g.law.confirm(two,"guard2",g.p.pos)
	g.law.clear_mistake()
	check(g.s.charges.size()==1 and g.s.charges.has(two) and g.s.heat==2,"T06","只清持袋误报",g.s.charges)
	g.law.confirm(two,"guard1",g.p.pos)
	check(g.s.heat==2 and g.s.warrant==2,"T06","同案不再升级")
	g.setup(11)
	isolate(["guard1","local1"])
	g.n.guard1.pos=g.at(32,40)
	g.n.local1.pos=g.at(44,40)
	g.n.local1.face=Vector3.RIGHT
	g.p.pos=g.at(48,40)
	g.law.incident("robbery",g.p.pos)
	for j in range(17):g.s.tick+=3;g.s.time+=.05;g.law.step()
	check(g.n.local1.identified and not g.wanted(),"T06","目击尚未口述")
	g.n.local1.pos=g.at(33,40)
	for j in range(3):g.s.tick+=3;g.s.time+=.05;g.law.step()
	check(g.n.local1.talk==0.,"T06","逃命时不报案")
	g.n.local1.flee=0.
	for j in range(19):g.s.tick+=3;g.s.time+=.05;g.law.step()
	check(not g.wanted(),"T06","不足一秒不报成")
	for j in range(3):g.s.tick+=3;g.s.time+=.05;g.law.step()
	check(g.wanted() and g.s.reports.size()==1,"T06","近距完成一秒口述",g.s.reports)
func hearing():
	g.setup(0)
	isolate(["guard1"])
	var a=g.n.guard1
	for item in [[0,51.,39.,true],[2,51.,39.,false],[2,28.,31.,true]]:
		g.sky.force(item[0])
		a.pos=g.at(item[1],item[2])
		a.listening=0.
		g.law.noise(a.pos+Vector3.BACK*6.,8.,"step")
		check((a.listening>0.)==item[3] and g.s.heat==0,"T07","听距 6 米 / %s / %s"%[g.Routes.WEATHER[item[0]],"檐下" if g.land.shelter(a.pos) else "露天"],a.listening)
func brake():
	var lengths=[]
	var flight=[]
	for rain in [0,2]:
		g.setup(13)
		g.sky.force(rain,99.)
		g.s.wet=1. if rain else 0.
		g.s.slip=rain>0
		g.p.vel=Vector3.RIGHT*8.
		g.p.braking=false
		var startx=g.p.pos.x
		fast(24)
		lengths.append(g.p.pos.x-startx)
		g.p.pos=g.at(37,31.45,5.05)
		g.motion.sample_floor()
		g.p.vel=Vector3.RIGHT*8.
		g.p.yaw=PI*.5
		for j in range(45):g.step({"axis":Vector2(0,1),"run":true,"jump":j==0})
		flight.append(g.p.pos.x-37.)
	check(absf(lengths[1]-lengths[0]-.4)<.06,"T08","急停多滑约 0.4 米",lengths)
	check(absf(flight[0]-flight[1])<.02 and flight[0]>5.7,"T08","全速跳距不变",flight)
	g.setup(13)
	var schedule=[]
	for tick in [900,1620,2100,3300,6540,8700]:
		while g.s.tick<tick:
			g.s.tick+=1;g.s.time=g.s.tick*STEP;g.sky.step()
		schedule.append([tick,g.s.rain,snappedf(g.s.wet,.01),g.s.slip])
	check(schedule[0][1]==1. and schedule[1][3] and schedule[2][2]==1. and schedule[3][3] and not schedule[4][3] and schedule[5][2]==0.,"T08","阵雨预设 15/27/35/55/109/145 秒",schedule)
func save_tests():
	start_throw(0.,true)
	fast(17)
	var time_saved=g.s.tick
	var wet_saved=g.s.wet
	var forecast=g.s.change
	check(record.save(g),"T09","飞行中写盘",record.error)
	fast(34)
	var q=g.s.bag.pos
	var d=record.load_game(1)
	g.restore(d)
	check(g.s.tick==time_saved and absf(g.s.wet-wet_saved)<.00001 and g.s.change==forecast,"T09","湿度、预报和模拟步读回")
	fast(34)
	check(q.distance_to(g.s.bag.pos)<.001 and g.s.bag.status=="truck","T09","轨迹跨存档连续",q.distance_to(g.s.bag.pos))
	g.setup(12)
	g.p.pos=g.at(94,12)
	g.cargo.deliver("sell","hero",g.s.bag.v)
	record.save(g)
	for i in range(2):g.restore(record.load_game(1));g.cargo.deliver("sell","hero",1)
	check(g.s.cash==44 and g.s.deals.size()==1,"T09","读两次仍只一张收据")
	var copy=g.snapshot()
	copy.s.bag.owner="thief"
	check(not record.valid(copy),"T09","错误物权拒绝存档")
	record.save(g)
	var f=FileAccess.open(record.folder+"practice.sav",FileAccess.WRITE)
	f.store_string("partial");f.close()
	var backup=record.load_game(1)
	check(not backup.is_empty() and backup.s.cash==44 and record.error!="","T09","损坏主档自动恢复上份备份",record.error)
	start_throw()
	fast(50)
	var missing=g.snapshot()
	missing.s.truck.gone=true
	g.restore(missing)
	check(g.s.bag.status=="ground" and g.s.bag.pos.x==81.,"T09","失效车厢读回自动卸货")
func autonomy():
	g.setup(0)
	for j in range(6000):
		g.step({})
		if g.s.deals.has(1):break
	check(g.s.bag.status=="done" and g.s.cash==20 and g.s.deals.size()==1,"T10","完全旁观也结案",g.s.deals)
	g.setup(12)
	var a=g.n.guard2
	a.pos=g.at(50.,39.)
	var key=g.law.incident("robbery",g.p.pos)
	g.law.confirm(key,"guard2",g.p.pos)
	g.p.hp=0.
	g.law.fall()
	var money=g.s.cash
	g.law.confirm(key,"guard1",g.p.pos)
	fast(120)
	check(money==15 and g.s.cash==money and g.s.heat==0 and g.s.arrests==1 and not g.bag_held(),"T10","被捕掉袋，不重复扣钱",[g.s.cash,g.s.heat,g.s.arrests])
	g.setup(0)
	g.p.pos=g.at(42.,38.)
	g.story.smash("hero")
	var closed=g.land.named.yard_door.on
	g.story.repair()
	g.s.cart.thief_first=true;g.s.cart.recovered=true
	g.cargo.switch_to("hand","hero",g.p.pos)
	g.p.pos=g.at(109,40)
	g.cargo.deliver("legal","hero",g.s.bag.v)
	g.restore(g.snapshot())
	check(closed and not g.land.named.yard_door.on and g.s.cash==30 and g.s.trust==1,"T10","赔六、追回十六、复访院门",[g.s.cash,g.s.trust,closed])
func extra():
	g.setup(0)
	for i in range(4):
		if i>0:g.cargo.begin()
		g.s.cart.stolen=i<2
		g.cargo.finish("legal","cart")
		if i==1:check(g.s.switch_route,"X01","三趟两劫改南路")
	check(not g.s.switch_route,"X01","连续两次平安恢复")
	g.setup(0)
	g.sky.force(2)
	g.s.broken=true
	g.s.debt=6
	g.land.sync(g.s)
	g.sky.force(0)
	check(not g.land.named.fruit.on and g.land.named.yard_door.on,"X02","收雨不能修复果摊")
	g.s.flood=true
	g.land.sync(g.s)
	var left=g.land.route(g.at(51,16),g.at(68,16))
	check(not left.is_empty() and left.size()>35,"X02","封低桥仍有跨河路",left.size())
	g.setup(0)
	var stub=g.snapshot()
	var hp=g.p.hp
	stub.p.hp=3.
	check(g.p.hp==hp,"X03","快照独立")
	g.setup(12)
	g.step({"toss":true})
	fast(22,{"toss":true})
	g.step({"toss":true,"guard":true})
	g.step({})
	check(g.bag_held(),"X03","格挡取消瞄准后不抛出")
