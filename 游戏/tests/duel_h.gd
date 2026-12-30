extends SceneTree
## H free duel. Each policy sees current state and produces only normal step inputs.
## Replay validates a recording from disk without running the policy again.
const Sim=preload("res://core/game.gd")
const SEED=271207
const F=Vector2(0.,1.)
const B=Vector2(0.,-1.)
const R=Vector2.RIGHT
const NAMES=["原地点攻","慢点试剑","见刀就防","迎刃反击","退步诱刀","退后不追","蓄力沉锋","未满先松","短打收尾","换末招","诱刀后追"]
var g=Sim.new()
var out=""
var replay=false
var followup=false
var errors=0
var mode=0
var start_charge=0
var records=[]
var checked=0
func _init():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.substr(6)
		if arg=="--replay":replay=true
		if arg=="--followup":followup=true
	if replay and out=="":
		print("Replay requires --out=<H acceptance folder>")
		g.free()
		quit(1)
		return
	if out!="" and not replay:
		DirAccess.make_dir_recursive_absolute(out+"/回放/十局")
	var cases=[10] if followup else range(10)
	for i in cases:
		mode=i
		var path=out+"/回放/十局/"+("05复盘.json" if followup else "%02d.json"%(mode+1))
		var run={}
		if not replay:
			run=play()
			if out!="":save_file(path,run)
			print_result(run)
		if out!="":verify_file(path)
	print("DUEL_H runs ",cases.size(),", verified ",checked,", errors ",errors)
	g.free()
	quit(1 if errors else 0)
func save_file(path,data):
	var file=FileAccess.open(path,FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data,"",true,true))
		file.close()
	else:errors+=1
func facing():
	var d=g.n.gang0.pos-g.p.pos
	return atan2(d.x,-d.z)
func policy():
	if g.frame_pause>0.:return {}
	var a=g.n.gang0
	var p=g.p
	var t=g.s.tick+1
	var d=p.pos.distance_to(a.pos)
	if mode in [0,1]:
		return {"attack":(t-1)%[12,31][mode]==0}
	var input={"yaw":facing()}
	var coming=a.attacking and not a.struck
	if mode in [2,3]:
		if p.counter>0.:
			input.attack=true
		elif coming:
			input.guard=mode==2 or a.wind-a.atk_t<=.07
		elif p.atk=="" and p.stun<=0. and d>1.57:input.axis=F
		return input
	if mode in [4,5,10]:
		if coming:
			if mode!=10 or d<2.58:
				input.axis=B
				if mode==10:input.run=true
		elif a.attacking and a.struck and p.atk=="" and p.stun<=0.:
			if mode!=5 and d>2.49:input.axis=F
			else:
				if mode!=5:input.axis=F
				input.attack=true
		elif p.atk=="" and p.stun<=0. and d>1.76:input.axis=F
		return input
	if mode in [6,7]:
		if p.atk=="" and p.stun<=0. and p.qi>=18.:
			if d>2.18:input.axis=F
			else:
				start_charge=t
				input.attack=true
		elif p.h_hold and t-start_charge<(18 if mode==6 else 15):
			input.attack=true
		return input
	# The two final runs share every decision until the first two attacks land.
	if coming and a.wind-a.atk_t<=.07 and d<3.2:
		input.guard=true
	elif p.counter>0.:
		input.attack=true
	elif p.atk!="":
		if p.h_kind=="hit" and p.chain<3 and g.s.tick-p.h_contact==4:
			input.attack=true
			if mode==9 and p.chain==2:input.axis=B
			elif d>1.79:input.axis=F
	elif coming and d<3.25:
		if d>1.78:input.axis=F
	elif d>2.11:
		input.axis=F
		input.run=d>3.2
	elif a.guard:
		input.axis=R
		input.attack=g.s.tick%12==0
	elif d>1.43:
		input.axis=F
		input.attack=true
	elif p.stun<=0.:input.attack=true
	return input
func snapshot():
	var a=g.n.gang0
	var p=g.p
	return {"hp":p.hp,"foe_hp":a.hp,"move":p.h_move,"frame":p.h_frame,"charge":p.charging,"block":p.block,
		"foe":a.attack if a.attacking else "","foe_feint":a.get("h_feint",false) and a.attacking,
		"range":p.pos.distance_to(a.pos),"player":[p.pos.x,p.pos.z],"enemy":[a.pos.x,a.pos.z]}
func feed(input):
	var pre=snapshot()
	var before=g.s.tick
	g.step(input)
	if g.s.tick==before:return
	for i in range(g.s.h_trace.size()-1,-1,-1):
		var e=g.s.h_trace[i]
		if e.tick!=g.s.tick:break
		var event=e.duplicate(true)
		event.point=[e.point.x,e.point.y,e.point.z]
		event.prior=pre
		event.after=snapshot()
		records.append(event)
func begin():
	g.setup(21,SEED,0,false,0)
	start_charge=0
	records=[]
func finish():
	var rescued=g.case_events.any(func(e):return e[1]=="救起")
	return {"ticks":g.s.tick,"win":g.s.complete,"loss":g.s.act_fail,"active":g.s.act,"rescued":rescued,
		"end":snapshot(),"rage":g.p.rage,"stats":g.s.combat_log.duplicate(true),"strikes":g.s.stats.attack}
func play():
	begin()
	var frames=[]
	for i in range(12600):
		if g.s.act==0:break
		var input=policy()
		var raw=input.duplicate()
		if raw.has("axis"):raw.axis=[raw.axis.x,raw.axis.y]
		frames.append(raw)
		feed(input)
	return {"name":NAMES[mode],"setup":[21,SEED,0,false,0],"frames":frames,"contacts":records,"result":finish(),
		"decisions":g.case_events.filter(func(e):return e[1] in ["见招","出招","敌手","失手","救起","达成"])}
func print_result(data):
	var f=data.result
	var row=[]
	for e in data.contacts:
		row.append("%d%s%s"%[e.tick,e.move,e.result])
	print("05复盘" if followup else str(mode+1)," ",data.name," ",f.win," ",f.ticks," hp ",f.end.hp," foe ",f.end.foe_hp," rescued ",f.rescued," contacts ",row.size()," ",row.slice(0,10)," ... ",row.slice(-4))
func verify_file(path):
	if not FileAccess.file_exists(path):
		errors+=1
		return
	var data=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not data.has_all(["frames","result","contacts","name","setup"]):
		errors+=1
		return
	begin()
	var samples=0
	var check_index=0
	var divergence=-1
	for input in data.frames:
		if input.has("axis"):input.axis=Vector2(input.axis[0],input.axis[1])
		samples+=1
		feed(input)
		while check_index<records.size():
			if check_index>=data.contacts.size():
				divergence=g.s.tick
				break
			var e=records[check_index]
			var origin=data.contacts[check_index]
			for key in ["tick","input","seq","move","id","result","hero_ready","foe_ready"]:
				if e[key]!=origin[key]:divergence=g.s.tick
			if e.after.hp!=origin.after.hp or e.after.foe_hp!=origin.after.foe_hp:divergence=g.s.tick
			check_index+=1
		if g.s.act==0 or divergence>=0:break
	var got=finish()
	var expected=data.result
	var same=divergence<0 and samples==data.frames.size() and records.size()==data.contacts.size()
	for key in ["ticks","win","loss","active","rescued","rage","strikes"]:
		if got[key]!=expected[key]:same=false
	if got.active!=0 or got.win==got.loss or got.rage!=0. or got.end.hp!=expected.end.hp or got.end.foe_hp!=expected.end.foe_hp:same=false
	if not same:
		errors+=1
		print("DIVERGED ",data.name," frame ",samples," tick ",g.s.tick," first contact ",divergence)
	else:
		checked+=1
		print("VERIFIED ",data.name," frames ",samples," contacts ",check_index)
