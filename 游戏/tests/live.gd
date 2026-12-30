extends Node
## Bounds every capture. In test mode only, drive the production input, simulation and HUD.
var manual=true
var app
var g
var output=""
var tests=0
var failures=0
var report=[]
func run(host):
	app=host
	g=host.game
	output=host.screenshot_root
	if host.opts.has("benchmark"):
		await benchmark(host.opts.benchmark)
	elif host.opts.has("verify"):await controls()
	elif host.opts.get("probe","")=="g":await movie_run()
	elif host.opts.get("probe","")=="combat":await combat_run()
	else:await captures(host.opts.get("probe","all"))
	print("LIVE_CHECKS ",tests," failures ",failures)
	app.finish(1 if failures>0 else 0)
func check(test,label):
	tests+=1
	if not test:failures+=1
	var text=("PASS " if test else "FAIL ")+str(label)
	print(text)
	report.append(text)
func frames(count=3):
	for j in range(count):await get_tree().process_frame
	RenderingServer.force_draw(false,.016)
func shoot(name,preview=-1):
	app.hud.queue_redraw()
	await frames(5)
	var img=get_viewport().get_texture().get_image()
	var file=output+"/日志/"+name+".png"
	if name.begins_with("*"):file=output+"/截图/"+name.substr(1)+".png"
	if preview>=0:
		img.resize(480,270,Image.INTERPOLATE_LANCZOS)
		file=ProjectSettings.globalize_path("res://ui/previews/%02d.jpg"%preview)
		check(img.save_jpg(file,.91)==OK,name)
	else:check(img.save_png(file)==OK,name)
func moment(i):
	app.start(i,false)
	var frames_run=10
	var values={}
	match i:
		0:
			# Walk out through the inn, then look back down the street for the arriving escort.
			for k in range(1314):
				g.step({"axis":Vector2(0,1),"yaw":0.} if k<143 else {"yaw":-1.56,"pitch":.204})
			values={"axis":Vector2(0,1),"yaw":-1.56,"pitch":.204}
			frames_run=16
		1:
			frames_run=68
		2:
			values={"axis":Vector2(0,1),"run":true}
			frames_run=27
		3:
			frames_run=46
		4:
			g.step({"interact":true})
			if not g.dialog.is_empty():g.life.choose("duel")
			frames_run=96
		5:frames_run=1
		6:frames_run=23;values={"axis":Vector2(0,1),"run":true}
		7:
			values={"axis":Vector2(0,1)}
			frames_run=18
		8:frames_run=42
		9:frames_run=32;values={"axis":Vector2(0,1)}
		10:frames_run=34;values={"axis":Vector2(0,1)}
		11:frames_run=23;values={"axis":Vector2(0,1)}
		12:frames_run=158;values={"toss":true}
		13:
			for k in range(1800):g.step({})
			values={"axis":Vector2(0,1),"run":true};frames_run=14
		14:frames_run=12
		15:frames_run=12
		16:frames_run=12
		17:frames_run=37;values={"axis":Vector2(0,1)}
	for j in range(frames_run):
		if i==4:
			var foe=g.n.blade
			var delta=foe.pos-g.p.pos
			var block=foe.attacking and foe.wind-foe.atk_t<.13 and not foe.struck
			values={"axis":Vector2(0,1) if delta.length()>1.83 else Vector2.ZERO,"yaw":atan2(delta.x,-delta.z),
				"attack":not block and j%22<4,"guard":block,"point":j%75==39}
		if i==1:values={"run":true,"axis":Vector2(0.,1.),"jump":j==25}
		if i==3:values={"run":true,"axis":Vector2(0.,1.),"jump":j==15}
		g.step(values)
	app.view.pose(.016,true)
	app.hud.queue_redraw()
func captures(mode):
	if mode=="duel":
		await duel_captures()
		return
	if mode=="release":
		await release_shots()
		return
	if mode in ["course","all"]:
		await skyway(false)
		if mode=="course":return
	if mode in ["all","thumbs"]:
		for i in range(18):
			moment(i)
			app.hud.show_hud=false
			await shoot("thumb"+str(i),i)
		app.hud.load_previews()
		if mode=="thumbs":return
	if mode in ["all","menus"]:
		app.title()
		await shoot("标题")
		for page in ["trials","options","keys","help"]:
			app.menu(page)
			await shoot(page)
			app.back()
		app.start(0,false)
		await shoot("开始")
		for page in ["pause","book","map","weather"]:
			app.menu(page)
			await shoot(page)
			if page=="book":
				app.action("sheet")
				await shoot("rumors")
				app.action("sheet")
				await shoot("案卷")
			app.back()
		g.life.talk("master")
		app.set_page("dialog")
		await shoot("师傅")
		g.life.start_board()
		await shoot("棋盘")
		g.life.roll(0)
		await shoot("掷骰")
		app.back()
	if mode in ["all","scenes"]:
		for i in range(18):
			moment(i)
			await shoot("场景%02d"%i)
	elif mode.is_valid_int():
		moment(int(mode))
		await shoot("场景%02d"%int(mode))
func press(key,down=true):
	var e=InputEventKey.new()
	e.physical_keycode=key
	e.keycode=key
	e.pressed=down
	Input.parse_input_event(e)
	await get_tree().process_frame
func tap(key):
	await press(key)
	await press(key,false)
	await frames(2)
func click(id):
	await frames(2)
	for i in range(app.hud.buttons.size()-1,-1,-1):
		var btn=app.hud.buttons[i]
		if btn[0]!=id:continue
		var pos=btn[1].get_center()+app.hud.origin
		for down in [true,false]:mouse_button(MOUSE_BUTTON_LEFT,down,pos)
		await frames(3)
		return
	check(false,"visible button "+id+" on "+app.page)
func mouse_button(button,down,pos=Vector2(800,450)):
	var e=InputEventMouseButton.new()
	e.button_index=button
	e.pressed=down
	e.position=pos
	e.global_position=pos
	get_viewport().push_input(e,true)
func look(dx,dy):
	var e=InputEventMouseMotion.new()
	e.relative=Vector2(dx,dy)
	e.position=Vector2(805,452)
	get_viewport().push_input(e,true)
func ticks(count):
	var until=g.s.tick+count
	for i in range(count*9+25):
		if g.s.tick>=until or app.page!="play":return
		await get_tree().process_frame
func controls():
	await frames(7)
	check(app.page=="title" and not app.record.exists(),"launch title in isolated empty profile")
	check(app.hud.preview.size()==21,"real scene thumbnails")
	var audio_ready=app.audio.samples.size()==47
	for stream in app.audio.samples.values():
		var playable=false
		var data=stream.data
		for i in range(0,data.size(),42):
			if absi(data.decode_s16(i))>7:playable=true;break
		if not playable or stream.get_length()<=0.:audio_ready=false
	check(audio_ready and app.audio.rain.stream.loop_end>0 and app.audio.breeze.stream.loop_end>0 and app.audio.river.stream.loop_end>0,"47 non-silent effects and 3 looping ambience buffers")
	await tap(KEY_F1)
	check(app.page=="help","F1 opens instruction sheet")
	await click("keys")
	check(app.page=="keys","mouse opens key settings")
	await click("bind:interact")
	await tap(KEY_Q)
	check(app.keys.bindings.interact==KEY_Q and app.keys.bindings.point==KEY_E,"swap two occupied bindings")
	check(app.record.settings().get("keys",{}).get("interact",0)==KEY_Q,"persist custom binding")
	await click("default_keys")
	check(app.keys.bindings.interact==KEY_E and app.keys.bindings.point==KEY_Q,"reset bindings")
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	await click("options")
	await click("opt:scale")
	await click("opt:assist")
	check(g.config.scale>1. and g.config.assist,"toggle larger text and assistance")
	await click("defaults")
	check(g.config.scale==1. and not g.config.assist,"reset options")
	await tap(KEY_ESCAPE)
	await tap(KEY_ENTER)
	check(app.page=="play","start session")
	manual=false
	var initial=g.p.pos
	await press(KEY_W)
	await ticks(26)
	await press(KEY_W,false)
	check(initial.distance_to(g.p.pos)>.8,"keyboard walk")
	var old_yaw=g.p.yaw
	look(72,-6)
	await ticks(3)
	check(absf(g.p.yaw-old_yaw)>.12,"mouse look")
	mouse_button(MOUSE_BUTTON_RIGHT,true)
	await ticks(4)
	check(g.p.block,"right mouse guards")
	mouse_button(MOUSE_BUTTON_RIGHT,false)
	await ticks(4)
	mouse_button(MOUSE_BUTTON_LEFT,true)
	await ticks(5)
	mouse_button(MOUSE_BUTTON_LEFT,false)
	await ticks(5)
	check(g.s.stats.attack>=1,"left mouse attack")
	await ticks(40)
	await tap(KEY_ESCAPE)
	check(app.page=="pause","pause")
	var tick=g.s.tick
	await frames(7)
	check(tick==g.s.tick,"pause freezes time")
	await click("weather")
	check(app.page=="weather" and not app.hud.buttons.any(func(item):return item[0]=="weather:2"),"free roam forecast cannot force rain")
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	await tap(KEY_M)
	check(app.page=="map","map")
	await click("spot:3")
	await click("pin")
	check(g.pin=="bridge" and app.page=="play","mark destination on map")
	await tap(KEY_J)
	await tap(KEY_RIGHT)
	check(app.page=="book" and app.sub==1,"switch journal page")
	await tap(KEY_RIGHT)
	check(app.sub==2 and app.hud.chosen()=="sheet","open shipment receipts")
	await tap(KEY_LEFT)
	await click("track:silver")
	check(g.s.lead=="silver" and g.pin=="" and app.page=="play","follow lead")
	await tap(KEY_H)
	check(not app.hud.show_hud,"hide HUD")
	await tap(KEY_H)
	await tap(KEY_F3)
	check(g.debug and app.hud.show_hud,"show HUD and inspect state")
	await tap(KEY_F3)
	await tap(KEY_M)
	await click("spot:22")
	await tap(KEY_ENTER)
	check(g.p.pos.distance_to(g.course.START)<.3,"travel to course")
	await tap(KEY_E)
	await ticks(3)
	check(g.s.tour==1,"E starts parkour course")
	await press(KEY_SHIFT)
	await press(KEY_W)
	await ticks(21)
	await tap(KEY_SPACE)
	await ticks(12)
	await press(KEY_W,false)
	await press(KEY_SHIFT,false)
	check(g.s.tour==2 and g.s.stats.jump>=1 and g.s.stats.wall>=1,"sprint, jump and engage the wall")
	await tap(KEY_T)
	check(g.s.tour==1 and g.p.pos.distance_to(g.course.START)<.3,"T restarts only the runner")
	await tap(KEY_G)
	await ticks(2)
	check(g.s.tour==0,"G exits course")
	await tap(KEY_F5)
	check(app.record.exists(0),"save free roam")
	await tap(KEY_TAB)
	check(app.page=="trials" and app.hud.chosen()=="scene:1","trial menu selects first playable route")
	await tap(KEY_ENTER)
	check(app.page=="play" and g.s.scene==1,"trial launch")
	await tap(KEY_T)
	check(g.practice_retry==1,"trial retry")
	await tap(KEY_ESCAPE)
	await click("weather")
	await click("weather:2")
	check(g.s.rain>0. and app.page=="play","force rain in a trial")
	await tap(KEY_TAB)
	await tap(KEY_RIGHT)
	await click("scene:12")
	check(g.s.scene==12 and g.bag_held(),"load throw test by mouse")
	await press(KEY_G)
	await ticks(15)
	check(g.p.aim>.17,"hold to preview throw arc")
	mouse_button(MOUSE_BUTTON_RIGHT,true)
	await ticks(4)
	mouse_button(MOUSE_BUTTON_RIGHT,false)
	await press(KEY_G,false)
	await ticks(5)
	check(g.p.aim<.01 and g.bag_held(),"cancel aim without dropping")
	await tap(KEY_F5)
	check(app.record.exists(1) and app.record.load_game(0).s.scene==0,"separate practice save slot")
	await tap(KEY_G)
	await ticks(6)
	check(not g.bag_held(),"quick G drops bag")
	await tap(KEY_F9)
	check(g.s.scene==12 and g.bag_held(),"F9 restores same practice slot")
	await tap(KEY_TAB)
	await tap(KEY_RIGHT)
	await tap(KEY_RIGHT)
	await click("scene:13")
	check(g.s.scene==13 and g.roof_trial!=null,"launch brake trial")
	if g.s.scene==13:
		await press(KEY_SHIFT)
		await press(KEY_W)
		await ticks(22)
		await press(KEY_W,false)
		await press(KEY_SHIFT,false)
		await ticks(25)
		check(absf(g.s.roof_run.dry-.8)<.015 and not g.s.complete,"dry stop measured from input")
		await tap(KEY_G)
		await ticks(4)
		check(g.p.pos.distance_to(g.roof_trial.START)<.1 and g.focus.get("id","")=="roof_wait","return without resetting measurements")
		await tap(KEY_E)
		for i in range(360):
			if not g.time_lapse():break
			await get_tree().process_frame
		check(g.s.slip and g.s.tick>=1680,"wait for real wet surface")
		await press(KEY_SHIFT)
		await press(KEY_W)
		await ticks(22)
		await press(KEY_W,false)
		await press(KEY_SHIFT,false)
		await ticks(25)
		check(absf(g.s.roof_run.wet-1.2)<.015 and g.s.complete and app.passed.has(13),"wet stop earns trial record")
	await tap(KEY_TAB)
	await click("scene:4")
	await tap(KEY_E)
	await frames(4)
	check(app.page=="dialog","E opens spoken choices")
	await click("answer:duel")
	check(g.s.duel and g.p.lock=="blade","choose a duel")
	await tap(KEY_TAB)
	await tap(KEY_RIGHT)
	await tap(KEY_RIGHT)
	await click("scene:15")
	await tap(KEY_E)
	await frames(4)
	await click("answer:ford_caravan")
	await ticks(4)
	check(g.s.complete and app.passed.has(15) and app.record.marks().has(15),"keep trial stamp across sessions")
	await tap(KEY_ESCAPE)
	await click("load")
	await click("loadslot:0")
	check(g.s.scene==0 and app.page=="play" and g.s.lead=="silver" and not g.bag_held(),"resume persistent free roam and journal")
	await tap(KEY_ESCAPE)
	await click("title")
	check(app.page=="title" and app.hud.chosen()=="continue","return to title and expose continue")
	await tap(KEY_ENTER)
	check(app.page=="play" and g.s.scene==0,"continue free roam")
	var f=FileAccess.open(output+"/日志/"+app.opts.get("label","键鼠实测")+".json",FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"build":g.BUILD,"display":get_viewport().get_texture().get_size(),"checks":tests,"failures":failures,"items":report},"\t"))
		f.close()
func profile_input(scene,k,mode="full"):
	if mode=="g":
		if scene==20:return {"rage":k==5,"axis":Vector2(0.,1.) if k>97 else Vector2.ZERO,"run":true,"attack":k>100 and k%24<5}
		if scene==18:return {"rage":k==5,"attack":k>98 and k%18<3,"chase":k==154 or k==274,"yaw":.2*sin(k*.04)}
		if scene==19:
			var d=g.n.gang0.pos-g.p.pos
			var moving=g.s.beat<3
			var yaw=(0. if g.p.pos.z> -47.35 and g.p.pos.x<23. else PI*.5) if moving else atan2(d.x,-d.z)
			var leap=k==0 or (g.p.ground and ((g.p.pos.x>24. and g.p.pos.x<26.) or (g.p.pos.x>36. and g.p.pos.x<38.)))
			return {"yaw":yaw,"run":moving,"axis":Vector2(0,1) if moving else Vector2.ZERO,"jump":leap,"rage":not moving and g.p.rage>=100.,"attack":k>285 and k%22<4}
	if scene==8:return street_input(k)
	if scene==6 and mode=="combat":return field_input(k)
	var axis=Vector2(0.,1.)
	if scene==1:
		if k>105:axis=Vector2.ZERO
		if k>167:axis=Vector2(0.,-1.)
		if k>292:axis=Vector2.ZERO
		return {"axis":axis,"run":true,"jump":k==25 or k==71 or k==232,"yaw":1.57}
	if scene==2:
		if k>287:axis=Vector2(1.,0.)
		if k>421:axis=Vector2(-1.,.0)
		return {"axis":axis,"run":true,"jump":k in [29,99,184,243,369],"yaw":1.57+.28*sin(k*.022)}
	if scene==6:
		return {"axis":Vector2(.38*sin(k*.037),.66 if k<330 else -.42),"run":true,"attack":k%54<34,"yaw":1.57+.41*sin(k*.019),"guard":k%182>149}
	return {}
func profile_setup(idx):
	if idx>=9:
		app.start(idx+9,false)
		return idx+9
	if idx==8:
		app.quickfight()
		return 8
	var scene=1 if idx==0 else (2 if idx<4 else 6)
	app.start(scene,false)
	if idx in [2,3]:g.sky.force(2,600.,2 if idx==3 else 0);g.s.wet=1.
	if idx>=4:g.people.start_field([6,12,24,100][idx-4])
	g.s.cart.t=-100.
	return scene
func percentile(data,quantile):
	return data[clampi(ceili(data.size()*quantile)-1,0,data.size()-1)]
func benchmark(mode):
	var quick=mode in ["quick","combat","g"]
	var warm=2. if quick else 30.
	var duration=13. if mode=="combat" else (6. if quick else 60.)
	var runs=1 if quick else 3
	var prefix=app.opts.get("label","baseline" if quick else "perf")
	var path=output+"/日志/"+prefix
	var summary=FileAccess.open(path+".csv",FileAccess.WRITE)
	summary.store_csv_line(["scene","pass","width","height","seconds","frames","median_ms","p95_ms","max_ms","over50","static_peak_mib","gpu_mib","pathfinds","obstructed_frames","render_calls","blocked_torso_frames","occlusion_events","attack_frames","min_hp"])
	var data_log=FileAccess.open(path+"-frames.csv",FileAccess.WRITE)
	data_log.store_csv_line(["scene","pass","frame","frame_ms"])
	var names=["空巷","屋顶追兵","追兵与雨","雨夜灯光","校场6","校场12","校场24","校场100"]
	await frames(8)
	var sample_size=get_viewport().get_texture().get_image().get_size()
	var width=sample_size.x
	var height=sample_size.y
	var spec={"engine":Engine.get_version_info().string,"renderer":RenderingServer.get_current_rendering_method(),
		"gpu":RenderingServer.get_video_adapter_name(),"os":OS.get_name()+" "+OS.get_version(),
		"cpu":OS.get_processor_name(),"date":Time.get_datetime_string_from_system(false,true),
		"memory":OS.get_memory_info().get("physical",0),"width":width,"height":height,"warm":warm,"run":duration,
		"repeats":runs,"build":g.BUILD,"limit":120,"seed":271207}
	var note=FileAccess.open(path+".json",FileAccess.WRITE)
	note.store_string(JSON.stringify(spec,"\t"));note.close()
	Engine.max_fps=120
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	print("PROFILE ",spec)
	var list=range(8)
	if mode=="combat":
		list=[8,7]
		names.append("双波街斗")
	if mode=="g":
		list=[9,10,11]
		names.append_array(["双波街斗","酒楼拔剑","雨夜追杀","一掌破阵"])
	if app.opts.has("case"):list=[int(app.opts["case"])]
	for idx in list:
		var scene=profile_setup(idx)
		var initial=g.snapshot()
		await frames(4)
		for run_i in range(runs):
			for thermal in [true,false]:
				g.restore(initial)
				var times=[]
				var now=Time.get_ticks_usec()
				var started=now
				var prev=now
				var step=0
				var count=0
				var spikes=0
				var obstructed=0
				var blocked=0
				var spells=0
				var attacks=0
				var lowest=100.
				var hidden=false
				var nav=g.land.nav_calls
				var period=warm if thermal else duration
				while now-started<period*1000000:
					var need=int((now-started)*60./1000000.)+1
					while step<need:
						var k=step%(800 if mode=="combat" else 540)
						if k==0 and step>0:
							g.restore(initial)
						g.step(profile_input(scene,k,mode))
						step+=1
					await get_tree().process_frame
					now=Time.get_ticks_usec()
					if not thermal:
						var ms=(now-prev)/1000.
						times.append(ms)
						if ms>50.:spikes+=1
						if app.view.eye_dist<1.25:obstructed+=1
						var blocked_now=not g.land.clear(app.view.cam.position,g.p.pos+Vector3.UP*1.21)
						if blocked_now:
							blocked+=1
							if not hidden:spells+=1
						hidden=blocked_now
						if g.people.active_attacks>0:attacks+=1
						lowest=minf(lowest,g.p.hp)
					prev=now
					count+=1
				if not thermal:
					var linebuf=PackedStringArray()
					for i in range(times.size()):linebuf.append("%d,%d,%d,%.3f"%[idx,run_i+1,i,times[i]])
					data_log.store_string("\n".join(linebuf)+"\n")
					data_log.flush()
					times.sort()
					var row=[names[idx],run_i+1,width,height,(now-started)*.000001,count,percentile(times,.5),percentile(times,.95),times[-1],spikes,
						roundi(Performance.get_monitor(Performance.MEMORY_STATIC_MAX)/1048576.),roundi(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.),
						g.land.nav_calls-nav,obstructed,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),blocked,spells,attacks,lowest]
					print("BENCH ",row)
					if mode=="g":
						print("G FIGHT ",g.s.combat_log)
						check(g.s.combat_log.has({18:"万剑归宗",19:"天外飞仙",20:"降龙十八掌"}[scene]),"实战采样释放绝招 "+names[idx])
						check(blocked==0,"镜头无遮挡 "+names[idx])
					if mode=="combat":
						print("FIGHT ",g.s.combat_log)
						check(g.s.combat_log.has("惊鸿十三式" if scene==8 else "山河破"),"实战采样含满怒绝招 "+names[idx])
					var strings=PackedStringArray()
					for elem in row:strings.append(str(elem))
					summary.store_csv_line(strings)
					summary.flush()
	summary.close()
	data_log.close()
	check(width==1920 and height==1080,"1920x1080 rendering")

func skyway(final):
	var prefix="*" if final else ""
	app.start(0,false)
	check(app.guide.travel(22),"travel to eaves")
	g.step({})
	g.step({"interact":true})
	g.step({})
	check(g.s.tour==1,"eaves start")
	for i in range(2):
		if i>0:
			app.action("retry")
			check(g.s.tour==1 and g.s.ghost.size()>0,"recording available")
		for k in range(359):
			g.step({"run":true,"axis":Vector2(0,1),"jump":k in [25,66,125,214]})
			app.view.pose(.016666)
			if k%8==0:await frames(1)
			if i==0 and k==60:await shoot(prefix+"燕行台-贴墙")
			if i==0 and k==94:await shoot(prefix+"燕行台-蹬离")
			if i==1 and k==144:await shoot(prefix+"燕行台-追影")
			if g.s.tour>=3:break
		check(g.s.tour==3,"eaves completed")
	if not final:await shoot("燕行台-完赛")

func capture_step(count,keys={}):
	for j in range(count):g.step(keys)
	app.view.pose(.016,true)
	app.hud.queue_redraw()
func release_shots():
	# No paintovers, free cameras or alternate art. Use the same follow camera and interactive prompts.
	var resolution=get_viewport().get_texture().get_image().get_size()
	check(resolution==Vector2i(1920,1080),"native 1080p release captures")
	app.title()
	await shoot("*A1-标题")
	app.action("trials")
	await shoot("*A2-场景选择")
	app.back()
	app.start(0,false)
	await shoot("*A3-初入临川")
	for page in ["map","help","book"]:
		app.action(page)
		await shoot("*"+{"map":"A4-临川舆图","help":"A5-身法与操作","book":"A6-江湖簿"}[page])
		if page=="book":
			app.action("sheet")
			await shoot("*A7-江湖风闻")
		app.back()
	for i in range(18):
		moment(i)
		await shoot("*%02d-%s"%[i,g.Routes.LIST[i][0]])
		if i==12:
			capture_step(47,{"toss":true})
			await shoot("*B1-货车时机")
			capture_step(52)
			check(g.s.complete and g.s.bag.status=="truck","release capture lands on moving truck")
			await shoot("*B2-货车接袋")
		if i==13:
			app.start(13,false)
			capture_step(23,{"axis":Vector2(0,1),"run":true})
			capture_step(25)
			capture_step(1,{"toss":true})
			capture_step(1)
			capture_step(1,{"interact":true})
			for j in range(1720):
				if not g.time_lapse():break
				g.step({})
			capture_step(23,{"axis":Vector2(0,1),"run":true})
			capture_step(45)
			check(g.s.complete and absf(g.s.roof_run.wet-g.s.roof_run.dry-.4)<.015,"measured wet stop")
			await shoot("*B7-干湿急停")
		if i==15:
			capture_step(1,{"interact":true})
			if not g.dialog.is_empty():
				app.set_page("dialog")
				await shoot("*B3-春汛两难")
				app.back()
	await skyway(true)
	app.start(0,false)
	# Leave the player at the inn for three unaided journeys and inspect the real receipts.
	for i in range(30300):
		g.step({})
		if g.s.deals.size()>=3:break
	app.view.pose(.016,true)
	app.menu("book",2)
	check(g.s.deals.size()>=3,"free-roam receipts visible")
	await shoot("*A8-镖案与收据")
	app.back()
	app.start(0,false)
	app.guide.travel(12)
	capture_step(9,{"axis":Vector2(0,1),"yaw":-2.59})
	capture_step(13)
	capture_step(1,{"interact":true})
	check(not g.dialog.is_empty() and g.dialog.actions.any(func(a):return a[1]=="ferry_east"),"board passenger ferry")
	if not g.dialog.is_empty() and g.dialog.actions.any(func(a):return a[1]=="ferry_east"):
		g.life.choose("ferry_east")
		capture_step(115)
		await shoot("*B4-载客渡船")
	app.start(3,false)
	for j in range(116):
		g.step({"run":true,"jump":j in [15,58,101],"axis":Vector2(0,1),"yaw":0.})
		app.view.pose(.016)
		if j==74:await shoot("*B5-连踏")
	app.start(0,false)
	capture_step(65,{"axis":Vector2(0,1),"yaw":.435})
	capture_step(7)
	capture_step(1,{"interact":true})
	check(not g.dialog.is_empty() and g.dialog.kind=="board","open chess at tavern")
	if not g.dialog.is_empty():
		app.set_page("dialog")
		app.action("cell:4")
		app.action("cell:2")
		await shoot("*B6-酒楼棋局")

func duel_captures():
	app.start(4,false)
	capture_step(1,{"interact":true})
	g.life.choose("duel")
	for k in range(244):
		var delta=g.n.blade.pos-g.p.pos
		var target=atan2(delta.x,-delta.z)
		var blade=g.n.blade
		var block=blade.attacking and blade.wind-blade.atk_t<.13 and not blade.struck
		g.step({"axis":Vector2(0,1) if delta.length()>1.83 else Vector2.ZERO,"yaw":target,"attack":not block and k%22<4,"guard":block,"point":k%75==39})
		app.view.pose(.016)
		if k in [8,24,39,58,77,95,117,137,164,189,211]:
			var dx=app.view.cam.unproject_position(blade.pos+Vector3.UP*2.25)
			var sz=Vector2(get_viewport().get_visible_rect().size)
			check(Rect2(sz*.03,sz*.94).has_point(dx) and app.view.eye_dist>1.25,"opponent and camera at step "+str(k))
			print("DUEL ",k," ",g.p.pos," ",g.n.blade.pos," ",dx," ",app.view.eye_dist)
			await shoot("比剑-%03d"%k)
		if g.s.complete:break

# F preview: native key / button events, then reproducible physical inputs. No health, fury or target edits.
func combat_run():
	await frames(6)
	await shoot("*F0-开战入口")
	await tap(KEY_V)
	check(g.s.quick_fight and app.page=="play" and g.p.rage==30,"V 从标题进入独立双波快打")
	manual=false
	await press(KEY_W)
	await ticks(22)
	await press(KEY_W,false)
	for i in range(3):
		mouse_button(MOUSE_BUTTON_LEFT,true)
		await ticks(3)
		mouse_button(MOUSE_BUTTON_LEFT,false)
		await ticks(18)
	check(g.s.stats.attack>=2 and g.p.rage>30,"移动与真实鼠标连续出招 · "+str([g.p.rage,g.s.stats.attack]))
	await tap(KEY_T)
	manual=true
	check(g.p.rage==30. and g.s.quick_fight and g.practice_retry==1,"按 T 重试仍在挑战场")
	await tap(KEY_F5)
	await tap(KEY_F9)
	check(g.s.quick_fight and g.p.rage==30 and app.record.exists(1) and not app.record.exists(0),"快打存读不会写自由档")
	await tap(KEY_T)
	check(g.s.quick_fight and g.p.lock=="gang0","读档后仍可从第一波重试")
	await tap(KEY_ESCAPE)
	await click("title")
	await click("quickfight")
	check(g.s.quick_fight and app.page=="play","鼠标点击街头开战")
	await shoot("*F1-青衣拦街")
	var seen={}
	var charged={}
	var count=0
	for i in range(1700):
		if g.s.complete or g.s.brawl!=1:break
		var action=street_input(i)
		if action.get("rage",false):
			if charged.is_empty():
				charged=g.snapshot()
				await shoot("*F2-满怒")
				await tap(KEY_V)
				action.rage=app.keys.poll(g.p.yaw,g.p.pitch).tap.has("rage")
				check(action.rage,"真实 V 键进入满怒出招队列")
		g.step(action)
		if g.p.atk=="flurry" and g.p.slice>=3 and g.p.slice<13 and not seen.has("blade"):
			seen.blade=true
			await frames(1)
			await shoot("*F3-惊鸿十三式")
		if g.p.counter>0. and not seen.has("parry"):
			seen.parry=true
			await frames(1)
			await shoot("*F4-反击窗口")
		if g.s.wave==2 and not seen.has("arrows") and g.s.arrows.size()>0:
			seen.arrows=true
			await frames(1)
			await shoot("*F5-援军")
		if i%3==0:await get_tree().process_frame
		count+=1
	check(g.s.complete and g.s.wave==2 and seen.has("blade"),"快打双波实战 "+str([g.s.tick,count,g.p.hp,g.s.combat_log]))
	if not charged.is_empty():
		for k in ["mountain","meteor","stars","ignite","burst"]:
			g.restore(charged)
			app.view.pose(.016,true)
			if k=="mountain":g.sky.force(2,180.)
			var user={"rage":k!="ignite","art2":k=="mountain","art1":k=="meteor","art4":k=="stars","burn":k=="ignite","guard":k=="burst"}
			g.step(user)
			check(g.p.atk==k,"同一满怒分支 "+k)
			var impact=-1
			for j in range(75):
				g.step({})
				if g.p.did_hit and impact<0:impact=j
				await get_tree().process_frame
				if impact>=0 and j>=impact+10:break
			check(impact>=0,"命中帧 "+k)
			await shoot("*F6-"+g.fight.NAMES[k])
	app.start(4,false)
	g.step({"interact":true})
	if not g.dialog.is_empty():g.life.choose("duel_three")
	for i in range(700):
		if not g.s.duel or g.s.clash>0.:break
		var a=g.n.blade
		var d=a.pos-g.p.pos
		var block=a.attacking and not a.struck and a.wind-a.atk_t<=.12
		g.step({"axis":Vector2(0,1) if d.length()>1.54 else Vector2.ZERO,"yaw":atan2(d.x,-d.z),"guard":block,"attack":not block and i%16<3 and not g.s.clash_ready})
		if i%3==0:await get_tree().process_frame
	check(g.s.clash>0.,"竹林二式架剑")
	for j in range(19):
		g.step({})
		await get_tree().process_frame
	await shoot("*F7-双剑相持")
	app.start(6,false)
	var frames_after=-1
	for i in range(670):
		g.step(field_input(i))
		if g.p.atk=="mountain" and g.p.did_hit:
			frames_after+=1
			if frames_after==16:break
		if i%2==0:await get_tree().process_frame
	check(frames_after>0,"百人阵自然满怒出掌 "+str([g.s.tick,g.p.rage,g.s.combat_log]))
	await shoot("*F8-一掌破阵")
	var f=FileAccess.open(output+"/日志/"+app.opts.get("label","实战")+".json",FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"build":g.BUILD,"checks":tests,"failures":failures,"items":report},"\t"))
		f.close()

func street_input(i):
	var who=""
	var nearest=500.
	var block=false
	var defense=""
	for j in range(4):
		var a=g.n["gang"+str(j)]
		if not g.fight.available_enemy(a):continue
		var d=g.p.pos.distance_to(a.pos)
		if d<nearest:
			nearest=d
			who=a.id
		if a.attacking and not a.struck and a.wind-a.atk_t<.13 and d<2.6:
			block=true
			defense=a.id
	var action={}
	if who!="":
		var d=g.n[defense if block else who].pos-g.p.pos
		action={"axis":Vector2(0,1) if nearest>1.6 else Vector2.ZERO,"yaw":atan2(d.x,-d.z),"guard":block,"attack":not block and i%17<3}
	if not action.is_empty() and g.p.rage>=100. and not block and g.p.atk=="":
		action.rage=true
		action.attack=false
	return action
func field_input(k):
	var forward=g.p.pos.x<139.4 or g.s.combat_log.has("山河破")
	var cast=g.p.rage>=100. and g.p.atk==""
	var block=false
	for id in g.people.troops:
		var a=g.n[id]
		if a.attacking and not a.struck and a.target=="hero" and a.wind-a.atk_t<.135 and a.pos.x>g.p.pos.x and a.pos.distance_to(g.p.pos)<3.:
			block=true
			break
	return {"axis":Vector2(0,1) if forward else Vector2.ZERO,"yaw":1.57,"pitch":.28,"run":forward,"rage":cast,
		"guard":block and not cast,"attack":not block and not cast and k%53<36}

func movie_run():
	await frames(5)
	await shoot("*G0-标题")
	for key in [KEY_1,KEY_2,KEY_3]:
		await tap(key)
		check(g.s.scene==18+key-KEY_1 and g.p.rage==100. and app.page=="play","标题数字键直达场景 "+str(g.s.scene))
		app.title()
	await click("scene:18")
	await tap(KEY_K)
	check(app.page=="arts" and app.sub==2,"点按酒楼卡片并打开剑法")
	await shoot("*G1-武学搭配")
	await click("row:7")
	await click("equip:5")
	await shoot("*G1-奇招")
	await tap(KEY_DOWN)
	await tap(KEY_RIGHT)
	await tap(KEY_K)
	check(g.p.tech==5 and g.p.inner==2 and app.page=="play","鼠标与方向键更换奇招和内功")
	await tap(KEY_F5)
	await tap(KEY_T)
	check(g.p.tech==1 and g.s.act==18,"重试还原本场配置")
	await tap(KEY_F9)
	check(g.p.tech==5 and g.p.inner==2 and g.s.act==18,"实盘恢复武学配置")
	await tap(KEY_K)
	await click("row:3")
	await click("equip:2")
	await click("reprise")
	check(app.page=="play" and g.p.skill==4 and g.p.tech==5 and g.fight.special_name()=="六脉神剑" and g.p.rage==100,"带自选武学重新开战")
	manual=false
	await tap(KEY_V)
	await ticks(58)
	manual=true
	check(g.s.combat_log.get("指劲命中",0)>=3 and g.p.combo>1,"六脉神剑逐道命中连击")
	await tap(KEY_TAB)
	check(app.sub==3,"新场景目录")
	await shoot("*G1-三战")
	await click("scene:20")
	manual=false
	await tap(KEY_V)
	await ticks(66)
	manual=true
	check(g.s.combat_log.get("掌浪命中",0)>5 and g.s.beat==1,"V 实机破阵")
	await tap(KEY_T)
	manual=false
	await tap(KEY_Y)
	await frames(4)
	check(g.s.tick==0 and g.s.arrows.size()==10,"换招时首轮弩箭等待首次出手")
	check(g.fight.special_kind()=="vortex","Y 轮换当前掌法")
	await tap(KEY_Z)
	await ticks(13)
	manual=true
	check(g.p.shell>0. and g.p.rage==40.,"Z 消耗 60 怒护体")
	await tap(KEY_TAB)
	await click("scene:19")
	manual=false
	await press(KEY_SHIFT)
	await press(KEY_W)
	await tap(KEY_SPACE)
	await ticks(75)
	await press(KEY_W,false)
	await press(KEY_SHIFT,false)
	manual=true
	check(g.p.pos.y>=4. and g.s.combat_log.get("直上",0)>0,"Shift W 空格正面直上")
	await tap(KEY_T)
	check(g.p.pos.y==0 and g.s.scene==19 and g.p.rage==100,"T 重新挑战")
	for scene in [20,18,19]:
		app.start(scene,false)
		await frames()
		var roof_turn=false
		var first=false
		var second=false
		var finish=-1
		for i in range(390 if scene==19 else 96):
			var act={"rage":i==5}
			if scene==19:
				if g.p.pos.z<=-47.35:roof_turn=true
				act={"yaw":PI*.5 if roof_turn else 0.,"axis":Vector2(0,1),"jump":i==0,"run":true}
				if g.p.pos.x>24. and not first:
					act.jump=true
					first=true
				if g.p.pos.x>36. and not second:
					act.jump=true
					second=true
				if g.s.beat==3:
					if finish<0:finish=i
					var d=g.n.gang0.pos-g.p.pos
					act={"yaw":atan2(d.x,-d.z),"rage":finish==i}
			g.step(act)
			await get_tree().process_frame
			var mark=""
			var thumb=false
			if scene==20 and i in [13,39,50,64,78]:
				mark="破阵"
				thumb=i==64
			if scene==18 and i in [5,26,49,68]:
				mark="酒楼"
				thumb=i==26
			if scene==19 and (i in [27,56,122,171,220,252] or (finish>=0 and i-finish in [18,27])):
				mark="追杀"
				thumb=finish>=0 and i-finish==18
			if mark!="":
				await shoot("*G"+str(scene)+"-"+mark+str(i))
				if thumb and app.opts.has("thumbs"):
					app.hud.show_hud=false
					await shoot("封面"+str(scene),scene)
					app.hud.show_hud=true
		if scene==19:check(g.p.pos.y>4. and g.p.ground,"飞仙借力落稳对侧屋顶")
		print("SCENE ",scene," ",g.p.pos," ",g.s.beat," ",g.s.combat_log," ",finish)
		check(g.s.combat_log.has({18:"万剑归宗",19:"天外飞仙",20:"降龙十八掌"}[scene]),"实机释放独门招式 "+str(scene))
	if app.opts.has("thumbs"):app.hud.load_previews()
	app.title()
	await shoot("*G0-入场")
