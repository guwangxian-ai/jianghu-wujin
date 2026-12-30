extends "res://tests/playthrough.gd"
## Alternative routes. No synthetic player state. Attach interaction inputs only when the game offers the verb.
func _init():
	out=ProjectSettings.globalize_path("res://../验收")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.substr(6)
		if arg=="--trace":trace=true
		if arg.begins_with("--only="):
			for k in arg.substr(7).split(","):select.append(int(k))
	g=Sim.new()
	root.add_child(g)
	for j in range(1,13):
		if not select.is_empty() and not j in select:continue
		attempts=[]
		notes=[]
		var desc=["","夺袋私卖","先劫再还","截匪追回","旁观","潜入取钥救人","飞石放梯","末班船与送药","钓鱼收线","拜师试招","街头交锋","掷骰与下棋","踏水四步"][j]
		var ok=test_branch(j)
		var line={"branch":desc,"pass":bool(ok),"tick":g.s.tick,"scene":g.s.scene,"hp":g.p.hp,"cash":g.s.cash,"pos":str(pos()),
			"actions":attempts,"notes":notes.slice(-6),"events":g.journal.slice(-15),"first_receipt":g.s.deals.get(1,{})}
		rows.append(line)
		if not ok:fails+=1
		print("PASS " if ok else "FAIL ",j," ",desc," ",g.s.tick,"  ",pos()," ",str(attempts).left(130))
		if not ok or trace:
			print("  ",notes.slice(-5),"  ",g.focus.get("id",""),"  ",g.p.load,"  ",g.s.heat)
			print("  ",g.journal.slice(-7))
	if select.is_empty():
		var f=FileAccess.open(out+"/日志/玩法分支.json",FileAccess.WRITE)
		if f:f.store_string(JSON.stringify({"build":g.BUILD,"seed":271207,"results":rows,"failures":fails},"\t"));f.close()
	print("BRANCHES  ",rows.size()-fails," / ",rows.size())
	g.free()
	quit(1 if fails>0 else 0)
func robbery():
	g.setup(11)
	walk(50.95,39.14)
	while g.s.cart.t<27.85:step()
	turn(52.,40.)
	note(["解绳",pos(),g.cargo.tail(),g.n.thief.pos,g.s.cart.tied])
	use("untie",84)
	note(["持有",g.s.bag.owner,g.s.cart.tied,g.s.cart.t])
	return g.bag_held()
func follow_box():
	walk(91.5,16.4)
	walk(91.5,25.8)
	walk(91.5,39.)
	walk(108.65,40.)
	turn(110,40)
	use("legal")
func test_branch(j):
	match j:
		1:
			if not robbery():return false
			walk(46.3,38.5)
			walk(46.37,32.7)
			walk(52.55,31.)
			walk(53.15,16.)
			walk(84.,16.)
			walk(88.,8.68)
			walk(94.,8.61)
			walk(94.,11.63)
			turn(94.,12.)
			note(["watches",g.n.guard1.pos,g.n.guard2.pos,g.n.roof_guard.pos,g.law.guard_sight()])
			if g.use.prompt().get("id","")=="bolt":use("bolt")
			use("sell")
			stop_for(60)
			return g.s.cash==44 and g.s.deals.size()==1 and g.s.deals[1].who=="hero"
		2:
			if not robbery():return false
			var id=g.focus.get("id","")
			if id in ["esc1","esc2"]:use(id)
			else:
				walk(g.n.esc2.pos.x,-g.n.esc2.pos.z,1.2)
				use()
			walk(46.0,38.)
			walk(46.23,26.1)
			walk(26.,25.5)
			walk(21.,22.)
			walk(5.,23.)
			walk(0.,-23.)
			walk(29.,-23.)
			walk(51.,-18.)
			walk(78.,-18.)
			stop_for(520)
			return g.s.cash==20 and g.s.deals.has(1) and g.s.deals[1].result=="legal" and g.s.trust==0 and g.s.cart.returned
		3:
			g.setup(11)
			walk(46.87,38.47)
			walk(46.72,33.35)
			turn(46.4,38.5)
			while g.s.cart.t<36. and g.s.bag.owner!="thief":step()
			for k in range(333):
				var v=g.n.thief.pos
				if g.s.bag.status!="hand":break
				var d=distance(v)
				step({"point":d<2.19 and k%3==0,"yaw":direction(v)})
			note(["匪",g.n.thief.pos,"袋",g.s.bag.pos,g.s.bag.status])
			while g.s.bag.status=="air" and g.s.tick<690:step({})
			var pt=g.s.bag.pos
			if g.s.bag.status=="ground":
				if distance(pt)>1.45:walk(pt.x,-pt.z,1.,true,75)
				use("take")
			if g.bag_held():
				if g.focus.get("id","") in ["esc1","esc2"]:use()
				else:
					walk(52.,32.3)
					walk(53.,16.45)
					walk(82.,16.35)
					follow_box()
			stop_for(1850)
			return g.s.cash==36 and g.s.trust==1
		4:
			g.setup(0)
			stop_for(5410)
			return g.s.deals.size()==1 and g.s.cash==20
		5:
			g.setup(9)
			step({"evade":true})
			walk(139.,-6.8,.56,false)
			walk(142.,-8.4,.58,false)
			turn(145,-9)
			step({"pull":true})
			stop_for(37)
			note(["key",g.s.key])
			walk(139,-13.91)
			turn(139,-15)
			use("cell")
			walk(139,-17.1)
			turn(139,-18)
			use("npc_brother")
			walk(139,-16.27)
			step({"toss":true})
			stop_for(15)
			note(["down",g.s.brother,n_state("brother")])
			use("npc_brother")
			for tries in range(4):
				if g.p.load=="brother":break
				if g.p.hit>0. or g.p.stun>0.:stop_for(14)
				use("npc_brother")
			walk(139,2.3)
			use("rescue")
			return g.s.brother=="safe" and not g.s.gate_safe
		6:
			g.setup(14)
			step({"art4":true})
			step({"attack":true})
			stop_for(27)
			return g.s.ladder and g.s.fire==2
		7:
			g.setup(15)
			use("npc_doctor")
			choose("ford_porter")
			use("npc_doctor")
			choose("packet")
			walk(73.,95.)
			turn(73.6,95.)
			use("deliver_ford")
			stop_for(50)
			return g.s.ford==2 and g.s.packet=="sent" and g.s.grain=="sent"
		8:
			g.setup()
			walk(34.38,26.)
			walk(46.2,26.)
			walk(46.0,37.6)
			walk(52.6,42.)
			walk(53.89,45.)
			walk(53.88,73.7)
			turn(54.7,74.)
			use("fish")
			for i in range(300):
				step({})
				if g.s.bite>0.:break
			use("reel")
			return g.s.fish==1
		9:
			g.setup(10)
			walk(26.43,32.91)
			turn(25.35,33.6)
			use("npc_master")
			choose("learn_trial")
			walk(26,25)
			walk(4.4,25.)
			walk(4.4,17.35)
			walk(8.28,17.36)
			walk(8.21,19.42)
			stop_for(13)
			for k in range(100):step({"run":true,"axis":Vector2(0.,1.),"yaw":PI*.5,"jump":k==18 or k==56})
			return g.s.mastered
		10:
			g.setup(8)
			for j2 in range(1900):
				var closest=1000.
				var who=""
				for k in range(4):
					var a=g.n["gang"+str(k)]
					if a.hp>0. and a.active and distance(a.pos)<closest:who=a.id;closest=distance(a.pos)
				if who=="":break
				var angle=direction(g.n[who].pos)
				var advance=Vector2(0,1.) if closest>1.63 else Vector2.ZERO
				var guard=false
				for k in range(4):
					var a=g.n["gang"+str(k)]
					if a.attacking and not a.struck and a.wind-a.atk_t<.14 and distance(a.pos)<2.46:
						guard=true
						angle=direction(a.pos)
						break
				step({"yaw":angle,"axis":advance,"art3":j2==0,"attack":closest<2.5 and not guard and j2%20<3,"point":not guard and closest<1.8 and j2%168==0,"guard":guard})
				if j2%115==0:note(["melee",pos(),g.p.hp,g.n.gang0.hp,g.n.gang1.hp,g.n.gang2.hp,g.n.gang3.hp,who,g.p.atk])
				if g.s.complete:break
			return g.s.complete
		11:
			g.setup(10)
			walk(24.86,31.11)
			turn(25,32.63)
			use("dice")
			choose("roll0")
			var rolled=g.s.dice.size()==4
			g.life.close()
			walk(29.96,32.25)
			turn(30,33.42)
			use("board")
			if g.dialog.get("kind","")!="board":return false
			for move in [0,8,6,2,5,1,3,7]:
				if g.dialog.kind=="board":g.life.play_square(move)
			return rolled and g.dialog.kind=="board_done"
		12:
			g.setup(3)
			for k in range(356):
				var jump=k==14 or (g.p.vel.y<0. and pos().y<.3 and g.p.water_lock<=0. and g.p.skips<4)
				step({"yaw":.719 if k<55 else 0.,"run":true,"jump":jump,"axis":Vector2(0.,1.)})
			note(["taps",g.s.stats.step,g.p.energy])
			return g.s.stats.step==4
	return false
func n_state(id):return [g.n[id].pos,g.n[id].hp]
