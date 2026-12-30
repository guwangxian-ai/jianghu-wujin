extends "res://tests/playthrough.gd"
## Multi-system stories, always from a new free-roam slot. Travel uses the real map's restrictions.
const Guide=preload("res://ui/guide.gd")
const Records=preload("res://core/record.gd")
var game
var map
var rec
var errors=[]
const RUNS=["穿街护镖、调车救人","取账、签押、东岗讨薪","租铺、歇脚、次日收账","采药、看诊、回售","拜师、武馆、授徒","西渡、船帮与交牌","东岗证词比对与调岗","马厩骑行和下马","破棚、做工抵债、北院重开","客栈换装与恢复","天候、存档与重进","镖局线索引向新案","燕行台三檐计时、轨迹与重试","兄弟同镖、垫钱、捎信与再护镖","公堂讨薪、亲送回执","南仓泄密、暗门与两面江湖"]
func _init():
	out=ProjectSettings.globalize_path("res://../验收")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.substr(6)
		if arg=="--trace":trace=true
		if arg.begins_with("--only="):
			for k in arg.substr(7).split(","):select.append(int(k))
	g=Sim.new()
	game=g
	root.add_child(g)
	map=Guide.new(self)
	rec=Records.new(out+"/运行测试/自由江湖")
	for j in range(1,RUNS.size()+1):
		if not select.is_empty() and not j in select:continue
		attempts=[]
		notes=[]
		errors=[]
		g.setup()
		var ok=story(j)
		var readable=rec.valid(g.snapshot())
		if not readable:errors.append("存档结构无效")
		ok=bool(ok) and errors.is_empty()
		rows.append({"title":RUNS[j-1],"pass":ok,"tick":g.s.tick,"pos":str(pos()),"errors":errors,"choices":attempts,"cash":g.s.cash,"achievements":g.s.achievements,"alerts":g.s.heat,"journal":g.journal.slice(-12)})
		print("PASS " if ok else "FAIL ",j," ",RUNS[j-1]," ",g.s.tick," ",str(pos()),"  ",str(attempts).left(150))
		if not ok or trace:
			print("  ",errors," ",notes.slice(-4)," focus ",g.focus.get("id","")," heat ",g.s.heat," cash ",g.s.cash)
			print("  ",g.journal.slice(-7))
		if not ok:fails+=1
	if select.is_empty():
		var f=FileAccess.open(out+"/日志/自由江湖.json",FileAccess.WRITE)
		if f:f.store_string(JSON.stringify({"build":g.BUILD,"seed":271207,"results":rows,"failures":fails},"\t"));f.close()
	print("ROAM  ",rows.size()-fails," / ",rows.size())
	g.free()
	quit(1 if fails>0 else 0)
func flash(t,sec=0):
	note(t)
func travel(key):
	for i in range(map.SPOTS.size()):
		if map.SPOTS[i][1]!=key:continue
		attempts.append("M "+key)
		if not map.travel(i):
			errors.append("无法搭车 "+key)
			return false
		stop_for(2)
		return true
	return false
func talk(id,code):
	turn(g.n[id].pos.x,-g.n[id].pos.z)
	if not use("npc_"+id):
		errors.append("无法交谈 "+id+" @ "+str(g.n[id].pos))
		return false
	if not choose(code):
		errors.append("无选项 "+code)
		return false
	return true
func lodge():
	if not travel("inn"):return false
	walk(30.4,30.1)
	if not talk("inn","rest_warn") or not choose("rest"):return false
	var phase=g.s.phase
	for count in range(10100):
		if g.s.rest_until<=0:break
		step()
	stop_for(12)
	return g.s.rest_until==0
func run_wall():
	travel("training")
	for k in range(113):
		step({"axis":Vector2(0.,1.),"run":true,"jump":k==25 or k==71})
	stop_for(65)
func home_shop():
	if not travel("delivery"):return
	walk(105.,40.51)
func story(j):
	match j:
		1:
			walk(27.82,40.25)
			walk(45.6,40.)
			while g.s.cart.t<24.74:step()
			walk(54.1,40.48)
			turn(54.84,40)
			use("push")
			stop_for(2710)
			if g.s.cash!=32 or g.s.trust!=1:return false
			if not travel("guild") or not talk("dispatcher","helper"):return false
			if not travel("jail"):return false
			play(9)
			return g.s.brother=="safe" and g.s.first_rescue and g.s.gate_safe and g.s.trust>=2
		2:
			travel("inn")
			walk(30.4,30.1)
			if not talk("inn","coat"):return false
			travel("palace")
			play(7)
			if not g.s.proof:return false
			if g.wanted():
				walk(128,-.5)
				walk(119.,1.2)
				stop_for(1240)
			if not travel("watch"):return false
			walk(88.1,42.23)
			if not talk("archivist","wages"):return false
			return g.s.wages==1 and g.s.boat_rep>=2 and g.s.office>0 and g.s.cash>=23
		3:
			home_shop()
			if not talk("smith","shop") or not talk("smith","restock"):return false
			if g.s.stock!=2 or g.s.cash!=3:return false
			for i in range(4):
				if not lodge():return false
			note(["next morning",g.s.day,g.s.phase,g.s.earnings,g.s.deals.size()])
			if g.s.day!=2 or not g.s.earnings>0:return false
			home_shop()
			var earned=g.s.earnings
			if not talk("smith","collect"):return false
			return g.s.earnings==0 and g.s.cash==3+earned and g.s.stock==0
		4:
			travel("witch")
			walk(37.7,99.9)
			walk(37.86,108.45)
			use("herb2")
			travel("witch")
			if not talk("son","sell_herb"):return false
			if not talk("son","cure"):return false
			return g.s.herbs==0 and g.s.cash==23 and g.p.hp==100.
		5:
			walk(26.41,32.98)
			if not talk("master","learn_trial"):return false
			run_wall()
			if not g.s.mastered:return false
			travel("school")
			walk(20.6,63.3)
			if not talk("student","school") or not talk("student","teach"):return false
			run_wall()
			return g.s.pupils==1 and g.s.school and g.s.cash==10
		6:
			travel("cross")
			if not talk("ferryman","ferry_job") or not talk("ferryman","ferry_west"):return false
			if not g.s.passage.on or g.p.station!="passage":return false
			stop_for(130)
			if pos().x>64. or pos().x<56. or g.p.station!="passage":return false
			stop_for(125)
			if g.s.passage.on or g.p.station=="passage":return false
			walk(46.68,94.13)
			if not talk("porter","ferry_end"):return false
			return not g.s.ferry_pass and g.s.boat_rep>=1 and g.s.cash==22
		7:
			stop_for(3100)
			travel("watch")
			walk(88.1,42.3)
			if not talk("archivist","cases") or not choose("compare") or not choose("accuse"):return false
			if not talk("archivist","order"):return false
			stop_for(60)
			return g.s.office==1 and g.s.cash==23 and g.s.patrol_order>g.s.time
		8:
			travel("stable")
			walk(71.,31.1)
			turn(71.,32.)
			use("horse")
			if not g.p.ride:return false
			for i in range(75):step({"axis":Vector2(0.,1.),"run":true,"yaw":.0})
			var dist=distance(at(71,32))
			use("horse")
			return not g.p.ride and dist>7. and g.s.cases.size()>0
		9:
			travel("fruit")
			turn(40,36)
			for i in range(70):step({"attack":i<36})
			if not g.s.broken or g.s.debt!=6:return false
			walk(34.,38.1)
			walk(34.5,23.9)
			stop_for(1360)
			if not travel("delivery"):return false
			walk(106.96,42.43)
			turn(107,42.8)
			use("work",122)
			use("work",122)
			return g.s.debt==0 and not g.s.broken and not g.land.named.yard_door.on
		10:
			walk(30.4,30.1)
			if not talk("inn","coat") or not g.p.wear:return false
			if not talk("inn","coat"):return false
			return not g.p.wear
		11:
			if not lodge():return false
			if not rec.save(g):return false
			var tick=g.s.tick
			var c=g.s.change
			var count=g.s.deals.size()
			var data=rec.load_game()
			if data.is_empty():return false
			g.restore(data)
			return g.s.tick==tick and g.s.change==c and g.s.deals.size()==count and count==1 and g.s.cash==20
		12:
			travel("guild")
			if not talk("dispatcher","old_case") or not choose("mark_book"):return false
			return g.pin=="book"
		13:
			if not travel("sky_start") or not use("sky_run"):return false
			for j0 in range(2):
				if j0==1:
					if not rec.save(g):return false
					g.restore(rec.load_game())
					g.course.start()
				for k in range(389):
					step({"axis":Vector2(0,1),"run":true,"jump":k in [25,66,125,214]})
					if k%15==0 or k in [65,66,124,125,213,214]:
						note(["trial",k,pos(),g.p.surface,g.p.wall,g.p.hang,g.s.run_pad,g.s.tour])
					if g.s.tour>=3:break
				if g.s.tour!=3:return false
			return g.s.run_pad==4 and g.s.ghost.size()>64 and g.s.run_best>0 and g.s.best_splits.size()==4
		14,15,16:
			if not story(1):return false
			if j==14:
				if not travel("inn") or not talk("brother","wages_pay"):return false
			else:
				if not travel("palace"):return false
				play(7)
				if not g.s.proof:return false
				if g.wanted():
					walk(128,-.5)
					walk(119.,1.2)
					stop_for(1240)
				if j==16:
					if not travel("store"):return false
					walk(94.,11.2)
					if not talk("contact","sell_info"):return false
					if not g.s.back_street or not g.s.evidence_used:return false
					if not talk("contact","wages_pay"):return false
				else:
					if not travel("watch"):return false
					walk(88.1,42.23)
					if not talk("archivist","wages"):return false
			if not travel("cross") or not talk("ferryman","receipt"):return false
			if not rec.save(g) or not g.s.letter:return false
			g.restore(rec.load_game())
			if not travel("inn") or not talk("brother","receipt_end"):return false
			if g.s.ending!=["倾囊相济","旧账见光","两面江湖"][j-14] or g.s.letter:return false
			if not choose("joint"):return false
			var trip=g.s.aid_trip
			if trip==0:return false
			var arrived=false
			var joined=false
			for k in range(18000):
				step()
				if g.s.journey!=trip:continue
				if g.n.brother.pos.distance_to(g.s.cart.pos)<4.:arrived=true
				if g.n.brother.attacking:joined=true
				if g.s.deals.has(trip):break
			note([g.s.ending,trip,"arrived",arrived,"joined",joined,g.s.deals])
			return arrived and joined and g.s.aid_trip==0 and g.s.deals.has(trip) and g.s.deals[trip].get("together",false)
	return false
