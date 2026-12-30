extends "res://tests/playthrough.gd"
## Three live paths from trial 07. Direction and actions use simulation input only.
## The strict path waits in the west alcove through the next watch rotation.
var heat=0
var minhp=100.
var alarm=0.
var switched=false
var through=false
var bolt=false
var clean_book=false
func step(input={}):
	super.step(input)
	heat=maxi(g.s.heat,heat)
	minhp=minf(g.p.hp,minhp)
	for a in [g.n.sentry1,g.n.sentry2,g.n.sentry3]:
		alarm=maxf(alarm,a.alert)
	if not through and pos().z > -99 and pos().z < -97 and absf(pos().x-156.)<1.48:
		through=true
		if g.s.shift_change:switched=true
func _init():
	out=ProjectSettings.globalize_path("res://../验收")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.substr(6)
		if arg=="--trace":trace=true
	g=Sim.new()
	root.add_child(g)
	for j in range(3):
		attempts=[]
		notes=[]
		heat=0
		minhp=100.
		alarm=0.
		switched=false
		through=false
		bolt=false
		clean_book=false
		g.setup(7)
		infiltrate(j)
		var ok=g.s.complete and g.s.proof and g.s.book and minhp==100. and heat==0 and g.s.warrant==0 and g.s.incident==0 and through and clean_book and ((bolt and not switched) if j==0 else (switched and not bolt))
		if j==2:ok=ok and alarm==0.
		var line={"route":["飞石开栓","换岗后门","避至二次换岗"][j],"pass":bool(ok),"tick":g.s.tick,"min_hp":minhp,"peak_heat":heat,"peak_alert":alarm,"charges":g.s.charges,
			"incident":g.s.incident,"warrant":g.s.warrant,"entered_back":through,"shift":switched,"bolt":bolt,"hidden_at_book":clean_book,"proof":g.s.proof,"done":g.s.complete,
			"actions":attempts,"notes":notes,"events":g.journal.slice(-10)}
		rows.append(line)
		if not ok:fails+=1
		print("PASS " if ok else "FAIL ",j," ",line.route," ",g.s.tick,"  ",pos()," ",attempts)
		if not ok or trace:print(JSON.stringify(line))
	var f=FileAccess.open(out+"/日志/潜入行宫.json",FileAccess.WRITE)
	if f:f.store_string(JSON.stringify({"build":g.BUILD,"seed":271207,"results":rows,"failures":fails},"\t"));f.close()
	print("INFILTRATION  ",rows.size()-fails," / ",rows.size())
	g.free()
	quit(1 if fails>0 else 0)
func sneak():
	if not g.p.stealth:step({"evade":true});step()
func infiltrate(j):
	walk(176,53)
	walk(176,103)
	walk(156,103)
	if j==0:
		stop_for(1300)
		turn(156,99)
		step({"attack":true})
		stop_for(36)
		bolt=g.s.backdoor
	else:
		for i in range(2160):
			if g.s.shift_change:break
			step()
	if j==2:stop_for(336)
	sneak()
	walk(156,96.3,.38,j!=2)
	walk(140.6,96.2,.38,true)
	walk(140.6,82.1,.38,true)
	if j==2:sneak()
	walk(151,82.1,.38,true)
	walk(151,88.8,.38,true)
	sneak()
	turn(151,90)
	clean_book=not g.law.guard_sight()
	use("book")
	if j==2:
		walk(143.65,85.75,.38,true)
		for i in range(5000):
			if g.s.tick>=8090:break
			step()
		walk(151,85.6,.35,true)
	var wing=140.6 if j==2 else 161.38
	walk(151,82.1,.38,true)
	walk(wing,82.1,.38,true)
	walk(wing,96.2,.38,true)
	walk(156,95.56,.38,true)
	if not g.s.backdoor:
		turn(156,99)
		step({"attack":true})
		stop_for(20)
	walk(156,102.6,.38,true)
	walk(176,102.5)
	walk(176,55)
	walk(126,55)
	walk(126,20)
	walk(129.2,19)
	turn(130,19)
	use("npc_witness")
	choose("proof")
