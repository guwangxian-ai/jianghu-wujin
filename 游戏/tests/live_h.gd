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
	if host.opts.has("benchmark"):await benchmark()
	elif host.opts.get("verify")=="resume":
		await frames()
		await click("continue")
		check(g.s.scene==0 and g.p.school_h==0 and app.page=="play","重启读回自由档")
		app.load_slot(1)
		# Returning from the rooftop to the title autowrites the practice slot.
		check(g.s.scene==19 and g.p.school_h==0 and g.p.rage==30 and g.s.tick==0,"重启读回雨夜自动档")
		app.load_slot(1,true)
		check(g.s.scene==20 and g.p.school_h==1 and g.s.practice_full and g.p.rage==100 and g.s.tick==0,"重启读回盾阵备份")
	elif host.opts.has("verify"):await controls()
	elif host.opts.get("probe")=="replay":await replay()
	else:await composition()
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
		file=output+"/截图/%02d.jpg"%preview
		check(img.save_jpg(file,.91)==OK,name)
	else:check(img.save_png(file)==OK,name)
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
	await frames(4)
	check(app.page=="title","标题")
	await shoot("*H0-标题")
	await tap(KEY_ENTER)
	check(app.page=="choose" and app.pending_scene==21,"醉月楼入口")
	await tap(KEY_D)
	await shoot("*H1-练习")
	await tap(KEY_ENTER)
	check(g.s.scene==21 and g.s.drill==1 and g.p.school_h==0 and g.s.tick==0,"单挑就绪")
	manual=false
	await tap(KEY_2)
	await tap(KEY_Y)
	check(g.p.skill==3 and g.s.tick==0,"等待中禁止换派")
	mouse_button(MOUSE_BUTTON_LEFT,true)
	mouse_button(MOUSE_BUTTON_LEFT,false)
	await ticks(7)
	check(g.s.stats.attack==1,"短点按仅一次")
	for next in [11,25]:
		if g.s.tick<next:await ticks(next-g.s.tick)
		mouse_button(MOUSE_BUTTON_LEFT,true)
		mouse_button(MOUSE_BUTTON_LEFT,false)
		await ticks(2)
	await ticks(10)
	check(g.s.combat_log.get("最长真连",0)==3 and g.s.stats.attack==3,"三次独立点按出三招")
	await shoot("*H2-键鼠三连")
	await tap(KEY_K)
	await tap(KEY_2)
	await click("back")
	check(app.page=="play" and g.p.skill==3,"战中查招只读")
	await tap(KEY_T)
	check(g.s.tick==0 and g.s.drill==1,"恢复同场")
	await tap(KEY_F4)
	check(app.view.h_view==1,"正面机位")
	await tap(KEY_F4)
	await tap(KEY_F4)
	await tap(KEY_TAB)
	await click("scene:20")
	await click("browse:1")
	await tap(KEY_F)
	await shoot("*H1-选派")
	await click("enter")
	check(g.s.scene==20 and g.p.school_h==1 and g.p.rage==100 and g.s.tick==0,"满怒演练")
	await tap(KEY_K)
	await shoot("*H1-招谱")
	await tap(KEY_K)
	await tap(KEY_V)
	await ticks(17)
	mouse_button(MOUSE_BUTTON_LEFT,true)
	mouse_button(MOUSE_BUTTON_LEFT,false)
	await ticks(6)
	check(g.p.rage<100 and g.p.h_move=="P14","键鼠送掌")
	await tap(KEY_F5)
	check(app.record.exists(1),"试玩存档")
	await tap(KEY_T)
	await tap(KEY_F9)
	check(g.s.scene==20 and g.p.school_h==1 and g.p.rage<100,"读取送掌存档")
	await tap(KEY_T)
	check(g.s.tick==0 and g.p.rage==100 and not g.s.arrows.is_empty(),"读档后重试保留开局")
	await tap(KEY_ESCAPE)
	await click("options")
	await click("opt:reduce_flash")
	await click("opt:clean_fx")
	await click("opt:contact_audio")
	check(not g.config.contact_audio and g.config.audio,"单独关闭受击音")
	await shoot("*H4-设置")
	check(g.config.reduce_flash and g.config.clean_fx,"降低闪光与特效")
	await click("defaults")
	await tap(KEY_ESCAPE)
	await click("title")
	await click("new")
	await tap(KEY_3)
	await tap(KEY_ENTER)
	check(g.s.scene==0 and g.p.school_h==2,"自由江湖选派")
	await tap(KEY_K)
	await click("browse:0")
	await click("commit")
	check(g.p.school_h==0 and app.page=="play","醉月楼改修")
	await tap(KEY_F5)
	check(app.record.exists(0),"自由档独立")
	await tap(KEY_F1)
	await shoot("*H1-帮助")
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	await click("title")
	await tap(KEY_2)
	await tap(KEY_ENTER)
	check(g.s.scene==19 and g.s.tick==0 and g.p.rage==30,"雨夜起跑")
	await press(KEY_SHIFT)
	await press(KEY_W)
	await ticks(13)
	await tap(KEY_SPACE)
	for _i in range(115):
		await ticks(1)
		if g.p.ground and g.p.pos.y>=4.7:break
	print("直上录像 ",g.s.tick," ",g.p.pos," ",g.p.yaw," ",g.p.wall," ",g.s.combat_log)
	check(g.p.ground and g.p.pos.y>=4.7 and g.s.combat_log.get("翻檐",0)>0,"键鼠正面登楼")
	await shoot("*H5-直上落檐")
	await press(KEY_W,false)
	await press(KEY_SHIFT,false)
	await tap(KEY_T)
	check(g.s.tick==0 and g.p.pos.y<1.,"T 重试雨夜")
	await tap(KEY_ESCAPE)
	await click("title")
	await click("continue")
	check(g.s.scene==0 and g.p.school_h==0,"读回自由江湖")
	var f=FileAccess.open(output+"/日志/H实机键鼠.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(report,"\t"))
	f.close()
func sample_input(scene,k,school=0):
	if scene==20:
		return {"rage":k==1,"attack":(g.frame_pause<=0. and g.s.tick+1 in [17,33]) or (k>90 and k%20<2),"axis":Vector2.UP*-1 if k>66 else Vector2.ZERO,"run":k>65}
	if scene==19:
		var d=g.n.gang0.pos-g.p.pos
		var chase=g.p.pos.distance_to(g.n.gang0.pos)>1.85
		var yaw=(0. if g.p.pos.z> -47.35 and g.p.pos.x<23. else PI*.5) if chase and g.p.pos.x<40 else atan2(d.x,-d.z)
		var leap=k==12 or (g.p.ground and ((g.p.pos.x>24. and g.p.pos.x<26.) or (g.p.pos.x>36. and g.p.pos.x<38.)))
		return {"yaw":yaw,"run":chase,"axis":Vector2(0,1) if chase else Vector2.ZERO,"jump":leap,"attack":k==213 or (k>247 and k%19==3)}
	if scene==18:
		if g.s.practice_full:
			var t=g.s.tick+1
			if g.frame_pause>0:return {}
			if school==2:
				return {"rage":t==1,"attack":t in [2,12,21],"axis":Vector2.RIGHT if t==12 else (Vector2.UP if t==21 else (Vector2.DOWN if t==2 else Vector2.ZERO))}
			return {"rage":t==1,"attack":t in [37,50]}
		var a=g.n.gang0
		var d=a.pos-g.p.pos
		return {"yaw":atan2(d.x,-d.z),"attack":k%22<2 or k in [12,24],"guard":k%78>64,"axis":Vector2(0,1) if d.length()>1.72 else Vector2.ZERO}
	return {"attack":k in [0,13,26]}
func composition():
	await frames()
	await shoot("*H0-标题")
	for a in [[21,0,1,0,[6,9,21,37]],[21,0,2,1,[7]],[21,0,3,2,[8]],[21,0,4,0,[9]],[21,1,1,2,[8]],[21,2,1,1,[8]],[18,0,0,0,[38,44,47,54,59,64]],[18,2,0,0,[7,14,22,25,33,38]],[19,0,0,0,[27,138,210]],[20,1,0,0,[16,24,32,36,45,52,61]]]:
		app.start(a[0],false,a[1],a[0] in [18,20],a[2])
		app.view.h_view=a[3]
		await frames(2)
		var name="H%d-%d-%d-"%[a[0],a[1],a[2]]
		for k in range(a[4][-1]+1):
			g.step(sample_input(a[0],k,a[1]))
			await get_tree().process_frame
			if k in a[4]:
				print(name,k," ",g.p.h_move," ",g.p.h_frame," ",g.p.get("h_prompt")," ",g.p.pos)
				await shoot("*"+name+str(k))
				if (a[0]==21 and a[1]==0 and a[2]==1 and k==6) or (a[0]==18 and a[1]==0 and k==44) or (a[0]==19 and k==138) or (a[0]==20 and k==36):
					app.hud.show_hud=false
					await shoot("preview "+name,a[0])
					app.hud.show_hud=true
		print("LOG ",g.s.combat_log)
		if a[0] in [18,20]:
			var logbook=g.s.combat_log
			var enough=logbook.get("命中",0)>=[1,2,3][a[1]]
			if a[1]==0:enough=enough and logbook.get("截招",0)>0 and g.p.h_move=="S15"
			if a[1]==1:enough=enough and logbook.get("截箭",0)>0 and logbook.get("手动连击",0)==2
			if a[1]==2:enough=enough and g.p.h_move=="L16"
			check(enough,"手动绝招 "+g.H_NAMES[a[1]])
	# Extra camera samples. The following takes have no HUD, hit text, music, shake or sword trails.
	var settings=g.config.duplicate()
	g.config.clean_fx=true
	g.config.shake=false
	g.config.fov=false
	g.config.audio=false
	for drill in [1,2,3,4]:
		app.start(21,false,0,false,drill)
		app.view.h_view=2
		app.hud.show_hud=false
		await frames(3)
		for k in range(25):
			g.step({"attack":k==0})
			await get_tree().process_frame
			if k in [4,8,19]:await shoot("*对照-%d-%02d"%[drill,k])
		check(g.s.h_trace.size()>0 and g.s.h_trace[0].result==["","直击","被挡","挥空","被反制"][drill],"关闭特效后判定 "+str(drill))
	g.config=settings
	app.hud.show_hud=true
func actor_count():
	var count=0
	for a in g.n.values():
		if a.active and a.hp>0.:count+=1
	return count
func replay():
	var file=FileAccess.open(output+"/日志/全程帧耗.csv",FileAccess.WRITE)
	file.store_csv_line(["scene","school","input","tick","ms","blocked","active","hp","move"])
	var all_rows=[]
	Engine.max_fps=120
	for scene in [18,19,20,21]:
		for school in range(3):
			var path=output+"/回放/win_%d_%d.json"%[scene,school]
			if not FileAccess.file_exists(path):
				check(false,path)
				continue
			var data=JSON.parse_string(FileAccess.get_file_as_string(path))
			app.start(scene,false,school)
			var k=0
			var worst=0
			var peak=0
			var blocked=0
			var worst_frame=0
			var spikes=0
			var times=[]
			var replay_frames=PackedStringArray()
			await frames(3)
			var t=Time.get_ticks_usec()
			for raw in data:
				if raw.has("axis"):raw.axis=Vector2(raw.axis[0],raw.axis[1])
				g.step(raw)
				k+=1
				await get_tree().process_frame
				var stamp=Time.get_ticks_usec()
				var usec=stamp-t
				t=stamp
				if usec>worst:
					worst=usec
					worst_frame=k
				if usec>50000:spikes+=1
				times.append(usec*.001)
				var active=actor_count()
				peak=maxi(active,peak)
				var hidden=not g.land.clear(app.view.cam.position,g.p.pos+Vector3.UP*1.21)
				if hidden:blocked+=1
				replay_frames.append("%d,%d,%d,%d,%.3f,%d,%d,%.1f,%s"%[scene,school,k,g.s.tick,usec*.001,int(hidden),active,g.p.hp,g.p.h_move])
				if g.s.complete:break
			times.sort()
			file.store_string("\n".join(replay_frames)+"\n")
			file.flush()
			var row={"scene":scene,"school":school,"frames":k,"p95_ms":percentile(times,.95),"max_ms":worst*.001,"worst_frame":worst_frame,"over50":spikes,"peak_active":peak,"static_peak_mib":Performance.get_monitor(Performance.MEMORY_STATIC_MAX)/1048576.,"blocked_frames":blocked,"combat":g.s.combat_log,"win":g.s.complete}
			all_rows.append(row)
			check(g.s.complete,"战斗 %d %d  重放 %d 步  最差 %.1fms  遮挡 %d"%[scene,school,k,worst*.001,blocked])
			await shoot("*通关-%d-%d"%[scene,school])
	file.close()
	var report_file=FileAccess.open(output+"/日志/全程帧耗.json",FileAccess.WRITE)
	report_file.store_string(JSON.stringify(all_rows,"\t"))
	report_file.close()

func percentile(data,quantile):
	return data[clampi(ceili(data.size()*quantile)-1,0,data.size()-1)]
func benchmark():
	var quick=true
	var warm=2. if quick else 30.
	var duration=(6. if quick else 60.)
	var runs=3
	var prefix=app.opts.get("label","baseline" if quick else "perf")
	var path=output+"/日志/"+prefix
	var summary=FileAccess.open(path+".csv",FileAccess.WRITE)
	summary.store_csv_line(["scene","pass","width","height","seconds","frames","median_ms","p95_ms","max_ms","over50","static_peak_mib","gpu_mib","pathfinds","obstructed_frames","render_calls","blocked_torso_frames","occlusion_events","attack_frames","min_hp","peak_active"])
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
	var list=[9,10,11]
	names.append_array(["街头","酒楼拔剑","雨夜追杀","一掌破阵"])
	for idx in list:
		var scene=idx+9
		app.start(scene,false,1 if scene==20 else 0,scene==20)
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
				var peak_active=0
				var hidden=false
				var nav=g.land.nav_calls
				var period=warm if thermal else duration
				while now-started<period*1000000:
					var need=int((now-started)*60./1000000.)+1
					while step<need:
						var k=step%540
						if k==0 and step>0:
							g.restore(initial)
						g.step(sample_input(scene,k))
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
						peak_active=maxi(peak_active,actor_count())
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
						g.land.nav_calls-nav,obstructed,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),blocked,spells,attacks,lowest,peak_active]
					print("BENCH ",row)
					print("H FIGHT ",g.s.combat_log)
					check(percentile(times,.95)<=16.67 and spikes==0,"P95≤16.67 ms 且无 50ms 以上尖峰 "+names[idx])
					var strings=PackedStringArray()
					for elem in row:strings.append(str(elem))
					summary.store_csv_line(strings)
					summary.flush()
	summary.close()
	data_log.close()
	check(width==1920 and height==1080,"1920x1080 rendering")

