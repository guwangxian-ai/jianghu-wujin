extends "res://tests/legacy_h.gd"
## H version isolation, free-roam compatibility, failure recovery and recorded inputs.
const Store=preload("res://core/record.gd")
const Keys=preload("res://core/keys.gd")
var rec
var test_count=0
func check(ok,label,detail=""):
	test_count+=1
	if not ok:fails+=1
	print("PASS " if ok else "FAIL ",label," ",detail)
	rows.append([label,ok,str(detail)])
func _init():
	out=ProjectSettings.globalize_path("res://../验收/H版")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.substr(6)
		if arg=="--short":trace=true
	rec=Store.new(out+"/运行测试/兼容-"+str(OS.get_process_id()))
	g=Sim.new()
	root.add_child(g)
	for school in range(3):
		var wrong=[]
		for i in range(22):
			g.setup(i,271207,school)
			if not rec.valid(g.snapshot()) or g.p.school_h!=school:wrong.append(i)
		check(wrong.is_empty(),"全场景存档 "+Sim.H_NAMES[school],wrong)
		schools(school)
		routes(school)
	commands()
	files()
	justice()
	if not trace:recordings()
	var f=FileAccess.open(out+"/日志/H兼容.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(rows,"\t"))
	f.close()
	print("COMPAT ",test_count," failures ",fails)
	g.free()
	quit(1 if fails>0 else 0)
func schools(school):
	g.setup(0,271207,school)
	var other=(school+1)%3
	g.p.hp=73.
	g.p.rage=71.
	var start=g.p.pos
	var key=Sim.H_NAMES[school]
	check(g.at_school() and g.change_school(other) and g.p.hp==73. and g.p.rage==0. and g.p.pos==start,"客栈改修 "+key)
	g.p.pos=at(20,60)
	check(g.change_school(school) and g.p.school_h==school,"武馆改修 "+key)
	var cases=[]
	for x in [[g.p,"ground",false],[g.p,"ride",true],[g.s,"heat",2],[g.p,"load","brother"],[g.p,"down",.5],[g.p,"stun",.5],[g.s,"fire",1],[g.p,"pos",at(47,120)]]:
		var v=x[0][x[1]]
		x[0][x[1]]=x[2]
		if g.change_school(other):cases.append(x[1])
		x[0][x[1]]=v
	check(cases.is_empty(),"负重追捕等八项锁派 "+key,cases)
	g.setup(21,271207,school)
	var k=Keys.new()
	for n in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_X,KEY_Y,KEY_B,KEY_Z]:
		key_event(k,n,true)
		key_event(k,n,false)
	step(k.poll(0.,0.))
	check(not g.change_school(other) and g.p.school_h==school and g.p.flight==school+1 and g.p.skill==3-school and g.s.stats.attack==0,"战中锁派 "+key)
	g.retry()
	check(g.s.tick==0 and g.p.school_h==school and g.p.rage==0.,"重试保留主修 "+key)
func routes(school):
	for branch in [0,1]:
		g.setup(14,271207,school)
		var v=direction(g.s.fire_pos)
		step({"pull":true,"yaw":v+PI})
		check(g.s.rope and not g.s.ladder and g.s.fire_vel==0.,"打偏不放梯 %d.%d"%[school,branch])
		step({"yaw":v})
		if branch==0:play(14)
		else:
			step({"pull":true})
			run_steps(6)
		check(g.s.complete and g.s.ladder==(branch==1) and not g.s.rope and rec.valid(g.snapshot()),"渡口获救 %d.%d"%[school,branch],g.s.fire)
	g.setup(9,271207,school)
	g.p.pos=at(139,-9)
	step({"yaw":direction(g.story.KEY),"pull":true})
	check(g.s.key,"取铁匙 "+str(school))
	g.setup(7,271207,school)
	g.p.pos=at(156,100.5)
	step({"yaw":direction(g.story.LATCH),"interact":true})
	check(g.s.backdoor,"近身卸门栓 "+str(school),g.focus.get("id"))
	g.setup(7,271207,school)
	g.p.pos=at(156,103)
	step({"yaw":direction(g.story.LATCH),"pull":true})
	check(g.s.backdoor,"远处开栓 "+str(school))
	g.setup(7,271207,school)
	var ok=false
	for l in g.land.lanterns:
		if l[1]=="":continue
		for vec in [Vector3.LEFT,Vector3.RIGHT,Vector3.BACK,Vector3.FORWARD]:
			g.p.pos=Vector3(l[0].x,0.,l[0].z)+vec*4.
			step({"yaw":direction(l[0]),"pull":true})
			if g.s.disabled_lamps.size()>0:
				ok=true
				break
			step()
		if ok:break
	check(ok,"投石灭灯 "+str(school))
	g.setup(12,271207,school)
	run_steps(15,{"toss":true})
	step({"toss":true,"guard":true})
	step()
	check(g.bag_held() and g.p.aim==0. and not g.p.block and g.p.counter==0.,"右键取消抛袋 "+str(school))
	for action in ["attack","evade","point","rage"]:
		g.setup(4,271207,school)
		g.s.duel=true
		g.s.duel_round=2
		g.s.clash_ready=true
		g.n.blade.pos=g.p.pos+g.forward()*1.54
		g.p.rage=60. if action=="rage" else 0.
		run_steps(11)
		var bound=g.s.clash>0.
		var cmd={"guard":action=="rage"}
		cmd[action]=true
		step(cmd)
		check(bound and g.s.clash<=0. and (action!="rage" or g.p.rage==0.),"相持 "+str(school)+" "+action,[g.s.clash,g.p.rage])
func key_event(keys,code,down):
	var ev=InputEventKey.new()
	ev.keycode=code
	ev.pressed=down
	keys.feed(ev)
func commands():
	var k=Keys.new()
	k.assign("attack",KEY_U)
	g.setup(21,271207,0,false,1)
	for pair in [[KEY_W,true],[KEY_W,false],[KEY_W,true],[KEY_U,true],[KEY_U,false]]:
		key_event(k,pair[0],pair[1])
	var raw=k.poll(0.,.2)
	step(raw)
	check(g.p.h_move=="S5" and raw.events.size()==5,"改键和同帧前前攻",g.p.h_move)
	k.clear()
	g.reset_input()
	check(k.poll(0.,.2).events.is_empty() and not g.p.h_hold and g.p.h_dirs.is_empty(),"失焦清理")
	g.setup(21,271207,0,false,1)
	step({"attack":true})
	run_steps(6)
	key_event(k,KEY_U,true)
	key_event(k,KEY_U,false)
	step(k.poll(0.,.2))
	run_steps(24)
	check(g.s.stats.attack==2,"停顿期间只发一次续招",g.s.combat_log)
func files():
	g.setup()
	check(rec.save(g),"自由档写入")
	for scene in [21,20,19,12]:
		g.setup(scene,271207,1 if scene==20 else 0,scene==20,1 if scene==21 else 0)
		match scene:
			21:
				step({"attack":true})
				run_steps(6)
			20:
				step({"rage":true})
				run_steps(15)
				step({"attack":true})
				run_steps(8)
			19:
				for j in range(58):step({"jump":j==12,"axis":Vector2.DOWN,"run":true})
			12:
				run_steps(41,{"toss":true})
				step()
		var stage=[g.s.tick,g.p.h_move,g.p.wall,g.s.bag.status,g.frame_pause]
		if not rec.save(g):
			check(false,"写入战中档 "+str(scene),stage)
			continue
		var save=rec.load_game(1)
		run_steps(30)
		var result=signature()
		g.restore(save)
		var reset=g.sounds.is_empty() and g.effects.is_empty()
		run_steps(30)
		check(reset and result==signature(),"读档续跑 "+str(scene),stage)
	check(rec.load_game(0).get("s",{}).get("scene")==0,"自由档未覆盖")
	for fault in ["version","school","move","lock","pos","seed","act","rage","omit"]:
		var d=g.snapshot()
		match fault:
			"version":d.version=2
			"school":d.p.school_h=7
			"move":d.p.h_move="L18"
			"lock":d.p.lock="invalid"
			"pos":d.p.pos=Vector3.INF
			"seed":d.s.seed="corrupt"
			"act":d.s.act=20
			"rage":d.p.rage=999.
			"omit":d.s.erase("scene")
		check(not rec.valid(d),"坏档拒绝 "+fault)
	g.setup(21)
	rec.save(g)
	g.setup(20)
	rec.save(g)
	var f=FileAccess.open(rec.folder+"practice.sav",FileAccess.WRITE)
	f.store_string("fault injection")
	f.close()
	var recovered=rec.load_game(1)
	check(not recovered.is_empty() and recovered.s.scene==21 and not rec.error.is_empty(),"损坏自动读备份",rec.error)
func signature():
	return [g.p.pos,g.p.hp,g.p.rage,g.p.h_move,g.p.h_frame,g.n.gang0.hp,g.s.bag.pos,g.s.bag.status,g.s.tick,g.s.h_trace,g.s.combat_log,g.s.squads,g.n.witness.hp]
func justice():
	g.setup()
	g.p.pos=at(100,90)
	for a in g.n.values():a.active=false
	g.law.incident("damage",g.p.pos,1,"lamp")
	run_steps(30)
	check(g.s.heat==0,"无人目击不直接指认")
func recordings():
	for scene in [18,19,20,21]:
		for school in range(3):
			var tag="win_%d_%d"%[scene,school]
			var file=out+"/回放/"+tag+".json"
			if not FileAccess.file_exists(file):
				check(false,"缺失输入 "+tag)
				continue
			var rows_in=JSON.parse_string(FileAccess.get_file_as_string(file))
			g.setup(scene,271207,school)
			var bad=[]
			var marker=int(rows_in.size()*.63)
			var resume={}
			var from_index=0
			for i in range(rows_in.size()):
				var raw=rows_in[i]
				if raw.has("axis"):raw.axis=Vector2(raw.axis[0],raw.axis[1])
				step(raw)
				if i%19==0 and not rec.valid(g.snapshot()) and bad.size()<3:bad.append([i,g.s.tick,g.p.h_move,g.p.h_frame])
				if i>=marker and resume.is_empty() and not g.p.h_hold and not g.p.charging and not raw.get("attack",false):
					resume=g.snapshot()
					from_index=i+1
			var result=signature()
			check(g.s.complete and bad.is_empty(),"定期验证 "+tag,bad)
			if not resume.is_empty():
				g.restore(resume)
				for j in range(from_index,rows_in.size()):step(rows_in[j])
				check(g.s.complete and result==signature(),"中途接续 "+tag,from_index)

