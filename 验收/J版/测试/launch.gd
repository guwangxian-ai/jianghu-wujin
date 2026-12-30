extends SceneTree
# Exercise real button bindings through the game viewport. Use a private save directory throughout.
const Main=preload("res://main.tscn")
var app
var out
var failed=0
var checks=0
var g
func _init():call_deferred("go")
func keypress(k,on):
	var e
	if k=="LeftButton":
		e=InputEventMouseButton.new()
		e.button_index=1
		e.position=Vector2(800,450)
	else:
		e=InputEventKey.new()
		e.keycode=OS.find_keycode_from_string(k)
		e.physical_keycode=e.keycode
	e.pressed=on
	root.push_input(e,true)
func wait_frames(num):
	for i in num:await process_frame
func tap(k):
	keypress(k,true)
	keypress(k,false)
	await wait_frames(3)
func snap(tag):
	await RenderingServer.frame_post_draw
	var im=root.get_texture().get_image()
	im.save_jpg(out+"/"+tag+".jpg",.96)
	im.resize(480,270,Image.INTERPOLATE_LANCZOS)
	im.save_jpg(out+"/备选/"+tag+".jpg",.94)
	print("shot ",tag," page=",app.page," t=",g.s.tick," ",g.p.h_move," hp=",g.p.hp)
func check(ok,name):
	checks+=1
	if not ok:failed+=1
	print("PASS " if ok else "FAIL ",name," ",app.page," ",g.s.scene)
func speed(tag,frames):
	var times=[]
	var t=Time.get_ticks_usec()
	var start=t
	for i in frames:
		await process_frame
		var now=Time.get_ticks_usec()
		times.append((now-t)/1000.)
		t=now
	times.sort()
	print("FRAME ",tag," count=",frames," avg_fps=",snappedf(frames*1000000./(t-start),.1)," median_ms=",times[frames/2]," p95_ms=",times[int(frames*.95)])
func go():
	out=OS.get_cmdline_user_args()[-1]
	Engine.max_fps=60
	app=Main.instantiate()
	app.capture_mouse=false
	root.add_child(app)
	app.in_test=true
	app.record=preload("res://core/record.gd").new(out.get_base_dir()+"/运行测试/主菜单-"+str(OS.get_process_id()))
	g=app.game
	if not app.initialized:quit(3);return
	await wait_frames(16)
	await snap("01-主菜单")
	await tap("5")
	check(app.page=="choose" and app.pending_scene==22,"5 落日决剑")
	await tap("F")
	check(app.choose_full,"满怒切换")
	await tap("Enter")
	check(app.page=="play" and g.s.scene==22 and g.p.rage==100.,"屋顶满怒")
	await wait_frames(12)
	await snap("02-落日决剑")
	await tap("V")
	await wait_frames(9)
	check(g.p.i_cast>0 and g.p.h_id in [13,14,15],"V 一键起招")
	var tick=g.s.tick
	for j in 50:
		if g.p.i_paid and g.p.rage<100.:break
		await physics_frame
	print("CAST input=",g.p.i_cast," paid=",g.s.tick," rage=",g.p.rage)
	check(g.p.i_paid and g.p.rage<100. and g.s.tick<=tick+50,"发招扣怒")
	for j in 44:
		if g.n.gang0.hp<g.n.gang0.max_hp:break
		await physics_frame
	print("HIT tick=",g.s.tick," hp=",g.n.gang0.hp)
	check(g.n.gang0.hp<g.n.gang0.max_hp and g.s.combat_log.get("绝招命中段",0)>0,"绝招命中")
	await snap("03-九剑齐发")
	await speed("落日决剑",114)
	print("ULT ",g.s.combat_log)
	check(g.s.combat_log.get("九剑齐出",0)==1 and g.s.combat_log.get("绝招命中段",0)>=5 and g.s.combat_log.get("绝招收势",0)==1,"一键完成九剑多段并收势")
	await tap("T")
	check(g.p.hp>=99 and g.s.tick<15,"重试")
	await tap("LeftButton")
	await wait_frames(3)
	check(g.s.tick>0 and not g.p.h_move.is_empty(),"左键出招")
	await tap("Escape")
	check(app.page=="pause","暂停")
	app.title()
	await wait_frames(3)
	await tap("Enter")
	check(app.page=="choose" and app.pending_scene==0,"主入口")
	await tap("Enter")
	check(app.page=="play" and g.s.scene==0,"自由江湖")
	await wait_frames(14)
	await snap("04-醉月楼")
	await tap("M")
	check(app.page=="map","舆图")
	for i in 13:await tap("Down")
	check(app.sub==26,"选择南湖")
	await snap("05-临川舆图")
	await tap("Enter")
	await wait_frames(30)
	check(g.s.sights.has("lake") and g.p.pos.z>160.,"抵达南湖和奖励")
	await tap("H")
	await wait_frames(4)
	await snap("06-南湖长堤")
	await tap("H")
	await tap("F5")
	check(app.record.exists(0),"保存")
	var start=g.p.pos
	keypress("W",true)
	await wait_frames(23)
	keypress("W",false)
	check(g.p.pos.distance_to(start)>1.,"行走")
	await tap("F9")
	check(g.p.pos.distance_to(start)<.2 and g.s.sights.has("lake"),"恢复坐标和八景")
	for i in [1,2,3,4]:
		app.title()
		await wait_frames(3)
		await tap(str(i))
		await tap("Enter")
		check(app.page=="play" and g.s.scene==17+i,"数字 "+str(i))
		if i==2:
			keypress("Shift",true)
			keypress("W",true)
			while g.s.tick<14 and g.s.tick>0:await physics_frame
			if g.s.tick==0:await wait_frames(12)
			await tap("Space")
			await wait_frames(46)
			keypress("Shift",false)
			keypress("W",false)
			await wait_frames(17)
			print("WALL ",g.p.pos," ",g.s.combat_log)
			check(g.p.pos.y>3.7 and g.s.combat_log.get("直上",0)>0,"正面蹬墙")
			for j in 45:
				if g.s.combat_log.get("翻檐",0)>0:break
				await physics_frame
			check(g.s.combat_log.get("翻檐",0)>0,"翻檐")
			await snap("07-雨夜轻功")
		elif i==3:
			keypress("W",true)
			await wait_frames(14)
			await speed("百人盾阵",118)
			keypress("W",false)
			await snap("08-百人盾阵")
	print("LAUNCH checks=",checks," failures=",failed)
	app.finish(0 if failed==0 else 1)
