extends "res://tests/town_routes.gd"
## Free-roam bystanders can leave the market. Fighting remains available by word or by hitting a gang member.
const NAMES=["旁观到散场","答应应战，倒地后回店","掌击后应战，重进不中断","离开冲突后重回说和","街斗试玩失手后复试","退回旧档字段再读"]
var attacks=0
var restores=0
var rescues=0
var fought=false
func step(input={}):
	var hp=g.p.hp
	super.step(input)
	if g.p.life>6.9 and g.p.hp>hp and g.p.hp==80.:rescues+=1
	if g.s.brawl_engaged:fought=true
	for i in range(4):
		if g.n["gang"+str(i)].attacking:attacks+=1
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
	rec=Records.new(out+"/运行测试/街斗")
	map=Guide.new(self)
	for i in range(1,NAMES.size()+1):
		if not select.is_empty() and not i in select:continue
		attacks=0;rescues=0;restores=0;fought=false;notes=[];attempts=[];errors=[]
		g.setup(8 if i==5 else 0)
		var ok=bool(stall(i)) and rec.valid(g.snapshot()) and errors.is_empty()
		var row={"id":i,"title":NAMES[i-1],"pass":ok,"updates":g.s.tick,"hp":g.p.hp,"cash":g.s.cash,"attacking":attacks,"fought":fought,"rescues":rescues,"restores":restores,"actions":attempts,"events":g.journal.slice(-20)}
		rows.append(row)
		if not ok:fails+=1
		print("PASS " if ok else "FAIL ",i," ",row.title,"  ",attempts," ",g.p.hp," ",rescues," ",attacks)
		if not ok or trace:print("  ",pos()," ",g.focus.get("id","")," ",g.s.time," ",g.s.brawl," ",g.s.brawl_engaged," ",errors," ",g.journal.slice(-7))
	if select.is_empty():
		var f=FileAccess.open(out+"/日志/街斗进退.json",FileAccess.WRITE)
		if f:f.store_string(JSON.stringify({"build":g.BUILD,"seed":g.s.seed,"results":rows,"failures":fails},"\t"));f.close()
		else:fails+=1
	print("STALL ",rows.size()-fails," / ",rows.size())
	g.free()
	quit(0 if fails==0 else 1)
func reload_progress():
	var joined=g.s.brawl_engaged
	if not rec.save(g):return false
	var snapshot=rec.load_game(0 if g.s.scene==0 else 1)
	if snapshot.is_empty():return false
	g.restore(snapshot)
	restores+=1
	return g.s.brawl_engaged==joined
func start_market():
	if not walk(27.82,40.25) or not walk(42.92,38.35):return false
	return talk("vendor","brawl") and g.s.brawl==1 and not g.s.brawl_engaged
func off_stage():
	for i in range(4):
		var a=g.n["gang"+str(i)]
		if a.active or a.attacking:return false
	return g.s.brawl==2 and not g.s.brawl_engaged and g.p.lock==""
func stall(i):
	if i!=5 and not start_market():return false
	if i==1:
		stop_for(510)
		if attacks or not g.calm() or not reload_progress():return false
		stop_for(5520)
		return off_stage() and not rescues and attacks==0 and not fought and not g.s.help_owner and g.s.cash==20 and g.p.hp==100.
	if i==5:
		stop_for(2250)
		if not off_stage() or rescues!=1 or not reload_progress() or g.s.complete:return false
		g.retry()
		if not g.s.brawl_engaged or g.s.brawl!=1:return false
		play(8)
		return g.s.complete and off_stage() and g.s.cash==17
	if i==6:
		var old=g.snapshot()
		old.s.erase("brawl_engaged")
		if not rec.valid(old) or old.s.brawl_engaged:return false
		g.setup(8)
		old=g.snapshot()
		old.s.erase("brawl_engaged")
		if not rec.valid(old) or not old.s.brawl_engaged:return false
		old.s.brawl_engaged="yes"
		return not rec.valid(old)
	if i==4:
		walk(28.,40.)
		walk(27.8,25.6)
		walk(1.7,24.)
		if not off_stage() or not walk(27.8,25.6) or not start_market():return false
	if not walk(38.48,39.5):return false
	turn(39.6,39.65)
	if i==4:
		return talk("gang0","peace") and off_stage() and g.s.help_owner and g.s.cash==17 and not rescues and not attacks
	if i==2:
		if not talk("gang0","defend_stall"):return false
	elif i==3:
		step({"art2":true})
		step({"attack":true})
		stop_for(32)
	if not g.s.brawl_engaged or g.calm() or not reload_progress():return false
	stop_for(2740)
	if not off_stage() or g.s.help_owner or not reload_progress():return false
	stop_for(1520)
	return g.calm() and g.p.hp==80. and rescues==1 and attacks>0 and fought and not g.s.help_owner and g.s.cash==20
