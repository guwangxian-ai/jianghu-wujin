extends SceneTree
## Boundary cases use explicit fixtures. Real input paths live in playthrough, branches, town_routes and live.
const Game=preload("res://core/game.gd")
const Store=preload("res://core/record.gd")
const Guide=preload("res://ui/guide.gd")
var game
var g
var rec
var nav
var out
var results=[]
var failures=0
var last_note=""
func _init():
	out=ProjectSettings.globalize_path("res://../验收")
	for opt in OS.get_cmdline_user_args():
		if opt.begins_with("--out="):out=opt.substr(6)
	var start=Time.get_ticks_msec()
	rec=Store.new(out+"/运行测试/系统/")
	g=Game.new()
	game=g
	root.add_child(g)
	nav=Guide.new(self)
	records()
	transport()
	weather()
	shallows()
	keep_crossing()
	stopping()
	society()
	terrain()
	var f=FileAccess.open(out+"/日志/系统边界.json",FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"build":g.BUILD,"failures":failures,"count":results.size(),"results":results},"\t"))
		f.close()
	else:failures+=1
	print("SYSTEMS  ",results.size()-failures," passed / ",failures," failed in ",Time.get_ticks_msec()-start," ms")
	g.free()
	quit(0 if failures==0 else 1)
func flash(msg,_secs=2):
	last_note=msg
func keys_in(msg):return msg
func check(ok,name,details=""):
	if not ok:
		failures+=1
		print("FAIL ",name," ",details)
	results.append({"passed":ok,"label":name,"observed":str(details)})
func steps(count,keys={}):
	for i in range(count):g.step(keys)
func records():
	# Test all slots, including the procedural 100-person formation.
	for scene in range(g.Routes.LIST.size()):
		g.setup(scene)
		steps(9)
		var before=g.snapshot()
		var slot=0 if scene==0 else 1
		var ok=rec.save(g)
		var data=rec.load_game(slot)
		if data.is_empty():
			check(false,"场景读档 "+str(scene),rec.error)
			continue
		g.restore(data)
		var same=before.p.pos==g.p.pos and before.s.bag==g.s.bag and before.rng==g.rng.state and before.s.tick==g.s.tick and before.s.scene==g.s.scene
		check(ok and same and g.n.size()==before.people.size(),"存读 / "+g.Routes.LIST[scene][0],[g.n.size(),g.s.scene])
		steps(7)
		check(rec.valid(g.snapshot()),"读档后继续 / "+str(scene))
	check(rec.load_game(0).s.scene==0 and rec.load_game(1).s.scene==g.Routes.LIST.size()-1,"试玩与自由档隔离")
	g.setup()
	steps(5)
	rec.save(g)
	steps(35)
	rec.save(g)
	var saved=rec.read_blob("journey.sav")
	var invalid=saved.duplicate(true)
	invalid.p.hp=NAN
	check(not rec.valid(invalid),"非有限数拒绝")
	invalid=saved.duplicate(true)
	invalid.s.bag.owner="hero"
	check(not rec.valid(invalid),"矛盾物主拒绝")
	invalid=saved.duplicate(true)
	invalid.s.bag.pos=Vector3.INF
	check(not rec.valid(invalid),"异常坐标拒绝")
	invalid=saved.duplicate(true)
	invalid.people.erase("guard1")
	check(not rec.valid(invalid),"关键人物缺失拒绝")
	var testfile=rec.folder+"journey.sav"
	var raw=FileAccess.get_file_as_bytes(testfile)
	raw[int(raw.size()/2)]^=48
	var f=FileAccess.open(testfile,FileAccess.WRITE)
	f.store_buffer(raw)
	f.close()
	var rescue=rec.load_game(0)
	check(not rescue.is_empty() and rescue.s.tick==5 and rec.error!="","改动中间字节恢复备份",rec.error)
	rec.save(g)
	var future=g.snapshot()
	future.version=rec.FORMAT+1
	rec.write_blob("future-probe.sav",future)
	var ok=rec.write_blob("future-probe.sav",g.snapshot(),true)
	check(not ok and rec.read_blob("future-probe.sav").version==rec.FORMAT+1,"较新格式不会被覆盖",rec.error)
	g.setup(0)
	g.debug=true
	steps(59,{"run":true,"axis":Vector2(0,1)})
	var path=rec.export_trace(g)
	var data=JSON.parse_string(FileAccess.get_file_as_string(path))
	check(data!=null and data.recent_input.size()>0 and data.frame==59,"调试记录可回读",path.get_file())
func transport():
	for i in range(nav.SPOTS.size()):
		g.setup()
		var ok=nav.travel(i)
		steps(2)
		var name=nav.SPOTS[i][0]
		check(ok and g.land.fits(g.p.pos,.26,1.61) and g.p.ground and not g.p.swim,"驿行落地 / "+name,[g.p.pos,g.p.surface])
	g.setup(1)
	check(not nav.travel(0),"空巷禁驿行")
	g.setup(12)
	check(not nav.travel(6),"银袋不能搭车")
	g.setup(2)
	check(g.s.heat==3 and not nav.travel(3),"通缉禁快行")
	g.setup(0)
	g.s.ferry_job=true
	check(not nav.travel(12),"渡牌须亲送")
	g.setup(15)
	g.story.take_packet()
	check(not nav.travel(13),"药包须亲送")
	g.setup()
	g.p.pos=g.at(8,40)
	g.cargo.begin()
	g.cargo.switch_to("hand","hero",g.p.pos+Vector3.UP)
	var b=g.s.bag
	g.p.pos=g.at(109,40)
	check(not g.cargo.deliver("legal","hero",b.v),"反向拒收在起点")
	g.p.pos=g.at(7.19,40)
	check(g.cargo.deliver("legal","hero",b.v) and g.s.deals.has(2) and g.s.bag.pos.distance_to(g.cargo.GUILD_BOX)<.001,"反向归西镖局")
	g.setup()
	g.cargo.embark(false)
	steps(57)
	var pos=g.p.pos
	rec.save(g)
	steps(36)
	var expected=g.p.pos
	var d=rec.load_game(0)
	g.restore(d)
	steps(36)
	check(g.s.passage.on and g.p.pos.distance_to(expected)<.001 and pos.distance_to(g.p.pos)>1.,"船行中存读",g.p.pos)
	g.step({"jump":true})
	check(not g.p.ground and g.p.station!="passage","中途能跳船")
	steps(250)
	check(not g.s.passage.on and g.p.pos.x<68.,"船靠岸不强拉落水玩家",g.p.pos)
func weather():
	g.setup(12)
	g.s.flood=true
	g.land.sync(g.s)
	g.cargo.launch(g.cargo.aim_velocity().normalized()*11.)
	var deck=false
	for i in range(1190):
		g.s.cart.t+=1./60.
		g.cargo.move_truck()
		g.cargo.objects()
		g.cargo.resolve()
		if g.s.bag.status=="truck":deck=true
	check(g.s.truck.gone and g.s.truck.get("west_stop",false) and g.s.truck.pos.x<54.,"涨水货车留西岸",g.s.truck.pos)
	g.setup(12)
	g.s.cart.t=33.18
	g.p.aim=.7
	g.s.flood=true
	g.land.sync(g.s)
	g.cargo.launch(g.cargo.aim_velocity())
	deck=false
	for i in range(1000):
		g.s.cart.t+=1./60.
		g.cargo.move_truck()
		g.cargo.objects()
		g.cargo.resolve()
		if g.s.bag.status=="truck":deck=true
	check(deck and g.s.bag.status=="ground" and g.s.bag.pos.distance_to(g.at(53,16,.12))<.03,"涨水飞银在西岸可取",g.s.bag.pos)
	for direction in [false,true]:
		g.setup()
		g.s.switch_route=true
		if not direction:g.cargo.begin()
		g.cargo.begin()
		g.s.cart.t=.1
		for i in range(1500):g.cargo.vehicles()
		g.s.flood=true
		g.land.sync(g.s)
		var water=false
		for i in range(6000):
			g.cargo.vehicles()
			g.cargo.resolve()
			if g.land.ground(g.s.cart.pos,.3)[1]=="water":water=true
			if g.s.cart.arrived:break
		check(not water and not g.s.cart.south and g.s.cart.arrived and g.s.bag.status=="done","在途南路转白石桥 "+str(direction),g.s.cart.pos)
	g.setup()
	g.s.cart.t=46.81
	g.cargo.move_truck()
	g.s.flood=true
	g.land.sync(g.s)
	check(g.land.named.lowbridge.on,"桥上已有车时等车过去",g.s.truck.pos)
	g.s.cart.t=52.6
	g.cargo.move_truck()
	g.land.sync(g.s)
	check(not g.land.named.lowbridge.on,"最后一车离桥后收桥")
	g.setup(15)
	g.story.end_ford()
	g.life.talk("son")
	check(g.s.late and not available("cure") and g.s.grain_late,"春汛无人干预影响药铺")
	g.life.close()
	g.sky.set_clock(810.)
	g.life.talk("son")
	check(available("cure"),"午后药庐恢复接诊")
	g.life.close()
	g.setup(0)
	g.sky.force(5,300.,2)
	g.p.pos=g.at(20,40)
	steps(90,{"run":true,"axis":Vector2(0,1),"yaw":1.57})
	var footprints=0
	for t in g.s.tracks:
		if t[3]=="hero":footprints+=1
	check(footprints>=2,"雪地留下脚印",footprints)
	g.p.pos=g.at(27,30)
	g.p.vel=Vector3.ZERO
	steps(21,{"run":true,"axis":Vector2(0,1),"yaw":0.})
	var more=0
	for t in g.s.tracks:
		if t[3]=="hero":more+=1
	check(more==footprints,"檐下不再添新脚印",[footprints,more])
func shallows():
	# Select the start of a particular day, then walk with no jumping,
	# teleport, training assistance or test-time override to the movement code.
	for level in range(3):
		for sign_x in [-1,1]:
			g.setup()
			g.s.day=6 if level==2 else 1
			g.s.next_day_flood=level==1
			g.sky.set_clock(2879.99)
			steps(2)
			g.p.pos=g.at(60.-sign_x*7.,78.)
			g.motion.sample_floor()
			var swam=0
			var shoal=0
			for i in range(430):
				g.step({"axis":Vector2(0.,1.),"yaw":sign_x*PI/2.})
				if g.p.swim:swam+=1
				if g.p.ground and g.p.surface=="shoal":shoal+=1
				if (g.p.pos.x-60.)*sign_x>=6.6:break
			var crossed=(g.p.pos.x-60.)*sign_x>=6.6 and g.p.ground and not g.p.swim
			var mode=swam==0 and shoal>95 if level==2 else swam>120 and shoal==0
			check(crossed and mode,["常水","洪水","秋浅"][level]+("向东" if sign_x>0 else "向西"),[g.p.pos,swam,shoal])
	g.setup()
	g.p.pos=g.at(60.,78.,g.land.water_h)
	g.motion.sample_floor()
	g.s.day=6
	g.sky.set_clock(2879.99)
	steps(2)
	check(g.s.lowwater and g.p.ground and not g.p.swim and g.p.surface=="shoal","人在河中时露滩",g.p.pos)
	g.s.next_day_flood=true
	g.sky.set_clock(2879.99)
	steps(2)
	check(not g.s.lowwater and g.s.flood and g.p.swim and not g.p.ground and absf(g.p.pos.y-g.land.water_h)<.05,"人在浅滩时涨水",g.p.pos)
	var legacy=g.snapshot()
	legacy.s.cart.erase("hero_handoff")
	legacy.s.cart.returned=true
	check(rec.valid(legacy) and not legacy.s.cart.hero_handoff,"旧档无法证明交回时不发赏金")
	var bad=g.snapshot()
	bad.s.cart.hero_handoff="yes"
	check(not rec.valid(bad),"拒绝类型不符的交还标记")
func keep_crossing():
	# Midstream loss of walkable ground during the day transition. The
	# holder must survive a reload in water and reach a real turn-in.
	for owner in ["thief","esc1","esc2"]:
		for north in [16.,78.]:
			g.setup()
			var state=g.s
			if north==78.:
				state.lowwater=true
				state.season=2
				state.day=8
			state.next_day_flood=true
			g.sky.set_clock(2879.99)
			state.cart.t=43.
			state.cart.ambush=true
			state.cart.thief_first=true
			state.cart.stolen=true
			state.cart.original=false
			state.cart.returned=owner!="thief"
			state.bag.sealed=owner!="thief"
			var loc=g.at(59.1 if owner!="esc2" else 60.65,north,-.26 if north==78. else 0.)
			g.n[owner].pos=loc
			g.cargo.switch_to("hand",owner,g.cargo.carry_point(g.n[owner]))
			var active=state.bag.v
			steps(18)
			var began=state.flood and g.n[owner].has("swimming") and state.bag.owner==owner and state.bag.v==active
			if not rec.save(g):
				check(false,"水中保存",rec.error)
				continue
			var reading=rec.load_game(0)
			if reading.is_empty():
				check(false,"水中读取",rec.error)
				continue
			g.restore(reading)
			var ashore=false
			var limit=0.
			var ticks=0
			var old=g.n[owner].pos
			for k in range(7700):
				g.step({})
				var next=g.n[owner].pos
				if not ashore:
					limit=maxf(limit,Vector2(old.x-next.x,old.z-next.z).length())
					if not g.n[owner].has("swimming") and g.land.ground(next,.3,.238)[1]!="water":
						ashore=true
						ticks=g.s.tick
				old=next
				if g.s.deals.has(1):break
			var paid=g.s.deals.size()==1 and g.s.deals[1].amount==0 and g.s.cash==20
			check(began and ashore and ticks<180 and limit<.06 and paid,"收桥与淹滩 "+owner+" / "+str(north),[began,ticks,limit,g.s.tick,g.s.deals.get(1,{}).get("title","无收据")])
func stopping():
	g.setup(13)
	var run={"run":true,"axis":Vector2(0.,1.)}
	steps(20,{"axis":Vector2(0.,1.)})
	steps(20)
	check(g.s.roof_run.dry<0.,"未到全速不能伪造成绩")
	g.step({"toss":true});g.step({})
	steps(23,run)
	steps(4)
	var ok=rec.save(g)
	check(g.s.roof_run.testing and ok,"制动中保存")
	steps(21)
	var first=g.s.roof_run.dry
	var slot=rec.load_game(1)
	if not slot.is_empty():g.restore(slot)
	steps(21)
	check(not slot.is_empty() and absf(first-.8)<.012 and absf(first-g.s.roof_run.dry)<.002,"制动中载入后距离连续")
	var bad=g.snapshot()
	bad.s.roof_run.until=1000000
	check(not rec.valid(bad),"拒绝不合理的等候时限")
	g.step({"toss":true});g.step({})
	g.step({"interact":true});g.step({})
	check(g.time_lapse() and g.s.roof_run.until==1680,"能等到雨天")
	g.step(run)
	check(not g.time_lapse(),"移动打断等雨")
	g.step({"toss":true});g.step({})
	g.step({"interact":true});g.step({})
	for i in range(1760):
		if not g.time_lapse():break
		g.step({})
	check(g.s.slip and g.s.tick==1680 and g.s.roof_run.dry>0.,"回到起点保留钟点和干瓦成绩")
	steps(23,run)
	steps(5)
	g.step(run)
	check(not g.s.complete and g.s.roof_run.wet<0.,"中断制动不会达成")
	g.retry()
	steps(8702)
	check(not g.s.complete and g.s.roof_run.dry<0. and g.s.roof_run.wet<0.,"等待整场雨不会自动达成")
func available(id):
	for a in g.dialog.get("actions",[]):
		if a[1]==id:return true
	return false
func society():
	for day in [1,2,3]:
		g.setup()
		g.s.day=day
		g.story.begin_fraud()
		g.life.talk("clerk")
		var has_face=available("clear_fraud")
		var has_voice=available("mark_ferryman")
		check(has_face==(day==3) and has_voice==(day==1) and g.s.heat==0 and g.s.warrant==0,"冒名客证词 / "+g.s.fraud_witness,[has_face,has_voice,g.s.fraud_clue])
		g.life.close()
	g.setup()
	var dark=g.n.guard2
	dark.pos=g.at(10,40)
	dark.face=Vector3.RIGHT
	g.p.pos=g.at(16,40)
	var knows=g.law.can_identify(dark,g.p.pos)
	g.p.wear=true
	var stranger=g.law.can_identify(dark,g.p.pos)
	dark.familiar=true
	check(knows and not stranger and g.law.can_identify(dark,g.p.pos),"换装只影响陌生人的辨认")
	g.setup()
	var key=g.law.incident("escape",g.p.pos,4)
	g.law.confirm(key,"guard1",g.p.pos)
	check(g.s.heat==4 and g.n.chief.intent=="pursue" and g.n.roof_guard.intent=="pursue","四级名捕与飞捕合围")
	check(not g.land.fits(g.at(55,42)) and g.land.fits(g.at(55,40)) and g.land.grid.is_point_solid(Vector2i(55,-42)),"桥口两侧路障与中间退路")
	g.law.stand_down()
	check(g.s.warrant==4 and g.s.heat==0 and g.land.fits(g.at(55,42)),"撤障后保留旧案")
	g.law.settle()
	check(g.s.warrant==0 and g.s.charges.is_empty() and g.s.cases[key].paid,"销案与通缉记录分离")
	g.setup()
	g.s.cash=0
	g.life.talk("master")
	g.life.choose("tea")
	check(g.s.cash==0 and g.s.day_tea==0,"余额不足不建人情")
	g.s.cash=10
	g.life.talk("master")
	g.life.choose("tea")
	g.life.close()
	g.life.talk("master")
	check(g.s.day_tea==1 and g.s.cash==9 and not available("tea"),"敬茶每日一次")
	g.life.close()
	g.setup(0)
	g.story.begin_snow()
	g.s.snow_time=.1
	steps(15)
	check(g.s.snow!=1 and g.n.blade.active and not g.s.snow_help,"雪夜错过仍会获救",g.s.snow)
	g.setup()
	g.story.start_fire()
	g.s.fire_time=.07
	steps(12)
	check(g.s.fire==3 and g.s.supply==3,"火场自结算")
func terrain():
	g.setup()
	g.p.pos=g.at(107,42.1)
	steps(270,{"interact":true})
	check(g.s.cash==23,"一直按住只执行一次交互",g.s.cash)
	steps(2)
	steps(111,{"interact":true})
	check(g.s.cash==26,"松开后可以再搬箱",g.s.cash)
	g.setup()
	g.p.pos=g.at(121.3,141.)
	g.motion.sample_floor()
	steps(470,{"axis":Vector2(0.,1.),"yaw":-PI*.5})
	check(g.p.pos.x<89. and g.p.pos.y>=13.97,"从谷底全程步行上崖",g.p.pos)
	steps(470,{"axis":Vector2(0.,1.),"yaw":PI*.5})
	check(g.p.pos.x>119. and g.p.pos.y<.5 and g.p.hp>=99.,"石阶步行下山无伤",g.p.pos)
	g.setup()
	var reach=g.land.route(g.at(28,32),g.cargo.CRATE)
	var cut=false
	var prev=Vector3(28,1,-32)
	for pair in reach:
		var target=Vector3(pair.x,1.,pair.y)
		if pair.x>105.:break
		if not g.land.clear(prev,target):cut=true
		prev=target
	check(reach.size()>60 and not cut,"酒楼出口不穿薄墙",reach.size())
