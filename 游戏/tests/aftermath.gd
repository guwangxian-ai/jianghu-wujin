extends "res://tests/town_routes.gd"
## Follow the consequences of a choice to another place without editing the game state.
## E actions, dialog choices, the actual map, time and normal load slots are the only transitions.
const STORIES=["看守带回、申诉再救","背人止血、放下和重进","雪中请援、信物换人、背回酒楼","错过末渡、药粮补送","顺水查账、当面对质","解救船工、隔岸免票","隔墙入车、取袋后跑去私卖","取袋后停留、镖师夺回送达","截匪得手、弃袋由镖师找回","截匪后亲手交还、读档到站"]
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
	rec=Records.new(out+"/运行测试/后续")
	for j in range(1,STORIES.size()+1):
		if not select.is_empty() and not j in select:continue
		notes=[];attempts=[];errors=[]
		g.setup([0,9,9,17,15,16,14,12,12,11,11][j])
		var ok=route(j)
		var valid=rec.valid(g.snapshot())
		if not valid:errors.append("存档结构无效")
		ok=ok and errors.is_empty()
		var line={"title":STORIES[j-1],"pass":bool(ok),"scene":g.s.scene,"tick":g.s.tick,"pos":str(pos()),"actions":attempts,"events":g.journal.slice(-22),"notes":notes,
			"achievements":g.s.achievements,"cash":g.s.cash,"heat":g.s.heat,"warrant":g.s.warrant,"arrests":g.s.arrests,"brother":g.s.brother,"errors":errors,"receipt":g.s.deals.get(1,{}),"gate_safe":g.s.gate_safe,"boat_rep":g.s.boat_rep,
			"late":g.s.late,"grain_late":g.s.grain_late,"grain":g.s.grain,"packet":g.s.packet,"snow_help":g.s.snow_help,"token":g.s.token,"fraud":g.s.fraud}
		rows.append(line)
		if not ok:fails+=1
		print("PASS " if ok else "FAIL ",j," ",line.title," ",pos()," ",attempts," ",errors)
		if not ok or trace:print("  ",notes.slice(-5),"  ",g.s.tick,"  ",g.s.brother,"  ",g.s.heat," ",g.focus.get("id","")," ",g.journal.slice(-5))
	if select.is_empty():
		var f=FileAccess.open(out+"/日志/选择后续.json",FileAccess.WRITE)
		if f:f.store_string(JSON.stringify({"build":g.BUILD,"seed":271207,"results":rows,"failures":fails},"\t"));f.close()
		else:fails+=1
	print("AFTERMATH  ",rows.size()-fails," / ",rows.size())
	g.free()
	quit(1 if fails else 0)
func roundtrip():
	var tick=g.s.tick
	if not rec.save(g):return false
	var data=rec.load_game(1)
	if data.is_empty():return false
	g.restore(data)
	attempts.append("F5 → F9")
	return tick==g.s.tick
func carry():
	walk(139,-17.1)
	turn(139,-18)
	for count in range(5):
		if g.p.load=="brother":return true
		if g.p.hit>0. or g.p.stun>0.:stop_for(16)
		use("npc_brother")
	return g.p.load=="brother"
func parley(code):
	walk(138.,-7.5)
	if g.s.key:
		for i in range(270):
			var officer=g.n.gaoler
			var look=direction(officer.pos)
			step({"yaw":look,"axis":Vector2(0.,1.) if distance(officer.pos)>1.44 else Vector2.ZERO})
			if g.use.prompt().get("id","")=="parley":break
	turn(g.n.gaoler.pos.x,-g.n.gaoler.pos.z)
	if not use("parley"):
		walk(139,-13.6)
		use("cell")
	if not choose(code):return false
	return g.s.gate_safe and carry()
func route(j):
	match j:
		1:
			step({"evade":true})
			walk(139.,-6.8,.56,false)
			walk(142.,-8.4,.58,false)
			turn(145,-9)
			step({"pull":true})
			stop_for(37)
			walk(139,-13.91)
			turn(139,-15)
			if not use("cell") or not carry() or g.s.gate_safe:return false
			walk(139,-11.8)
			step({"toss":true})
			stop_for(15)
			note(["放下",g.s.brother,g.n.brother.pos,g.n.gaoler2.pos,g.p.hp,g.s.heat])
			if g.s.brother!="ground":return false
			for k in range(2300):
				if g.s.brother=="cell" and g.s.heat==0:break
				step()
			note(["重新收押",g.s.brother,g.n.brother.pos,g.n.gaoler2.pos,g.p.hp,g.s.heat,g.s.arrests,pos()])
			if g.s.brother!="cell" or g.s.cell_open or g.s.complete or g.s.arrests!=1 or g.s.cash!=15 or not roundtrip():return false
			if not travel("jail") or not parley("legal_cell"):return false
			walk(139,2.3)
			use("rescue")
			return g.s.gate_safe and g.s.brother=="safe" and g.s.complete
		2:
			if not parley("legal_cell"):return false
			var before=g.s.companion_hp
			step({"point":true})
			note(["背人止血",before,g.s.companion_hp,g.p.qi])
			if g.s.companion_hp<=before or g.s.heal_time<11.9:return false
			step({"attack":true,"pull":true})
			if g.p.atk!="" or g.p.charging:return false
			walk(139,-8.25)
			step({"toss":true})
			stop_for(450)
			if g.s.brother!="ground" or map.travel(0) or not roundtrip():return false
			turn(g.n.brother.pos.x,-g.n.brother.pos.z)
			use("npc_brother")
			if g.p.load!="brother" or not roundtrip():return false
			walk(139,2.3)
			use("rescue")
			return g.s.brother=="safe" and g.s.complete
		3:
			if not talk("abbot","help_snow") or not g.s.snow_help or not roundtrip():return false
			if not travel("woods"):return false
			walk(106,118.47,.26)
			walk(114.,118.35,.28)
			if not talk("blade","token") or not g.s.token or g.s.duel:return false
			if not travel("jail") or not parley("legal_token") or g.s.token or g.s.help_cart:return false
			walk(139,1)
			walk(116,1)
			walk(67,1)
			walk(67,16)
			walk(52,16)
			walk(52,26)
			walk(28,26)
			walk(28,29)
			use("rescue")
			return g.s.brother=="safe" and g.s.first_rescue and g.s.gate_safe and g.s.heat==0
		4:
			stop_for(6640)
			if not g.s.late or not g.s.grain_late or g.s.complete or not roundtrip():return false
			turn(g.n.doctor.pos.x,-g.n.doctor.pos.z)
			step({"pull":true})
			stop_for(38)
			if not g.s.medicine or not talk("doctor","grain") or g.p.load!="grain":return false
			if map.travel(13) or not roundtrip():return false
			walk(47.,95.)
			walk(73.,95.)
			turn(73.6,95.)
			use("deliver_ford")
			return not g.s.medicine and g.s.grain=="sent" and g.s.packet=="sent" and g.s.complete and g.s.cash==32 and not g.s.late and not g.s.grain_late
		5:
			use("npc_inn")
			g.life.close()
			if not travel("cross") or not talk("ferryman","ask_fake"):return false
			if g.s.fraud_clue!=1 or not roundtrip() or not travel("harbor"):return false
			walk(44,95)
			walk(44,89.2)
			walk(46.8,89.5)
			if not talk("fake","find_fake"):return false
			return g.s.fraud==2 and not g.n.fake.active and g.s.wine_tab==0 and g.s.cash==20 and g.s.heat==0 and g.s.complete
		6:
			play(14)
			if g.s.life_saved!=1 or g.s.boat_rep<=0 or not travel("cross"):return false
			if not talk("ferryman","ferry_west"):return false
			stop_for(120)
			if not g.s.passage.on or not roundtrip():return false
			stop_for(360)
			return not g.s.passage.on and pos().x<56. and g.s.cash==20 and g.s.complete
		7,8:
			play(12)
			if not g.s.complete or g.s.bag.status!="truck" or not roundtrip():return false
			walk(54.45,38.22,.22)
			walk(54.38,35.9,.26)
			note(["起跳",pos(),g.s.truck.pos,g.s.bag.pos])
			for i in range(240):
				var mark=g.s.truck.pos+g.s.truck.dir*.76
				var d=distance(mark)
				var moving=Vector2(0,1) if d>.46 else Vector2.ZERO
				step({"yaw":direction(mark),"axis":moving,"run":d>2.2,"jump":i%66==0})
				if i%34==0:note(["追车",i,pos(),g.s.truck.pos,g.p.station,g.p.vel])
				if g.p.station=="truck" and distance(g.s.bag.pos)<1.14:break
			if not g.p.station=="truck" or g.s.truck.speed<=0. or not roundtrip():return false
			stop_for(14)
			turn(g.s.bag.pos.x,-g.s.bag.pos.z)
			note(["车上",pos(),g.s.truck.pos,g.s.bag.pos,g.p.station,g.s.truck.speed])
			if not use("take") or not g.bag_held() or g.s.truck.speed<.1:return false
			if j==8:
				var lost=false
				var recovered=false
				for i in range(6600):
					step()
					if g.s.bag.status=="air":lost=true
					if g.s.bag.owner in ["esc1","esc2"]:recovered=true
					if g.s.deals.has(1):break
				note(["车上失手",pos(),g.p.hp,lost,recovered,g.s.deals])
				return lost and recovered and g.s.deals.size()==1 and g.s.deals[1].result=="legal" and g.s.cash==20 and g.s.deals[1].title=="镖师夺回，货已送达"
			walk(53.,16.)
			walk(84.,16.)
			walk(88.,8.68)
			walk(94.,8.61)
			walk(94.,11.63)
			turn(94.,12.)
			if g.use.prompt().get("id","")=="bolt":use("bolt")
			use("sell")
			stop_for(60)
			return g.s.cash==44 and g.s.deals.size()==1 and g.s.deals[1].who=="hero" and g.s.bag.status=="done"
		9,10:
			walk(46.87,38.47)
			walk(46.72,33.35)
			turn(46.4,38.5)
			for wait in range(760):
				if g.s.cart.t>=36. or g.s.bag.owner=="thief":break
				step()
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
			if not g.bag_held() or not g.s.cart.thief_first:return false
			if j==10:
				for i in range(380):
					var target=g.n.esc1.pos if distance(g.n.esc1.pos)<distance(g.n.esc2.pos) else g.n.esc2.pos
					var action=g.use.prompt().get("id","")
					if action in ["esc1","esc2"]:
						use(action)
						break
					step({"axis":Vector2(0,1) if distance(target)>1.22 else Vector2.ZERO,"yaw":direction(target),"run":true})
				note(["主动交回",g.s.bag.owner,g.s.cart.hero_handoff,g.s.cash,g.s.deals,pos()])
				if not g.s.cart.hero_handoff or not g.s.deals.is_empty() or g.s.cash!=20 or not roundtrip():return false
				for i in range(7600):
					if g.s.deals.has(1):break
					step()
				note(["读档后",g.s.cash,g.s.deals,g.s.trust])
				return g.s.deals.size()==1 and g.s.deals[1].returned_by_hero and g.s.deals[1].amount==16 and g.s.cash==36 and g.s.trust==1
			step({"toss":true})
			step()
			var found=false
			for i in range(8500):
				step()
				if g.s.bag.owner in ["esc1","esc2"]:found=true
				if g.s.deals.has(1):break
			note(["弃袋",g.s.heat,found,g.s.cash,g.s.deals])
			return found and g.s.deals.has(1) and g.s.deals[1].result=="legal" and g.s.deals[1].title=="镖师自行寻回" and g.s.deals[1].amount==0 and g.s.trust==0
	return false
