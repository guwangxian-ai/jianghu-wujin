extends SceneTree
## Headless fixed-input checks. Use --baseline with the unmodified F project.
## No player slots. --out=<folder> adds a JSON report to its 日志 directory.
const Game=preload("res://core/game.gd")
const FORWARD=Vector2(0.,1.)
var g
var rows=[]
var failures=[]
var baseline=false
func _init():
	var out=""
	for arg in OS.get_cmdline_user_args():
		if arg=="--baseline":baseline=true
		if arg.begins_with("--out="):out=arg.trim_prefix("--out=")
	g=Game.new()
	root.add_child(g)
	wall_angles()
	street()
	routes()
	if not baseline:
		controls()
		overhangs()
		footwork()
		fight()
		pursuit()
	if out!="":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out+"/日志"))
		var filename="轻功原版对照" if baseline else "轻功与飞檐"
		var file=FileAccess.open(out+"/日志/"+filename+".json",FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify({"build":g.BUILD,"seed":g.s.seed,"checks":rows,"failures":failures},"\t"))
			file.close()
		else:failures.append("无法写入测试报告")
	print("MOTION ",g.BUILD," ",rows.size()-failures.size(),"/",rows.size(),"  ",failures)
	g.free()
	quit(1 if failures else 0)
func check(ok,title,details):
	rows.append([title,bool(ok),str(details)])
	if not ok:failures.append(title)
	print("PASS " if ok else "FAIL ",title,"  ",details)
func run_input(yaw,jump=false):
	return {"axis":FORWARD,"run":true,"yaw":yaw,"jump":jump}
func advances(count,frame={}):
	for i in range(count):g.step(frame)
func place(q):
	g.p.pos=q
	g.motion.sample_floor()
func wall_angles():
	for angle in [0,15,30,40,44,45,46,50,60,70,78]:
		g.setup(1)
		var r=deg_to_rad(float(angle))
		place(Vector3(14.-5.*sin(r),0.,-20.25-5.*cos(r)))
		var peak=0.
		var stood=false
		for i in range(132):
			g.step(run_input(PI-r,i==16))
			peak=maxf(peak,g.p.pos.y)
			if g.p.ground and g.p.under==g.land.named.training.id:stood=true
		var ok=g.s.stats.wall==1 and not stood
		if angle<45:ok=(not stood and peak<1.5) if baseline else (stood and g.s.stats.wall==0)
		check(ok,"01 训练墙 %d°"%angle,[snappedf(peak,.001),stood,g.s.stats.wall])
func street():
	for jump_at in [0,8,12,16,20,24,28,32,36,63]:
		g.setup(8)
		var clear=true
		var roof=false
		var peak=0.
		var frames=0
		for i in range(160):
			var before=g.p.pos
			g.step(run_input(0.,i==jump_at))
			peak=maxf(peak,g.p.pos.y)
			if g.p.get("ascent",false):
				frames+=1
				if not g.land.fits(g.p.pos,.28,1.71) or g.p.pos.distance_to(before)>.26:clear=false
			if g.p.ground and g.p.surface=="roof":roof=true
		var ok=(not roof and peak<1.5) if baseline else (roof and clear and frames>24 and g.s.stats.jump==1)
		check(ok,"08 朝北第 %d 帧起跳"%jump_at,[snappedf(peak,.001),frames,roof,g.fail_reason])
func routes():
	g.setup(1)
	for i in range(125):g.step(run_input(1.57,i==25 or i==71))
	check(g.s.complete and g.s.stats.wall==1 and g.s.stats.kick==1,"01 原横跑反蹬路线",g.p.pos)
	g.setup(0)
	g.course.start()
	for i in range(389):
		g.step(run_input(PI*.5,i in [25,66,125,214]))
		if g.s.tour>=3:break
	check(g.s.tour==3 and g.s.run_pad==4,"燕行台三檐四跳",g.s.run_splits)
func attach():
	g.setup(8)
	for i in range(90):
		g.step(run_input(0.,i==12))
		if g.p.ascent:return
func controls():
	attach()
	advances(11)
	var image=g.snapshot()
	advances(50)
	var end=[g.p.pos,g.p.energy,g.s.combat_log.duplicate()]
	g.restore(image)
	advances(50)
	check(g.p.ground and g.p.surface=="roof" and end==[g.p.pos,g.p.energy,g.s.combat_log],"蹬墙中途松手、存读、翻檐一次",end)
	attach()
	advances(5)
	g.step({"jump":true})
	check(not g.p.ascent and g.p.wall<0 and g.p.vel.z>7. and g.p.vel.y>6.,"正面再跳反蹬",g.p.vel)
	attach()
	advances(5)
	g.step({"evade":true})
	check(not g.p.ascent and g.p.wall<0 and g.p.vel.y<0.,"C 松墙下落",g.p.vel)
	attach()
	var chaser=g.n.gang0
	chaser.pos=g.p.pos+Vector3.BACK*2.5
	chaser.pos.y=0.
	chaser.stun=2.
	chaser.guard=false
	var hp=chaser.hp
	g.step({"art3":true,"attack":true})
	g.step({})
	check(g.p.atk=="aircut" and g.p.wall<0 and g.p.wall_strike>0.,"蹬墙出剑",g.p.vel)
	advances(7)
	check(chaser.hp<hp and g.s.combat_log.get("蹬墙追击")==1,"正面蹬墙回剑实际命中身后追兵",[hp,chaser.hp])
	for mode in ["负重","无气","无冲刺","无起跳","内墙"]:
		g.setup(8)
		if mode=="负重":g.p.load="brother"
		if mode=="无气":g.p.energy=0.;g.p.stand=0.
		if mode=="内墙":place(g.at(31.,31.))
		for i in range(106):
			var frame=run_input(PI*.5 if mode=="内墙" else 0.,i==18 and mode!="无起跳")
			if mode=="无冲刺":frame.run=false
			g.step(frame)
		check(not g.s.combat_log.has("直上") and g.p.pos.y<2.,"限制 · "+mode,g.p.pos)
func overhangs():
	for facade in [
			["矮檐南",14.,6.,0.],["矮檐西",3.,13.6,PI*.5],
			["矮檐贴墙",14.,10.59,0.],["窄巷西",39.,48.,PI*.5],
			["窄巷东",39.,48.,-PI*.5],["北墙",21.,55.,PI],
			["酒楼薄墙",21.3,32.,PI*.5],["东仓高墙",100.,40.,PI]]:
		g.setup(1)
		place(g.at(facade[1],facade[2]))
		var valid=g.land.fits(g.p.pos,.28,1.71) and g.p.ground
		for i in range(145):
			g.step(run_input(facade[3],i==0))
			if g.p.ascent and not g.land.fits(g.p.pos,.28,1.71):valid=false
			if g.p.ground and g.p.surface=="roof":break
		check(valid and g.p.ground and g.p.surface=="roof" and g.s.combat_log.get("翻檐")==1,"正面越檐 · "+facade[0],[g.p.pos,g.fail_reason,g.s.combat_log])
func footwork():
	for flight in [1,2,3]:
		g.setup(8)
		g.p.flight=flight
		advances(16,run_input(0.,true))
		g.step({"axis":Vector2.LEFT,"evade":true})
		check((g.p.vel.x< -9.)==(flight==1),"凌波空中折向 · "+str(flight),g.p.vel)
		g.setup(8)
		g.p.flight=flight
		g.step({"jump":true})
		advances(20)
		g.step({"jump":true})
		var first=g.p.energy
		advances(13)
		g.step({"jump":true})
		check((g.p.pos.y>2.)==(flight==2) and g.p.energy==first,"梯云二跳只借力一次 · "+str(flight),[g.p.pos,g.p.energy])
		g.setup(3)
		g.p.flight=flight
		place(g.at(60.,97.,.4))
		advances(110,run_input(0.))
		check((g.s.stats.step>=2)==(flight==3),"自动点水 · "+str(flight),[g.p.pos,g.s.stats.step])
		if flight!=3:
			g.step(run_input(0.,true))
			check(g.s.stats.step==1,"手动点水 · "+str(flight),g.p.vel)
func foe(gap):
	g.setup(8)
	g.story.quick_fight()
	place(g.at(31.,39.))
	g.p.lock=""
	g.p.yaw=PI*.5
	for a in g.n.values():a.active=a.id=="gang0"
	var a=g.n.gang0
	a.pos=g.p.pos+Vector3.RIGHT*gap
	a.max_hp=130.
	a.hp=130.
	a.stun=5.
	a.guard=false
	return a
func fight():
	var a=foe(4.9)
	g.step({"jump":true})
	advances(6)
	g.step({"run":true,"attack":true})
	advances(10,{"run":true})
	check(a.hp<130. and g.s.combat_log.get("凌空追击")==1 and g.p.energy==90.,"冲刺空中追击近五米",[g.p.pos,a.hp])
	g.step({"jump":true})
	check(g.p.vault_foe and g.p.vel.y>7.,"追击接踏敌",g.p.vel)
	a=foe(4.9)
	place(g.at(51.,38.5))
	a.pos=g.at(51.,35.5)
	g.p.yaw=PI
	g.step({"jump":true})
	advances(4)
	g.step({"run":true,"attack":true})
	advances(12,{"run":true})
	check(not g.s.combat_log.has("凌空追击") and a.hp==130. and g.p.pos.z< -37.,"隔墙禁止追击",[g.p.pos,a.hp])
func pursuit():
	for flight in [1,2,3]:
		g.setup(19)
		g.p.flight=flight
		var pads=[]
		var jumps=0
		var east=false
		for i in range(360):
			if g.p.pos.z<=-47.35:east=true
			var leap=i==0 or (g.p.ground and east and g.p.pos.x>=(24. if jumps==1 else 36.) and jumps<=2)
			if leap:jumps+=1
			g.step(run_input(PI*.5 if east else 0.,leap))
			if g.p.ground and g.p.surface=="roof" and not g.p.under in pads:pads.append(g.p.under)
			if pads.size()==3:break
		check(g.s.slip and jumps==3 and pads.size()==3 and g.p.under==g.land.named.north_shop_roof.id,"19 雷雨直升、三座屋脊 · "+str(flight),[g.p.pos,pads,g.s.tick])
