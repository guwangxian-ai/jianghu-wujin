extends SceneTree
## Deterministic H encounter routes. Every winning step is a controller input into Sim.step().
const Sim=preload("res://core/game.gd")
const Store=preload("res://core/record.gd")
var g
var book
var frames=[]
var results=[]
var out=""
var fail=0
var trace=false
var forward=Vector2(0.,1.)
var route=""
var method=0
var street_log=[]
var last_witness=60.
var entered=false
var max_attackers=0
func check(ok,label,detail=null):
	results.append([label,ok,str(detail) if detail!=null else ""])
	if not ok:fail+=1
	print("PASS " if ok else "FAIL ",label," ",detail if detail!=null else "")
func save(name,data):
	if out.is_empty():return
	var f=FileAccess.open(out+"/"+name+".json",FileAccess.WRITE)
	if f==null:
		fail+=1
		return
	f.store_string(JSON.stringify(data,"",true,true))
	f.close()
func _init():
	for arg in OS.get_cmdline_user_args():
		if arg=="--trace":trace=true
		if arg.begins_with("--out="):out=arg.substr(6)
		if arg.begins_with("--route="):route=arg.substr(8)
	if out!="":
		for sub in ["回放","日志"]:DirAccess.make_dir_recursive_absolute(out+"/"+sub)
	g=Sim.new()
	book=Store.new("user://test_approach/")
	if route in ["","drill"]:drills()
	for scene in [21,18,19,20]:
		for school in [0,1,2]:
			if route in ["",str(scene),str(scene)+"_"+str(school)]:run_route(scene,school)
			if scene==21 and route in ["","pair","pair_"+str(school)]:run_route(scene,school,5)
	if route in ["","special"]:conditions()
	if route in ["","early"]:early_roof()
	if route in ["","window"]:window_path()
	if route in ["","objects"]:
		furniture_input(2,30.22)
		furniture_input(4,31.62)
	if route in ["","cover"]:cover()
	if route in ["","rescue"]:abandon()
	if route in ["","restart"]:miss_roof()
	if route in ["","army"]:line_tests()
	if route=="replay":replay()
	if results.is_empty():check(false,"未知路线 "+route)
	if route=="":save("日志/遭遇场景",results)
	elif route=="replay":save("日志/遭遇重放",results)
	print("TOWN_H ",results.size()," failures ",fail)
	g.free()
	quit(1 if fail>0 else 0)
func start(scene,school=0,drill=0,full=false,seed_value=271207):
	frames=[]
	street_log=[]
	entered=false
	last_witness=60.
	max_attackers=0
	g.setup(scene,seed_value,school,full,drill)
func step(input):
	var raw=input.duplicate(true)
	if raw.has("axis"):raw.axis=[raw.axis.x,raw.axis.y]
	frames.append(raw)
	var battle=g.s.act==20
	if battle:last_witness=g.n.witness.hp
	g.step(input)
	max_attackers=maxi(max_attackers,g.people.active_attacks)
	if battle:
		var cross=g.p.pos.x>=171.5 and absf(g.p.pos.z+20.)<=4.4
		var first=cross and not entered
		if cross and not g.s.complete:entered=true
		if g.s.tick%30==0 or g.s.act==0 or g.n.witness.hp!=last_witness or first:
			street_log.append([frames.size(),g.s.tick,g.p.pos,g.p.hp,g.n.witness.pos,g.n.witness.hp,last_witness,g.s.breach,g.s.squads.duplicate(),g.s.remaining,g.s.complete])
	if trace and frames.size()%60==0:
		print("step ",frames.size()," ",g.s.tick," ",g.p.pos," hp ",g.p.hp," ",g.p.h_move,"   foe ",g.n.gang0.pos," ",g.n.gang0.hp,"  left ",g.s.remaining,"  witness ",g.n.witness.pos," ",g.n.witness.hp)
func drills():
	for i in [1,2,3,4,6,7]:
		start(21,0,i)
		for _f in range(78):
			step({"attack":_f==0})
		var kind={1:"直击",2:"被挡",3:"挥空",4:"被反制",6:"被挡",7:"挥空"}[i]
		var got=g.s.h_trace[0].result if g.s.h_trace else "none"
		check(got==kind and g.s.stats.attack==1 and g.p.rage==0.,"试剑 "+g.story.DRILLS[i],[got,g.s.h_trace[0].tick if g.s.h_trace else -1])
		save("回放/drill_"+str(i),frames)
		save("日志/drill_"+str(i),g.s.h_trace)
func ang(q):
	var diff=q-g.p.pos
	return atan2(diff.x,-diff.z)
func flat(q):return Vector3(q.x,0.,q.z)
func run_to(q,fast=true):
	return {"axis":forward,"yaw":ang(q),"run":fast}
func nearest(count=12):
	var choice=null
	var best=INF
	for i in range(count):
		var a=g.n["gang"+str(i)]
		if not g.story.standing(a):continue
		var score=g.p.pos.distance_to(a.pos)
		if not g.land.clear(g.p.pos+Vector3.UP,a.pos+Vector3.UP):score+=5.
		if a.attacking and not a.struck:score-=1.16
		if score<best:
			choice=a
			best=score
	return choice
func spar(a):
	if a==null:return {}
	var p=g.p
	var distance=p.pos.distance_to(a.pos)
	var data={"yaw":ang(a.pos)}
	if g.frame_pause>0.:return data
	if a.attacking and not a.struck and a.target=="hero" and a.wind-a.atk_t<=.07 and distance<3.2:
		data.guard=true
		return data
	if p.counter>0.:
		data.attack=true
		return data
	if p.atk!="":
		if p.h_kind=="hit" and p.chain<3 and g.s.tick-p.h_contact==4:
			data.attack=true
			if distance>1.79:data.axis=forward
		return data
	if a.attacking and not a.struck and a.target=="hero" and distance<3.25:
		if distance>1.78:data.axis=forward
		return data
	if distance>2.11:
		data.axis=forward
		data.run=distance>3.2
	elif a.guard:
		if (p.pos.z> -28. and a.pos.z> -28.) or g.s.scene==21:
			data.axis=Vector2(1.,0.)
		elif distance>1.3:data.axis=forward
		else:data.axis=Vector2(1.,0.)
		if g.s.tick%12==0:data.attack=true
	elif distance>1.43:
		data.axis=forward
		data.attack=true
	elif p.stun<=0.:
		data.attack=true
	return data
func hall():
	for i in range(3600):
		if g.s.act==0:break
		var a=nearest()
		var move=spar(a)
		if g.s.scene==18 and g.p.school_h==1 and a!=null:
			if g.frame_pause<=0. and g.p.atk=="" and g.p.rage>=100. and g.p.stun<=0.:
				move={"yaw":ang(a.pos),"rage":true}
			elif g.frame_pause<=0. and (g.p.h_move=="P13" and g.p.h_frame==19 or g.p.h_move=="P14" and g.p.h_kind=="hit" and g.s.tick-g.p.h_contact==4):move={"yaw":ang(a.pos),"attack":true}
		step(move)
	if trace:print("last ",g.s.h_trace.slice(-6)," state ",g.n.gang0.pos," t ",g.n.gang0.intent)
func chase():
	var jumps=0
	var heading=false
	var aircut=false
	var street=method==1
	for i in range(1800):
		if g.s.act==0:break
		var a=g.n.gang0
		var p=g.p
		if (a.get("h_falling",false) and method!=2) or g.s.pursuit_street:street=true
		if street:
			if p.pos.y>1.25:step(run_to(Vector3(p.pos.x,0.,-40.65)))
			elif a.pos.y<1.25 and a.leap<=0.:step(spar(a))
			elif p.pos.x<47.33:step(run_to(Vector3(48.,0.,-40.6)))
			else:step({"yaw":ang(a.pos)})
			continue
		if p.pos.z<=-47.35:heading=true
		var jump=i==0
		if heading and jumps<2 and p.pos.x>24.+12.*jumps and p.ground:
			jump=true
			jumps+=1
		if (p.pos.x>40.8 or a.get("engaged",false)) and p.ground and absf(a.pos.y-p.pos.y)<1.65:
			step(spar(a))
		elif heading and p.pos.y<1.2 and p.ground:
			street=true
			step(run_to(Vector3(p.pos.x,0.,-40.6)))
		else:
			var data={"axis":forward,"yaw":PI*.5 if heading else 0.,"jump":jump,"run":true}
			if a.phase==2 and not p.ground and not aircut and p.pos.x>36.7:
				data.attack=true
				aircut=true
			step(data)
func block_bolt():
	for k in range(36):
		var tick=g.s.tick
		step({"yaw":PI*.5,"guard":tick>=18 and tick<29})
func wave():
	var cast=false
	for k in range(341):
		if g.s.act==0:break
		var a=g.p
		var data={"yaw":PI*.5}
		if g.frame_pause>0.:
			step(data)
			continue
		if not cast:
			if a.rage>=100. and a.atk=="" and a.stun<=0.:
				data.rage=true
				cast=true
			elif a.pos.x<138.76:
				data.axis=forward
				data.run=true
			else:
				var press=null
				for j in range(10):
					var b=g.n["troop"+str(j)]
					if not b.attacking or b.struck:continue
					if press==null or b.wind-b.atk_t<press.wind-press.atk_t:press=b
				if press!=null:
					data.yaw=ang(press.pos)
					data.guard=press.wind-press.atk_t<.071
				elif a.counter>0.:data.attack=true
				elif a.atk=="" and g.s.tick%11==0:data.attack=true
		elif a.h_move=="P13" and a.h_frame==18:
			data.attack=true
		elif a.h_move=="P14" and a.h_kind=="hit" and g.s.tick-a.h_contact==10 and g.frame_pause<=0.:
			data.attack=true
		elif a.atk=="":return
		step(data)
		if trace and k%32==0:print("wave ",a.rage," ",a.h_move," ",g.s.combat_log)
func army():
	var lane=-10.43 if g.p.school_h==0 else -30.
	if g.p.school_h==1:
		if not g.s.practice_full:block_bolt()
		wave()
		if method==0:lane=-20.
	elif g.p.school_h==2:
		for i in range(96):
			var data={"yaw":PI*.5,"axis":forward,"run":true,"jump":i==4,"evade":i==40,"attack":i==41}
			step(data)

	escort(lane)
func escort(lane):
	var wp=0
	var points=[Vector3(136.,0.,lane),Vector3(165.,0.,lane),Vector3(175.,0.,-20.)]
	if lane==-20.:wp=1
	for i in range(1300):
		if g.s.act==0:break
		var p=g.p
		var w=g.n.witness
		var pt=points[wp]
		if p.pos.distance_to(pt)<.81 and wp<2:wp+=1
		var data=run_to(pt) if p.pos.distance_to(pt)>.48 else {}
		if p.pos.distance_to(w.pos)>7.6 and wp<2:data={}
		if p.pos.distance_to(w.pos)>5.8 and wp==2 and p.pos.x<171.:data={}
		step(data)
func run_route(scene,school,drill=0):
	start(scene,school,drill)
	if scene in [18,21]:hall()
	elif scene==19:chase()
	else:army()
	var valid=book.valid(g.snapshot())
	var won=g.s.complete and not g.s.act_fail and g.s.act==0 and g.p.school_h==school and valid
	var base=("pair_" if drill==5 else "win_")+str(scene)+"_"+str(school)
	check(won,base,[frames.size(),g.p.pos,g.p.hp,g.s.remaining,valid,g.s.combat_log])
	if scene==18 and school==0:
		check(g.case_events.any(func(event):return event[1]=="求饶") and g.n.gang0.hp>0. and g.s.inn_ruin.is_empty() and g.n.inn.hp>0.,"堂主弃刀 · 无桌窗损坏",g.n.gang0.hp)
	if scene==20 and school==1:
		var events=g.case_events.filter(func(row):return row[1]=="阵线" or row[1]=="被截")
		check(events.any(func(row):return row[1]=="被截") and events.any(func(row):return row[2].begins_with("合 ")) and events.any(func(row):return row[2].begins_with("开 ")),"盾阵开合与谢六被截",events.size())
	if scene in [18,19,20] and school==0:
		check(won and not frames.any(func(raw):return raw.get("rage",false)),"剑法不用绝招通关 "+str(scene))
	if scene in [18,20]:
		check(max_attackers<=2,base+" 近身压力上限",max_attackers)
	if won:
		save("回放/"+base,frames)
		save("日志/"+base,[g.s.h_trace,g.case_events])
		if scene==20:
			save("日志/"+base+"_护送",street_log)
			check(entered and last_witness>0.,"仅主角过东门不会结算 · "+str(school),last_witness)
	elif trace:print(g.journal.slice(-6))
func conditions():
	for index in [18,19,20]:
		start(index)
		var spawn=g.p.pos
		for i in range(1950):
			if g.s.act==0:break
			step({"axis":forward,"run":true} if index==20 else {})
		check(g.s.act_fail and not g.s.complete,"失守 "+str(index),[g.s.tick,g.p.pos,g.p.hp,g.n.gang0.pos,g.n.witness.hp])
		save("回放/fail_"+str(index),frames)
		save("日志/fail_"+str(index),[g.s.h_trace,g.case_events])
		g.retry()
		check(g.s.act==index and not g.s.act_fail and not g.s.complete and g.p.hp==100. and g.p.pos==spawn and g.s.inn_ruin.is_empty() and g.s.tick==0 and (index!=19 or g.s.climate==6 and g.s.beat==0) and (index!=20 or g.s.arrows.size()==10 and g.s.squads.min()==100),"T 恢复 "+str(index))
	for number in range(271207,271212):
		start(20,1,0,true,number)
		for i in range(210):
			step({"rage":true} if i==0 else {"axis":forward,"run":true})
		check(not g.s.complete and g.p.pos.x<141. and g.s.combat_log.get("截箭",0)>0,"满怒只按 V 直冲 "+str(number),[g.p.pos,g.s.combat_log])
		save("回放/blocked_20_"+str(number),frames)
	start(20,1,0,true)
	wave()
	check(g.s.combat_log.get("截箭",0)>0 and g.s.squads.min()<100 and g.s.squads.max()==100 and not g.s.routed,"满怒送掌后的局部士气",[g.s.squads,g.s.combat_log])
	save("回放/full_20_1",frames)
	save("日志/full_20_1",[g.s.h_trace,g.case_events])
	start(20)
	step({"interact":true})
	var waiting=g.s.witness_wait
	step({})
	step({"interact":true})
	check(waiting and not g.s.witness_wait,"谢六 E 暂避与跟随",g.focus)
	start(19)
	method=1
	chase()
	method=0
	check(g.s.complete and g.s.stats.jump==0 and g.n.gang0.pos.y<1.1,"长街截击",[frames.size(),g.n.gang0.pos])
	save("回放/street_19_0",frames)
	save("日志/street_19_0",[g.s.h_trace,g.case_events])
	inn_checks()
func inn_checks():
	# Isolated collision probes. These are independent of the input-only win records.
	start(18)
	var a=g.n.gang10
	var high=g.at(24.61,30.3,1.974)
	for i in range(182):
		if not g.people.tactics.stair_route(a,g.at(28.,31.),g.DT):break
	check(a.pos.y<.01 and a.pos.x>24.2,"刀客下楼",a.pos)
	for i in range(182):
		if not g.people.tactics.stair_route(a,high,g.DT):break
	check(a.pos.y>1.9 and a.pos.z>=-32.62,"刀客上楼",a.pos)
	g.p.pos=g.at(24.55,35.33)
	for i in range(14):g.motion.integrate(Vector3.LEFT*4.8)
	for i in range(63):g.motion.integrate(Vector3.BACK*4.8)
	check(g.p.pos.y>1.94 and g.p.ground,"玩家登阁楼",g.p.pos)
	g.p.pos=g.at(24.8,29.78,1.974)
	g.p.face=Vector3.BACK
	var blocked=not g.land.fits(g.at(24.8,28.37,1.974))
	step({"interact":true})
	for i in range(55):step({})
	check(blocked and g.s.inn_ruin.has(10) and g.p.pos.y<.1 and g.p.pos.z> -28.22,"E 破窗跃下",[g.p.pos,g.s.inn_ruin])
	g.retry()
	check(g.land.named.inn_frag10.on and g.s.inn_ruin.is_empty(),"T 恢复窗扇")
	g.p.pos=g.at(26.24,30.12)
	g.p.face=Vector3.LEFT
	step({"interact":true})
	step({})
	var snap=g.snapshot()
	var target=g.land.named.inn_frag2.pos
	var valid=book.valid(snap)
	for i in range(17):step({})
	g.restore(snap)
	check(valid and g.s.inn_shift.has(2) and target.is_equal_approx(g.land.named.inn_frag2.pos),"E 推桌与滑动中读档",[g.s.inn_shift,g.focus])
func early_roof():
	start(19)
	method=2
	chase()
	method=0
	check(g.s.complete and g.s.pursuit_street and g.s.h_trace[0].point.y>3.5,"屋脊反击后双方落街",[frames.size(),g.n.gang0.pos])
	save("回放/drop_19_0",frames)
	save("日志/drop_19_0",[g.s.h_trace,g.case_events])
	second_eave(1,"early_19_1",34.5)
	second_eave(0,"roof_19_0",34.5)
func second_eave(school,name,approach):
	start(19,school)
	var rising=false
	var first=-1
	for i in range(940):
		if g.s.act==0:break
		var p=g.p
		var a=g.n.gang0
		if p.pos.x<approach and not rising:step(run_to(Vector3(36.,0.,-40.1)))
		elif not rising and flat(p.vel).length()>.2:step({"yaw":0.})
		elif not rising:
			step({"axis":forward,"run":true,"jump":true,"yaw":0.})
			rising=true
		elif p.pos.y<3.6 or p.pos.z>-47.:step({"axis":forward,"run":true,"yaw":0.})
		elif a.leap>0.:step({"yaw":ang(a.pos)})
		elif a.pos.x<28.:step({"yaw":ang(a.pos)})
		else:step(spar(a))
		if a.get("engaged",false) and first==-1:first=g.s.beat
	check(g.s.complete and first==1 and g.n.gang0.pos.y>4.,"第二檐提前拦截 · "+str(school),[frames.size(),first,g.p.pos,g.n.gang0.pos,g.s.stats])
	save("回放/"+name,frames)
	save("日志/"+name,[g.s.h_trace,g.case_events])
func window_path():
	start(18,2)
	var wp=0
	var points=[g.at(26.37,30.58),g.at(26.35,34.37),g.at(25.24,35.37),g.at(23.52,35.37),g.at(23.52,32.44),g.at(24.78,30.53),g.at(24.8,28.87)]
	for i in range(430):
		if g.s.act==0:break
		if g.s.inn_ruin.has(10):
			if g.p.ground and g.p.pos.y<1.:break
			step(run_to(g.at(24.8,25.18)))
			continue
		var point=points[wp]
		var data=run_to(point,wp<2)
		if flat(g.p.pos-point).length()<(.51 if wp<2 else .16) and wp<points.size()-1:
			wp+=1
			if trace:print("wp ",wp," ",i," ",g.p.pos)
		if g.focus.get("id","")=="enc_10" and g.p.pos.z> -29.65:data.interact=true
		if wp==4 and g.p.pos.z> -34.:data.run=true
		step(data)
		if trace and i%12==0:print("pt ",wp," ",i," ",g.p.pos," ",g.p.stun," ",g.focus)
	check(g.s.inn_ruin.has(10) and g.p.ground and g.p.pos.y<.5 and g.p.pos.z> -28.2,"实战登楼与撞窗",[frames.size(),g.p.pos,wp,g.p.hp])
	save("回放/window_18_2",frames)
	save("日志/window_18_2",[g.s.h_trace,g.case_events])
func cover():
	start(20,1)
	step({"interact":true})
	block_bolt()
	wave()
	var wait_at=g.n.witness.pos
	var turned=g.s.witness_wait and g.p.pos.x>138.
	for i in range(260):
		if g.s.act==0 or not g.s.witness_wait:break
		var data=run_to(g.n.witness.pos)
		if g.focus.get("id","")=="enc_wait":data.interact=true
		step(data)
	var back=g.p.pos
	escort(-10.43)
	check(turned and back.distance_to(wait_at)<4.3 and g.s.complete and g.n.witness.hp>0. and not g.s.witness_wait,"暂避、挡箭、反掌、回援与护送",[frames.size(),g.p.pos,g.p.hp,g.n.witness.pos,g.n.witness.hp,wait_at,back,g.s.combat_log])
	save("回放/cover_20_1",frames)
	save("日志/cover_20_1",[g.s.h_trace,g.case_events])
	save("日志/cover_20_1_护送",street_log)
func abandon():
	start(20,1)
	block_bolt()
	wave()
	var wait=false
	var min_hp=60.
	for i in range(1450):
		if g.s.act==0:break
		var w=g.n.witness
		var p=g.p
		min_hp=minf(min_hp,w.hp)
		var data=run_to(g.at(175.,20.))
		if not g.s.witness_wait:
			if p.pos.distance_to(w.pos)>2.8:data={}
			if w.pos.x>141. and g.focus.get("id","")=="enc_wait":data.interact=true
		else:
			wait=true
			if p.pos.z> -31.45:data=run_to(g.at(143.5,32.))
			else:data={"yaw":ang(w.pos),"guard":true}
		step(data)
	check(wait and g.s.act_fail and min_hp<=10. and not g.s.complete,"让谢六留在阵中导致失守",[frames.size(),g.p.pos,g.p.hp,min_hp,last_witness])
	save("回放/abandon_20_1",frames)
	save("日志/abandon_20_1",[g.s.h_trace,g.case_events])
	save("日志/abandon_20_1_护送",street_log)
func miss_roof():
	start(19)
	var missed=false
	var release=false
	var regained=false
	var heading=false
	for i in range(790):
		var p=g.p
		if g.s.act==0:break
		if not heading and p.pos.z<=-47.35:heading=true
		if heading and p.pos.x>25.8 and p.ground and p.pos.y<1.:missed=true
		if missed and p.pos.y>4.3 and p.ground:
			regained=true
			break
		if p.hang:release=true
		step({"axis":forward,"yaw":PI*.5 if heading else 0.,"evade":p.hang and not missed,"jump":i==0 or (missed and p.ground),"run":not release or missed})
	check(regained and g.s.combat_log.get("直上",0)>=2,"失足后再蹬墙登檐",[frames.size(),g.p.pos,g.s.combat_log])
	save("回放/reclimb_19_0",frames)
	save("日志/reclimb_19_0",[g.s.h_trace,g.case_events])
func line_tests():
	# Isolated tactical unit tests. No actor or state here is shared with player-input routes.
	start(20)
	var total=g.s.soldiers
	var arrows=g.s.arrows.size()
	var shot_blocked=not g.people.clean_shot(g.n.troop34,g.p.pos)
	check(total==100 and arrows==10 and shot_blocked,"百人十箭 · 避开友方盾牌")
	for k in range(7):g.n["troop"+str(k)].hp=0.
	g.people.tactics.army_morale()
	g.people.tactics.army_morale()
	check(g.s.squads[0]==30 and g.s.squads[1]==100 and g.s.squad_rout.is_empty(),"士气 30 未溃退 · 不重复扣减",g.s.squads)
	g.n.troop7.down=.5
	g.people.tactics.army_morale()
	check(g.s.squads[0]==26 and g.s.squads.slice(1).min()==100 and not g.s.routed and g.s.squad_rout.size()==1,"仅士气低于 30 的小队溃退",g.s.squads)
	g.n.troop7.hp=0.
	g.people.tactics.army_morale()
	check(g.s.squads[0]==20,"倒地转失能仅补差额",g.s.squads)
	start(20)
	g.s.flag=false
	g.people.tactics.army_morale()
	check(g.s.squads[9]==75 and g.s.squads[8]==92 and g.s.squads.slice(0,8).min()==100,"邻队目击倒旗",g.s.squads)
func replay():
	for scene in [18,19,20,21]:
		for school in [0,1,2]:
			replay_case("win_"+str(scene)+"_"+str(school),scene,school)
			if scene==21:replay_case("pair_21_"+str(school),scene,school,5)
		if scene!=21:replay_case("fail_"+str(scene),scene,0)
	for task in [["early_19_1",19,1],["roof_19_0",19,0],["street_19_0",19,0],["drop_19_0",19,0],["cover_20_1",20,1],["abandon_20_1",20,1]]:
		replay_case(task[0],task[1],task[2])
func replay_case(name,scene,school,drill=0):
	if out=="" or not FileAccess.file_exists(out+"/回放/"+name+".json"):
		check(false,"缺少原始输入 "+name)
		return
	var raw_steps=JSON.parse_string(FileAccess.get_file_as_string(out+"/回放/"+name+".json"))
	var expected=JSON.parse_string(FileAccess.get_file_as_string(out+"/日志/"+name+".json"))
	if not raw_steps is Array or not expected is Array:
		check(false,"无法解析 "+name)
		return
	start(scene,school,drill)
	var samples=0
	for data in raw_steps:
		if data.has("axis"):data.axis=Vector2(data.axis[0],data.axis[1])
		g.step(data)
		samples+=1
		if g.s.act==0:break
	var first=-1
	for i in range(g.s.h_trace.size()):
		var event=g.s.h_trace[i]
		if i>=expected[0].size() or event.tick!=expected[0][i].tick or event.id!=expected[0][i].id or event.result!=expected[0][i].result or event.move!=expected[0][i].move:
			first=event.tick
			break
	if first<0 and g.s.h_trace.size()!=expected[0].size():first=g.s.tick
	var loss=name.begins_with("fail_") or name.begins_with("abandon_")
	var identical=first<0 and g.s.act==0 and bool(g.s.act_fail)==loss and bool(g.s.complete)!=loss and samples==raw_steps.size()
	check(identical,"磁盘重放 "+name,{"输入":samples,"总数":raw_steps.size(),"模拟步":g.s.tick,"接触数":g.s.h_trace.size(),"首个判定分歧":first})
func furniture_input(number,north):
	start(18,1)
	var key="enc_"+str(number)
	var used=-1
	var prefix="table_18_1" if number==2 else "bench_18_1"
	for i in range(190):
		var data=run_to(g.at(25.4,north))
		if g.focus.get("id","")==key and used<0:
			used=i
			data.interact=true
		if used>=0 and i>used:
			if i>used+28:break
			data={}
		step(data)
		if trace and i%7==0:print(i," ",g.p.pos," ",g.focus)
	check(used>=0 and (g.s.inn_shift.has(number) or g.s.inn_ruin.has(number)),prefix,[used,g.p.pos,g.s.inn_shift,g.s.inn_ruin])
	save("回放/"+prefix,frames)
	save("日志/"+prefix,[g.s.h_trace,g.case_events])
