extends "res://tests/roam_h.gd"
## Single free-roam character. These are scripted keyboard-equivalent simulation
## frames and real in-game conversation choices. This is not a human playtest.
var marks=[]
var moments=[]
var moving=0
var distance_m=0.
var places={}
var reloads=0
var lost_routes=[]
func _init():
	out=ProjectSettings.globalize_path("res://../验收")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.substr(6)
		if arg=="--trace":trace=true
	var started=Time.get_ticks_msec()
	g=Sim.new()
	game=g
	root.add_child(g)
	rec=Records.new(out+"/运行测试/一局")
	map=Guide.new(self)
	g.setup()
	var ok=run()
	var report={"build":g.BUILD,"seed":g.s.seed,"day":g.s.day,"elapsed_ms":Time.get_ticks_msec()-started,
		"tick":g.s.tick,"marks":marks,"samples":moments,"moving_steps":moving,"distance_m":snappedf(distance_m,.1),
		"purposeful_actions":attempts,"traveled":places.keys(),"reloads":reloads,"arrests":g.s.arrests,
		"achievements":g.s.achievements,"receipts":g.s.deals.values(),"errors":errors,"missed":lost_routes,
		"last_log":g.journal.slice(-15),"pass":ok and errors.is_empty()}
	var f=FileAccess.open(out+"/日志/同档游历.json",FileAccess.WRITE)
	if f:f.store_string(JSON.stringify(report,"\t"));f.close()
	else:errors.append("数据写入失败")
	print("SESSION ",g.s.tick," steps, ",moving," walking inputs, ",report.distance_m," m, ",g.s.deals.size()," receipts, ",reloads," reloads, errors ",errors.size()," ok ",ok)
	if not ok or not errors.is_empty():print("FAIL ",errors," @ ",pos()," ",g.focus.get("id","")," ",attempts.slice(-10)," ",g.journal.slice(-6))
	g.free()
	quit(0 if ok and errors.is_empty() else 1)
func step(input={}):
	var before=pos()
	var previous=g.s.tick
	super.step(input)
	if g.s.tick==previous:return
	if input.get("axis",Vector2.ZERO)!=Vector2.ZERO:moving+=1
	if pos().distance_to(before)<.42:distance_m+=pos().distance_to(before)
	if g.s.tick%1800==0:
		var s=g.s
		moments.append([s.tick,g.sky.clock_string(),s.day,g.Routes.WEATHER[s.climate],g.land.district(pos()),s.cash,s.heat,s.journey,s.deals.size(),int(g.p.hp),moving,s.wages,s.brother])
		if not rec.valid(g.snapshot()) or s.scene!=0 or s.deals.size()>s.journey:errors.append(["完整性",s.tick])
func travel(key):
	if not super.travel(key):return false
	places[key]=true
	return true
func mark(title):
	var s=g.s
	var line=[s.tick,title,g.sky.clock_string(),g.Routes.WEATHER[s.climate],g.land.district(pos()),s.cash,s.heat,s.deals.size(),s.ending,s.brother,s.trust,s.shop,s.pupils,s.supply,s.day]
	marks.append(line)
	print("LEG ",line)
	if not errors.is_empty() or not g.dialog.is_empty():return false
	var snapshot=g.snapshot()
	if not rec.save(g):errors.append(rec.error);return false
	var read=rec.load_game()
	if read.is_empty():errors.append(rec.error);return false
	g.restore(read)
	if g.s.tick!=snapshot.s.tick or g.s.bag!=snapshot.s.bag or g.s.deals!=snapshot.s.deals or g.p.pos!=snapshot.p.pos or g.s.ending!=snapshot.s.ending or g.s.brother!=snapshot.s.brother or g.s.change!=snapshot.s.change:
		errors.append("状态回退 "+title)
		return false
	reloads+=1
	return true
func run():
	if not story(15) or not mark("护镖、取账、救人、送回执、同镖"):return false
	if not travel("guild") or not talk("dispatcher","pass"):return false
	if not travel("inn"):return false
	walk(26.41,32.98)
	if not talk("master","tea") or not choose("learn_trial"):return false
	run_wall()
	if not g.s.mastered or not travel("school"):return false
	walk(20.6,63.3)
	if not talk("student","school") or not talk("student","teach"):return false
	run_wall()
	if not g.s.school or g.s.pupils!=1 or not mark("敬茶学折燕，挂牌收徒"):return false
	if not travel("sky_start") or not use("sky_run"):return false
	for k in range(399):
		step({"axis":Vector2(0,1),"run":true,"jump":k in [25,66,125,214]})
		if g.s.tour>=3:break
	if g.s.tour!=3 or not mark("飞燕三叠"):return false
	if not travel("fire"):return false
	step({"pull":true,"yaw":PI/2})
	stop_for(59)
	if g.s.fire!=2 or not mark("飞石救船工"):return false
	if not travel("witch"):return false
	walk(37.7,99.9)
	walk(37.86,108.45)
	if not use("herb2"):return false
	if not travel("witch") or not talk("son","sell_herb"):return false
	home_shop()
	if not talk("smith","shop") or not talk("smith","restock"):return false
	if not g.s.shop or g.s.stock!=2 or not mark("采山草、开铺进货"):return false
	if not travel("stable"):return false
	walk(71.,31.1)
	turn(71.,32.)
	if not use("horse") or not g.p.ride:return false
	run_steps(73,{"axis":Vector2(0.,1.),"run":true,"yaw":.0})
	if not use("horse") or g.p.ride or g.s.heat>0 or not mark("凭腰牌借马"):return false
	if not travel("woods"):return false
	walk(106,118.47,.26)
	walk(114.,118.35,.28)
	if not talk("blade","token") or not g.s.token or not mark("旧案取信"):return false
	if not travel("arena"):return false
	if g.use.prompt().get("id","")=="npc_witness":
		if not talk("witness","field"):return false
	elif not use("field"):return false
	if not choose("field24"):return false
	play(6)
	stop_for(450)
	if g.s.battle!=2 or not mark("护证人闯阵"):return false
	if not travel("fish") or not fishing():return false
	if not travel("inn"):return false
	walk(30.4,30.1)
	if not talk("inn","meal") or g.p.hp<99. or not mark("钓鱼换饭"):return false
	return explore()
func fishing():
	var before=g.s.fish
	turn(54.7,74.)
	if not use("fish"):return false
	for i in range(315):
		if g.s.bite>0.:break
		step()
	return use("reel") and g.s.fish==before+1
func foot(x,north):
	var dest=at(x,north)
	var path=g.land.route(pos(),dest)
	if path.is_empty():return false
	var index=1
	var progress=pos()
	var revision=g.land.revision
	var unstuck=0
	var start=g.s.tick
	for i in range(path.size()*35+680):
		if revision!=g.land.revision:
			path=g.land.route(pos(),dest)
			if path.is_empty():return false
			revision=g.land.revision
			index=1
			progress=pos()
			unstuck=0
		if distance(dest)<.66:break
		if not g.dialog.is_empty():return false
		var goal=dest
		while index<path.size():
			var pt=path[index]
			goal=Vector3(pt.x,0.,pt.y)
			if distance(goal)>.47:break
			index+=1
		if index==path.size():goal=dest
		if i%48==47:
			if pos().distance_to(progress)<.38:
				unstuck+=1
				if unstuck>3:break
			progress=pos()
		step({"axis":Vector2(0.,1.),"yaw":direction(goal),"jump":unstuck>0 and i%48==47,"listen":i==35 and g.p.qi>45.})
	stop_for(9)
	var ok=distance(dest)<1.01
	if trace:print("WALK ",x," ",north," ",ok," ",pos()," ",g.s.tick-start," ",g.p.surface," ",g.p.hp," ",g.s.heat," ",g.s.brawl)
	if not ok:
		var r=[x,north,str(pos()),index,path.size(),g.s.tick,str(path.slice(maxi(index-4,0),index+3)),g.s.shift_change]
		lost_routes.append(r)
		print("MISSED ",r)
	return ok
func round1():
	if not foot(106.64,42.54):return false
	turn(107.,42.8)
	if not use("work",112):return false
	if not foot(139,1.) or not foot(128,20.) or not foot(88.12,42.25):return false
	if not talk("archivist","order"):return false
	if not foot(47,41.) or not foot(8,42.) or not foot(28,29.):return false
	return mark("码头帮工、访县牢与东岗，再过白石桥")
func round2():
	if not foot(53.,74.) or not fishing():return false
	if not talk("fisher","sell_fish"):return false
	if not foot(47,96) or not foot(75,95):return false
	if not talk("ferryman","ferry_job") or not talk("ferryman","ferry_west"):return false
	stop_for(380)
	if g.s.passage.on or not foot(46.6,94.17):return false
	if not talk("porter","ferry_end"):return false
	if not foot(30.,100.) or not foot(53,74.) or not foot(20.,60.) or not foot(28.,29.):return false
	return mark("钓鱼、过河交牌、回城")
func round3():
	if not foot(94.,9.) or not foot(139.,1.) or not foot(74.,40.) or not foot(74.,95.):return false
	if not foot(128.,20.) or not foot(151.,53.):return false
	if not foot(120.,124.) or not foot(122.,141.) or not foot(111,154):return false
	if not foot(116.,126.) or not foot(75.,95.) or not foot(47.,96.) or not foot(30.,100.) or not foot(53.,74.) or not foot(28.,29.):return false
	return mark("南仓、行宫外、山门、东渡一圈")
func board_game():
	walk(24.86,31.11)
	turn(25,32.63)
	if not use("dice") or not choose("roll0") or g.s.dice.size()!=4:return false
	g.life.close()
	walk(29.96,32.25)
	turn(30,33.42)
	if not use("board") or g.dialog.get("kind","")!="board":return false
	for move in [0,8,6,2,5,1,3,7]:
		if g.dialog.kind=="board" and g.s.board[move]==0:
			attempts.append("棋 "+str(move))
			g.life.play_square(move)
	if g.dialog.kind!="board_done":return false
	g.life.close()
	walk(28.0,29.)
	return mark("回醉月楼下棋，比点")
func explore():
	var count=0
	for cycle in range(6):
		match cycle:
			0:
				if not board_game():return false
			1:
				walk(30.4,30.1)
				if not talk("inn","tip") or not choose("mark_cart"):return false
				walk(28.,29.)
			2:
				if not talk("brother","joint") or not mark("约陆衡再同镖"):return false
			3:
				if not story(10) or not mark("换装和恢复"):return false
				walk(28.,29.)
			4:
				walk(30.4,30.1)
				if g.s.fraud==1:
					if not talk("inn","pay_fraud"):return false
				elif not talk("inn","tip") or not choose("mark_cart"):return false
				walk(28.,29.)
		for pass_index in range(3):
			match (pass_index+cycle)%3:
				0:
					if not round1():return false
				1:
					if not round2():return false
				2:
					if not round3():return false
			count+=1
		if g.s.tick>=108000:break
	if g.s.tick<108000 or g.s.day!=1 or moving<72000 or count<12:return false
	if not mark("半小时到，先存档再进客房"):return false
	var lodging=0
	while g.s.day==1 and lodging<5:
		if not lodge():return false
		lodging+=1
	if g.s.day!=2 or g.s.earnings<=0 or not mark("天亮，带着昨天的生意回城"):return false
	var due=g.s.earnings
	var cash=g.s.cash
	home_shop()
	if not talk("smith","collect") or g.s.earnings!=0 or g.s.cash!=cash+due:return false
	if not travel("inn") or not talk("brother","joint"):return false
	var trip=g.s.aid_trip
	for k in range(18000):
		step()
		if g.s.deals.has(trip):break
	if not g.s.deals.has(trip) or not g.s.deals[trip].together:return false
	if not mark("收回货款、次日再同镖"):return false
	return g.s.ending=="旧账见光" and g.s.brother=="safe" and g.s.mastered and g.s.pupils==1 and g.s.shop and g.s.battle==2 and g.s.fire==2 and g.s.wages>0 and g.s.guild_pass and g.s.run_best>0
