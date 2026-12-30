extends SceneTree
## H rebuild. Legacy auto-tracking and airborne cross-school exploits are no longer legal moves.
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
	for slot in range(3):street(slot)
	routes()
	if not baseline:
		controls()
		overhangs()
		footwork()
		step_foe()
		landing_space()
	if out!="":
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out+"/日志"))
		var filename="H轻功"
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
func street(slot):
	for jump_at in [0,8,12,16,20,24,28,32,36,63]:
		g.setup(8,271207,slot)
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
		check(ok,g.H_NAMES[slot]+" 08 朝北第 %d 帧起跳"%jump_at,[snappedf(peak,.001),frames,roof,g.fail_reason])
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
	g.step({"jump":true})
	g.step({"attack":true})
	check(g.p.h_move=="S8" and g.p.wall<0 and g.p.wall_strike>0.,"主动蹬离后挥剑",[g.p.h_move,g.p.vel])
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
		g.setup(8,271207,flight-1)
		advances(16,run_input(0.,true))
		g.step({"axis":Vector2.LEFT,"evade":true})
		check((g.p.vel.x< -9.)==(flight==1),"凌波空中折向 · "+str(flight),g.p.vel)
		g.setup(8,271207,flight-1)
		g.step({"jump":true})
		advances(20)
		g.step({"jump":true})
		var first=g.p.energy
		advances(13)
		g.step({"jump":true})
		check((g.p.pos.y>2.)==(flight==2) and g.p.energy==first,"梯云二跳只借力一次 · "+str(flight),[g.p.pos,g.p.energy])
		g.setup(3,271207,flight-1)
		place(g.at(60.,97.,.4))
		advances(110,run_input(0.))
		check((g.s.stats.step>=2)==(flight==3),"自动点水 · "+str(flight),[g.p.pos,g.s.stats.step])
		if flight!=3:
			g.step(run_input(0.,true))
			check(g.s.stats.step==1,"手动点水 · "+str(flight),g.p.vel)

func step_foe():
	g.setup(21)
	var a=g.n.gang0
	g.p.pos=a.pos+Vector3(0.,1.4,.5)
	g.p.ground=false
	g.p.air_time=.4
	g.p.vel.y=-1.
	g.p.coyote=0.
	var first=g.motion.try_vault()
	g.p.vel.y=-.2
	var second=g.motion.try_vault()
	check(first and not second and g.p.energy==84.,"踏肩只扣16，同次腾空不能重复踏人",g.p.energy)
	g.p.vault_targets.clear()
	a.attacking=true
	a.attack="thrust"
	a.stun=0.
	check(g.motion.try_vault() and g.p.vel.y<0. and g.p.stun>0.,"举枪拦下踏敌",g.p.vel)

func landing_space():
	for kind in [0,6]:
		g.setup(1)
		g.sky.force(kind)
		g.s.wet=float(kind==6)
		g.s.slip=kind==6
		place(Vector3(14.,0.,-25.25))
		var reached=false
		for j in range(133):
			g.step(run_input(PI,j==16))
			if g.p.ground and g.p.under==g.land.named.training.id:reached=true
		check(reached,"01 晴雨直上 "+str(kind),g.s.combat_log)
	for i in range(2):
		attach()
		var expected=g.p.ledge
		var originally=g.p.wall
		g.setup(8)
		var occupant=g.n.master
		var first_cost=g.p.energy
		var confirmed=false
		for j in range(124):
			if i==0 or g.p.ascent:
				occupant.active=true
				occupant.pos=expected
				occupant.home=expected
				occupant.stun=4.
				occupant.vel=Vector3.ZERO
			g.step(run_input(0.,j==12))
			if g.fail_reason=="檐上受阻":confirmed=true
		check(confirmed and g.s.combat_log.get("翻檐",0)==0 and (i==1 or g.s.combat_log.get("直上",0)==0),"檐上已有人" if i==0 else "攀爬中有人站到檐上",[originally,expected,g.p.pos,g.s.combat_log,first_cost,g.p.energy])
