extends SceneTree
## Play from each published start, using time-stepped movement, sight lines, combat input and the displayed conversation choices.
## No direct character relocation or edits to cash, enemies, quest flags, rewards or weather.
const Sim=preload("res://core/game.gd")
var g
var out=""
var rows=[]
var fails=0
var select=[]
var trace=false
var attempts=[]
var notes=[]
var tic=0
func _init():
	out=ProjectSettings.globalize_path("res://../验收")
	for opt in OS.get_cmdline_user_args():
		if opt.begins_with("--out="):out=opt.substr(6)
		if opt=="--trace":trace=true
		if opt.begins_with("--only="):
			for k in opt.substr(7).split(","):select.append(int(k))
	g=Sim.new()
	root.add_child(g)
	for i in range(1,18):
		if not select.is_empty() and not i in select:continue
		g.setup(i)
		attempts=[]
		notes=[]
		tic=0
		play(i)
		var result=bool(g.s.complete)
		var row={"id":i,"scene":Sim.Routes.LIST[i][0],"result":result,"tick":g.s.tick,"hp":g.p.hp,"pos":str(g.p.pos),
			"cash":g.s.cash,"achievements":g.s.achievements,"wanted":g.s.heat,"journal":g.journal.slice(-10),"actions":attempts,"notes":notes}
		rows.append(row)
		if not result:fails+=1
		print("PASS " if result else "FAIL ","%02d %s %d steps "%[i,row.scene,g.s.tick],g.p.pos," hp ",g.p.hp," ",g.s.achievements)
		if trace or not result:
			print("  actions ",attempts)
			print("  info ",notes.slice(-5)," focus ",g.focus.get("id","")," ",g.p.surface," ",g.p.load," wanted ",g.s.heat)
			print("  events ",g.journal.slice(-6))
	if select.is_empty():
		var f=FileAccess.open(out+"/日志/场景通关.json",FileAccess.WRITE)
		if f:f.store_string(JSON.stringify({"build":g.BUILD,"seed":271207,"results":rows,"failures":fails},"\t"));f.close()
	print("PLAYTHROUGH  ",rows.size()-fails," reached / ",rows.size()," trials")
	g.free()
	quit(0 if fails==0 else 1)
func note(message):
	notes.append(str(message))
	if trace:print("  ",g.s.tick,"  ",message)
func step(input={}):
	g.step(input)
	tic+=1
func run_steps(ticks,cmd={}):
	for i in range(ticks):step(cmd)
func pos():return g.p.pos
func direction(goal):
	var v=goal-pos()
	return atan2(v.x,-v.z)
func at(x,y):return Vector3(x,0.,-y)
func distance(goal):
	return Vector2(goal.x-pos().x,goal.z-pos().z).length()
func turn(x,y):
	var goal=at(x,y)
	step({"yaw":direction(goal)})
func stop_for(ticks=15):run_steps(ticks)
func walk(x,n,stop=.48,run=true,limit=780):
	var goal=at(x,n)
	var since=g.s.tick
	var last=pos()
	var dist=distance(goal)
	for i in range(limit):
		if not g.dialog.is_empty():break
		dist=distance(goal)
		if dist<=stop:break
		var input={"axis":Vector2(0.,1.),"yaw":direction(goal),"run":run and dist>2.36}
		if g.p.hang:input.jump=not g.held("jump")
		step(input)
		if i%60==59:
			if last.distance_to(pos())<.15:break
			last=pos()
	stop_for(10)
	note("walk %.1f %.1f -> %s in %d, search %.1f"%[x,n,str(pos()),g.s.tick-since,g.s.lost])
	return distance(goal)<maxf(stop+.52,.85)
func use(id="",ticks=56):
	var f=g.use.prompt()
	var actual=f.get("id","")
	attempts.append("E "+actual if id=="" or id==actual else "E "+id+"?→"+actual)
	if actual=="" or (id!="" and id!=actual):return false
	step({})
	for i in range(ticks):
		step({"interact":true})
		if trace and i%9==0:note(["交互中",g.focus.get("id",""),g.p.use,g.p.hit,g.p.hp,g.p.stun])
		if not g.dialog.is_empty() or f.hold<=0. or g.p.use_id=="":break
	if g.dialog.is_empty():step({})
	return true
func choose(id):
	if not g.dialog.is_empty():
		for option in g.dialog.actions:
			if option[1]==id:
				attempts.append(id)
				g.life.choose(id)
				return true
	attempts.append("missing "+id)
	if not g.dialog.is_empty():g.life.close()
	return false
func play(i):
	match i:
		1:
			for j in range(125):step({"run":true,"axis":Vector2(0.,1.),"jump":j==25 or j==71})
		2:
			for j in range(348):step({"run":true,"axis":Vector2(0.,1.),"jump":j in [23,112,192,272]})
			walk(53.8,53.5)
			walk(53.8,71.2)
			walk(53.5,82.1)
			walk(60.,95.)
			stop_for(1200)
		3:
			for j in range(340):
				var q=g.s.ferry.pos+Vector3(1.3,0,-.16)
				var near=distance(g.s.ferry.pos)<3.9
				var jump=j==15 or (not near and g.p.vel.y<0 and pos().y<.28 and g.p.water_lock<=0. and g.p.skips<4)
				if g.p.swim and near:jump=j%21==0
				var axis=Vector2(0,1.) if distance(g.s.ferry.pos)>1.46 else Vector2.ZERO
				step({"run":true,"axis":axis,"yaw":direction(q),"jump":jump})
				if g.p.station=="ferry":
					use("pass")
					if g.s.complete:break
				if j%36==0:note(["boat",g.p.pos,g.s.ferry.pos,g.p.station,g.p.swim])
		4:
			use("npc_blade")
			choose("duel")
			for j in range(1000):
				var enemy=g.n.blade
				var v=direction(enemy.pos)
				var defense=enemy.attacking and enemy.wind-enemy.atk_t<=.13 and not enemy.struck
				var a=Vector2(0.,1.) if distance(enemy.pos)>1.65 else Vector2.ZERO
				step({"axis":a,"yaw":v,"attack":not defense and j%22<4,"guard":defense,"point":j%75==39})
				if g.s.complete or not g.s.duel:break
				if j%108==0:note(["duel",g.p.pos,enemy.pos,enemy.hp,enemy.poise])
		5:
			for j in range(175):step({"axis":Vector2(0.,1.),"run":true,"jump":j==24})
			note(["dive",pos(),g.p.swim,g.p.hp])
			walk(68.2,128.5,.55)
			walk(73.,126)
			walk(78,100)
			walk(74.5,95)
		6:
			for j in range(775):
				var q=at(176,19.8)
				step({"axis":Vector2(0.,1.) if pos().x<175. else Vector2.ZERO,"yaw":direction(q),"run":j%60<28,"attack":j%108<36,"evade":j%78==30})
				if g.s.battle!=1:break
				if j%90==0:note(["array",g.p.pos,g.n.witness.pos,g.n.witness.hp])
		7:
			walk(151,88.8)
			turn(151,90)
			use("book")
			walk(151,58)
			walk(126,55)
			walk(126,20)
			walk(129.2,19)
			turn(130,19)
			use("npc_witness")
			choose("proof")
		8:
			walk(38.6,39.6)
			turn(39.6,39.6)
			use("npc_gang0")
			choose("peace")
		9:
			walk(138.,-7.5)
			turn(g.n.gaoler.pos.x,-g.n.gaoler.pos.z)
			if not use("parley"):
				walk(139,-13.6)
				use("cell")
			choose("legal_cell")
			walk(139,-17.1)
			turn(139,-18)
			use("npc_brother")
			walk(139,2.5)
			use("rescue")
		10:
			walk(26.43,32.91)
			turn(25.35,33.6)
			use("npc_master")
			choose("tea")
			if not g.dialog.is_empty():g.life.close()
		11:
			walk(54,40.4)
			turn(54.84,40)
			use("push")
			stop_for(2850)
		12:
			while g.s.cart.t<33.147:step({"toss":true})
			step({})
			stop_for(55)
		13:
			run_steps(23,{"run":true,"axis":Vector2(0,1)})
			stop_for(25)
			step({"toss":true})
			step()
			use("roof_wait")
			while g.time_lapse() and g.s.tick<1720:step()
			run_steps(23,{"run":true,"axis":Vector2(0,1)})
			stop_for(25)
			note(["brake",g.s.roof_run])
		14:
			step({"attack":true})
			stop_for(32)
			step({"art2":true})
			step({"attack":true})
			stop_for(140)
		15:
			use("npc_doctor")
			choose("ford_caravan")
			step()
		16:
			use("npc_inn")
			g.life.close()
			walk(28,34.31)
			turn(28,35.1)
			use("npc_clerk")
			choose("clear_fraud")
		17:
			walk(120,148.5)
			walk(128.4,137.7)
			walk(130.31,137.)
			turn(131,137)
			use("npc_blade")
