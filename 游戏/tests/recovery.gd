extends SceneTree
## A player has gone out of sight. Escorts must learn where the loose object is, then actually fetch it.
const Game=preload("res://core/game.gd")
const CASES=[
	["矮墙外",51,32.4,0.],["货车卸点",81,16,0.],["南仓后门",94,9,0.],["醉月楼顶",27,32.,10.],
	["醉月楼内",26.2,32.,0.],["北街屋脊",33,48,8.],["北院墙里",47,61,0.],["货栈边",74,48.3,10.],
	["渡船码头",47,96,.2],["牢外",139,1,0.],["校场",148,22,.2],["山路",111,154,0.],
	["官署前",151,53,0.],["城西入镇",1,42,0.],["西镖局",8,42,0.],["落霞崖",82.6,143.,15.],
	["檐下",43.3,54.9,.15],["药庐",30,100,0.],["果摊",40,36,3.],["钓台",53.,74.,.35],
	["东门外",180,20,0],["烟波门下",45,90,0.2],["燕行台下",10,83,0.2],
	["武馆后门",21,71,0.3],["北岸",47,150,0.2],["松林",32,129,0.8],
	["南码头",49,-18,0],["西郊",0,1,0],["北山门外",115,177,0],
	["县牢外墙南侧",139,-28.85,0],["行宫内",151,89,0.2],["主街屋顶",44.5,48,10],
	["北廊中段",59.9,58,5],["临川西口",-13,42,0],["栖云东郊",162,164,0],
	["荒丘东南角",180,-31,0],["牢墙顶",139,-27,4.0],["廊桥西",54.45,58,5.],
	["廊桥东",65.35,58,5.],["桥洞",47.65,89.97,.3],["宫墙北",164,104,.3],
	["竹谷",114,116,2.],["临川北角",-15,180,0],["西南城隅",-17,-30,0],
	["河心岛",60,117,1.0],["东渡台",73,95,.3],["东北城隅",181,180,0.0],
	["山道崖顶",103,148,10.],["南仓内",94,12,.2],["仁济堂",30,104,.1],
	["落霞石阶",117,141,3.0],["烟波门外",40,93,.2],["西石台",95,146,12.],
	["东石台",109,146,5.]]
var opts={}
var g
func _init():
	for opt in OS.get_cmdline_user_args():
		var pair=opt.trim_prefix("--").split("=",true,1)
		if pair.size()>1:opts[pair[0]]=pair[1]
	g=Game.new()
	root.add_child(g)
	var results=[]
	var bad=0
	var start=Time.get_ticks_msec()
	for i in range(CASES.size()):
		if "only" in opts and i not in Array(opts.only.split(",")).map(func(v):return int(v)):continue
		var q=CASES[i]
		var run=test_at(q,int(opts.get("seconds","450")))
		results.append(run)
		if not run.passed:bad+=1
		print("PASS " if run.passed else "FAIL ",i," ",q[0]," ",run.time,"s  ",run.event,"  ",run.trace)
	var label=opts.get("label","搜镖")
	var f=FileAccess.open(opts.get("out",ProjectSettings.globalize_path("res://../验收"))+"/日志/"+label+".json",FileAccess.WRITE)
	if f:f.store_string(JSON.stringify(results,"\t"));f.close()
	print("SEARCH  ",results.size()-bad," / ",results.size()," in ",Time.get_ticks_msec()-start," ms")
	g.free()
	quit(0 if bad==0 else 1)
func test_at(q,limit):
	g.setup(0)
	var pos=g.at(q[1],q[2],q[3])
	var ground=g.land.ground(pos,pos.y)
	pos.y=ground[0]+.125
	if not g.land.fits(pos-Vector3.UP*.12,.115,.24) or ground[1]=="water":
		return {"place":q[0],"time":0,"passed":false,"trace":[pos],"event":"非法落点"}
	g.cargo.switch_to("ground","",pos)
	g.s.cart.stolen=true
	g.s.cart.original=false
	g.s.cart.hero_first=true
	g.s.bag.safe=pos-Vector3.UP*.12
	for a in [g.n.esc1,g.n.esc2]:a.clue=g.at(52,39)
	# Exercise the search loop only. No help from a conveniently placed thief or spectator.
	g.n.thief.active=false
	for a in g.n.values():
		if a.role in ["soldier","brawler"]:a.active=false
	g.p.pos=g.at(100,-13)
	var seen={}
	var swimmer=false
	var leaps=0
	var pickup_tick=0
	var arrival=""
	for step in range(limit*60):
		g.step({})
		if g.s.bag.status=="hand" and pickup_tick==0:
			pickup_tick=g.s.tick
			arrival=g.s.bag.owner
		if arrival!="":
			var active=g.n[arrival]
			if active.has("swimming"):swimmer=true
			if active.leap>.669:leaps+=1
		if step%60==0 and arrival=="":
			for id in ["esc1","esc2"]:
				var a=g.n[id]
				if a.intent=="search":seen[id+"-"+str(a.way)]=1
		if opts.has("trace") and step%600==0:
			for a in [g.n.esc1,g.n.esc2]:print(g.s.tick," ",a.id," ",a.pos," ",a.clue," ",a.intent," ",a.way," ",a.clue_age," ",g.s.bag.status," ",g.s.bag.pos)
		if g.s.deals.has(1):break
	var ok=g.s.deals.has(1) and g.s.deals[1].amount==0 and g.s.deals[1].result=="legal"
	ok=ok and pickup_tick>0 and arrival==g.s.deals[1].who and g.s.deals.size()==1 and g.s.cash==20
	if q[0]=="河心岛":ok=ok and swimmer
	if q[0]=="北廊中段":ok=ok and leaps>=2
	var trace=[g.s.bag.owner,g.s.bag.pos,g.n.esc1.pos,g.n.esc1.way,g.n.esc2.pos,g.n.esc2.way] if not ok else [g.s.deals[1].who,pos]
	return {"place":q[0],"time":roundi(g.s.time),"passed":ok,"trace":trace,"event":g.s.bag.status,
		"tick":g.s.tick,"pickup_at":pickup_tick,"by":arrival,"swim":swimmer,"leaps":leaps,"search_marks":seen.size(),"cash":g.s.cash,"receipts":g.s.deals.size()}
