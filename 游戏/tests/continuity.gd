extends SceneTree
## Run an uninterrupted city day offscreen. Discard the renderer and never touch a player's user:// save.
const Game=preload("res://core/game.gd")
const Store=preload("res://core/record.gd")
func _init():
	var out=ProjectSettings.globalize_path("res://../验收")
	var length=52
	var tag="跨日运行"
	for opt in OS.get_cmdline_user_args():
		if opt.begins_with("--out="):out=opt.substr(6)
		if opt.begins_with("--minutes="):length=clampi(int(opt.substr(10)),1,180)
		if opt.begins_with("--label="):tag=opt.substr(8)
	var start=Time.get_ticks_msec()
	var g=Game.new()
	root.add_child(g)
	g.setup(0)
	var records=Store.new(out+"/运行测试/跨日")
	var results={"build":g.BUILD,"seed":g.s.seed,"steps":length*3600,"rounds":[],"minutes":[],"saves":0,"errors":[]}
	var previous=0
	var receipt=0
	var lasted=0
	var seen=[]
	for step in range(length*3600):
		g.step({})
		if g.s.journey!=previous:
			if previous>0 and not g.s.deals.has(previous):results.errors.append("新车抢在上一张收据前")
			previous=g.s.journey
			lasted=0
		lasted+=1
		if g.s.deals.size()!=receipt:
			receipt=g.s.deals.size()
			var d=g.s.deals.values()[-1]
			var row=[g.s.journey,g.s.cart.route,g.s.cart.rev,d.title,g.s.tick,roundi(lasted/60.),g.s.day]
			results.rounds.append(row)
			if receipt!=previous:results.errors.append("案号不连续")
			print("RECEIPT ",row)
		if lasted==60*220 and g.s.bag.status!="done":
			var issue=["案子停滞",g.s.tick,previous,g.s.bag,g.s.cart.pos,g.n.esc1.pos,g.n.thief.pos,g.n.thief.intent,g.s.flood]
			print("FAIL ",issue)
			results.errors.append(issue)
		if step%3600==3599:
			var row=[1+int(step/3600.),g.s.day,g.sky.clock_string(),Game.Routes.WEATHER[g.s.climate],g.s.cash,g.s.journey,g.s.bag.status,g.s.bag.owner,roundi(Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.)]
			results.minutes.append(row)
			if not g.s.climate in seen:seen.append(g.s.climate)
			if g.s.cash!=20 or not g.p.pos.is_finite() or not g.s.bag.pos.is_finite() or not g.dialog.is_empty() or not records.valid(g.snapshot()):results.errors.append(["状态异常",row])
			if g.s.journey>g.s.deals.size()+1:results.errors.append("未结案号过多")
			if step%18000==3599:
				if not records.save(g):results.errors.append("保存失败 "+records.error)
				else:
					var data=records.load_game()
					if data.is_empty() or data.s.tick!=g.s.tick or data.s.bag.v!=g.s.bag.v:results.errors.append("读档不连续 "+records.error)
					else:
						g.restore(data)
						results.saves+=1
				print("MINUTE ",row)
	if length>=48 and (g.s.day<2 or receipt<15 or seen.size()<2):results.errors.append("日历或结案数量不足")
	results["elapsed_ms"]=Time.get_ticks_msec()-start
	results["climates"]=seen
	results["clock"]=g.sky.clock_string()
	results["days"]=g.s.day
	results["supply"]=g.s.supply
	results["nav"]=g.land.nav_calls
	var f=FileAccess.open(out+"/日志/"+tag+".json",FileAccess.WRITE)
	if f:f.store_string(JSON.stringify(results,"\t"));f.close()
	else:results.errors.append("记录输出失败")
	print("CONTINUITY ",length," min, day ",g.s.day," journeys finished ",receipt," saves ",results.saves," errors ",results.errors.size()," elapsed ",results.elapsed_ms)
	g.free()
	quit(0 if results.errors.is_empty() else 1)
