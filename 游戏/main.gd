extends Node3D
## Main scene & menu routing. The simulation itself has no input polling or rendering dependencies.
const Game=preload("res://core/game.gd")
const Records=preload("res://core/record.gd")
const Keys=preload("res://core/keys.gd")
const Stage=preload("res://view/stage.gd")
const Audio=preload("res://view/audio.gd")
const Guide=preload("res://ui/guide.gd")
const HUD=preload("res://ui/interface.gd")
var game
var record
var keys=Keys.new()
var view
var hud
var guide
var audio
var page="title"
var sub=0
var selection=0
var keyboard=true
var binding=""
var in_session=false
var history=[]
var status=""
var status_time=0.
var slots=[]
var confirm_title=""
var confirm_body=""
var confirmed_action=""
var yaw=0.
var pitch=.22
var initialized=false
var in_test=false
var controller
var opts={}
var last_drawn=-1
var transition=0
var last_motion=0
var font
var heading
var diagnostics={}
var capture_mouse=true
var screenshot_root=""
var pending_scene=-1
var choose_school=0
var choose_drill=0
var choose_full=false
var quick_pending=false
var last_cursor=Vector2.INF
var passed={}
var completion_seen=false
var slow_step=false
func _ready():
	get_tree().auto_accept_quit=false
	for arg in OS.get_cmdline_user_args():
		var key=arg.trim_prefix("--")
		var parts=key.split("=",true,1)
		opts[parts[0]]=parts[1] if parts.size()>1 else "1"
	in_test=opts.has("verify") or opts.has("probe") or opts.has("benchmark")
	if in_test:capture_mouse=false
	if opts.has("size"):
		var z=opts.size.split("x")
		if z.size()==2:get_window().size=Vector2i(int(z[0]),int(z[1]))
	screenshot_root=opts.get("out",ProjectSettings.globalize_path("res://../验收"))
	var test_path=screenshot_root+"/运行测试/会话-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())+"/"
	if opts.has("persist-test") and in_test:test_path=screenshot_root+"/运行测试/跨进程-"+str(int(opts["persist-test"]))+"/"
	record=Records.new(test_path if in_test else "user://")
	if in_test:
		for destination in ["/日志","/截图"]:DirAccess.make_dir_recursive_absolute(screenshot_root+destination)
	game=Game.new()
	add_child(game)
	game.setup()
	var settings=record.settings()
	if settings.has("config"):
		for k in game.config:
			if k in settings.config and typeof(settings.config[k])==typeof(game.config[k]):game.config[k]=settings.config[k]
	keys.restore(settings.get("keys",{}))
	passed=record.marks()
	guide=Guide.new(self)
	if DisplayServer.get_name()=="headless":
		print("江湖无禁 ",game.BUILD," · ",game.land.blocks.size()," solids. Use tests/ for headless runs.")
		get_tree().quit()
		return
	font=SystemFont.new()
	font.font_names=PackedStringArray(["PingFang SC","Heiti SC","Microsoft YaHei","Noto Sans CJK SC","Source Han Sans CN"])
	font.font_weight=500
	heading=SystemFont.new()
	heading.font_names=PackedStringArray(["Songti SC","STSong","Kaiti SC","Noto Serif CJK SC","STHeiti","PingFang SC"])
	heading.font_weight=700
	view=Stage.new()
	add_child(view)
	view.build(game,font)
	var canvas=CanvasLayer.new()
	add_child(canvas)
	hud=HUD.new()
	canvas.add_child(hud)
	hud.build(self,font,heading)
	hud.load_previews()
	audio=Audio.new()
	add_child(audio)
	if not opts.has("quiet"):audio.build()
	if opts.has("quickfight"):
		quickfight()
	elif opts.has("scene"):
		start(clampi(int(opts.scene),0,game.Routes.LIST.size()-1),false,clampi(int(opts.get("school","0")),0,2),opts.has("full"),int(opts.get("drill","0")))
	else:title()
	initialized=true
	print("江湖无禁   ",game.BUILD,"  ·  ",DisplayServer.get_name(),"  ·  ",RenderingServer.get_video_adapter_name(),"  ·  ",get_window().size)
	if in_test and ResourceLoader.exists("res://tests/live_h.gd"):
		controller=load("res://tests/live_h.gd").new()
		add_child(controller)
		controller.call_deferred("run",self)
func keyname(id):return keys.name_for(id)
func keys_in(line):
	var label=line
	for key in keys.bindings:
		if "{"+key+"}" in label:label=label.replace("{"+key+"}",keys.name_for(key))
	return label
func flash(t,secs=2.45):
	status=t
	status_time=secs
func capture():
	if not capture_mouse:return
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if page=="play" else Input.MOUSE_MODE_VISIBLE
	last_motion=Time.get_ticks_msec()
func clear_buttons():
	keys.clear()
	slow_step=false
	if game:game.reset_input()
func set_page(value,tab=0,focus=0):
	if value in ["choose","trials","title"]:status_time=0.
	page=value
	sub=tab
	selection=focus
	keyboard=true
	binding=""
	transition+=1
	if page=="load":read_slots()
	clear_buttons()
	capture()
	if hud:hud.queue_redraw()
func menu(value,tab=0):
	history.append([page,sub,selection])
	set_page(value,tab)
func back():
	if binding!="":binding="";return
	if page=="title":return
	if page=="dialog":
		game.life.close()
		play()
		return
	if not history.is_empty():
		var prev=history.pop_back()
		set_page(prev[0],prev[1],prev[2])
		return
	if in_session:play()
	else:title()
func title():
	in_session=false
	history=[]
	game.setup(0)
	game.p.pos=game.at(21,48,5.12)
	game.p.face=Vector3(.998,0.,.03).normalized()
	game.p.yaw=1.61
	game.p.ground=true
	game.p.under=-1
	game.p.vel=Vector3.ZERO
	game.s.clock=220.
	game.sounds.clear()
	view.pose(.016,true,true)
	set_page("title")
func play():
	history=[]
	in_session=true
	yaw=game.p.yaw
	pitch=game.p.pitch
	set_page("play")
func start(i,autosave=true,school=0,full=false,drill=0):
	if autosave and in_session and game.s.scene==0 and i!=0:
		if not save_now(false):return
	game.setup(i,271207,school,full,drill)
	view.h_view=0
	completion_seen=false
	hud.show_hud=true
	view.pose(.016,true)
	last_drawn=-1
	status_time=0.
	play()
func quickfight(school=0):
	if in_session and game.s.scene==0 and not save_now(false):return
	start(8,false,school)
	game.story.quick_fight()
	game.initial=game.snapshot()
	yaw=game.p.yaw
	pitch=game.p.pitch
	view.pose(.016,true)
func prompt(title_text,detail,next):
	confirm_title=title_text
	confirm_body=detail
	confirmed_action=next
	menu("confirm")
func read_slots():
	slots=[]
	for i in range(2):
		var d=record.load_game(i)
		var a={}
		if not d.is_empty():
			a.scene=game.Routes.LIST[d.s.scene][0]+"    ·    "+game.land.district(d.p.pos)
			a.date=d.get("saved_time","")
			a.info="第 %d 天  /  %d 文  /  %d 份收据"%[d.s.day,d.s.cash,d.s.deals.size()]
		slots.append(a)
func save_now(visible_note=true):
	if not in_session:return false
	var ok=record.save(game)
	if visible_note or not ok:
		flash(("自由江湖已保存" if game.s.scene==0 else "试玩已单独保存") if ok else record.error)
	return ok
func load_slot(slot,backup=false):
	var d=record.load_game(slot,backup)
	if d.is_empty():
		flash(record.error)
		return
	game.setup(d.s.scene,d.s.seed,d.p.school_h,d.s.practice_full,d.s.drill)
	view.h_view=0
	if d.s.get("quick_fight",false):
		game.story.quick_fight()
		game.initial=game.snapshot()
	game.restore(d)
	completion_seen=false
	view.pose(.016,true)
	play()
	flash("已回到"+game.land.district(game.p.pos) if record.error=="" else record.error)
func save_settings():
	if not record.save_settings(game.config,keys.bindings):flash(record.error)
func fullscreen():
	var win=get_window()
	win.mode=Window.MODE_WINDOWED if win.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else Window.MODE_FULLSCREEN
func quit_game():
	if in_session and not in_test:
		if not save_now(false):
			prompt("本次进度未能保存",record.error+"。仍要退出吗？","force_quit")
			return
	finish()
func finish(code=0):
	initialized=false
	if capture_mouse:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	audio.shutdown()
	# The audio mixer retires playbacks on its own clock. Keep processing frames
	# after stop(), even when a slow capture inflated this frame’s delta.
	var deadline=Time.get_ticks_msec()+360
	while Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	get_tree().quit(code)
func open_scene(i):
	if i==0 and record.exists(0):
		if in_session and game.s.scene==0:play();return
		load_slot(0)
	else:choose(i)
func choose(i,quick=false):
	pending_scene=i
	choose_school=game.p.school_h if in_session else (1 if i in [6,20] else (2 if i==19 else 0))
	choose_drill=0
	choose_full=false
	quick_pending=quick
	menu("choose")
	selection=1+choose_school
func launch_choice():
	if page!="choose" or pending_scene<0:return
	if quick_pending:quickfight(choose_school)
	else:start(pending_scene,true,choose_school,choose_full,choose_drill)
func set_option(k):
	if k=="scale":game.config.scale=1.13 if game.config.scale<1.05 else 1.
	elif k=="look":
		var values=[.65,1.,1.35,1.8]
		game.config.look=values[(values.find(game.config.look)+1)%4]
	else:game.config[k]=not game.config[k]
	if k=="audio" and not game.config.audio and audio.active:audio.mute()
	save_settings()
	view.pose(.016,true,not in_session)
func action(id):
	if id=="":return
	if audio:audio.play("select",Vector3.INF,game)
	var parts=id.split(":",true,1)
	var arg=parts[1] if parts.size()>1 else ""
	var i=int(arg)
	match parts[0]:
		"yes":action(confirmed_action)
		"back":back()
		"full":fullscreen()
		"quit":quit_game()
		"force_quit":finish()
		"quickfight":choose(8,true)
		"new":
			if record.exists(0):prompt("重开自由江湖？","开始后，下次保存将把原进度移到备份。场景试玩不会影响自由江湖。","fresh")
			else:choose(0)
		"fresh":choose(0)
		"continue":load_slot(0)
		"title":
			if in_session and not save_now(false):return
			title()
		"retry":
			if game.s.tour!=0:
				game.course.start()
				view.pose(.016,true)
				play()
			elif game.s.scene>0:
				game.retry()
				completion_seen=false
				view.pose(.016,true)
				play()
		"scene":open_scene(i)
		"pause","help","options","keys","book","load":menu(parts[0])
		"arts":
			menu("arts",game.p.school_h)
			selection=1+sub
		"browse":
			if page=="arts" and i in [0,1,2]:
				sub=i
				selection=1+i
			elif page=="choose" and i in [0,1,2]:
				choose_school=i
				selection=1+i
		"commit":
			if page!="arts":return
			if game.change_school(sub):
				play()
				flash("改修  "+game.H_NAMES[sub])
			else:flash("脱战后在醉月楼或归燕武馆改修")
		"enter":launch_choice()
		"full_anger":
			if page=="choose" and pending_scene in [18,19,20,22]:choose_full=not choose_full
		"drill":
			if page=="choose" and pending_scene==21:choose_drill=posmod(i,game.DRILLS.size())
		"equip","reprise":return
		"trials":
			menu("trials",3 if in_session and game.s.scene>=18 else 0)
			selection=5
		"weather":
			if arg=="":menu("weather")
			elif game.s.scene>0:
				game.sky.force(i,260.)
				game.story.on_weather()
				game.land.sync(game.s)
				play()
		"map":
			var best=INF
			var near=0
			for j in range(guide.SPOTS.size()):
				var a=guide.SPOTS[j]
				var d=game.p.pos.distance_to(game.at(a[2],a[3]))
				if d<best:near=j;best=d
			menu("map",near)
		"travel":
			if guide.travel(sub):
				view.pose(.016,true)
				play()
		"pin":
			game.s.lead=""
			game.pin=guide.SPOTS[sub][1]
			game.config.nav=true
			play()
			flash("标记了"+guide.SPOTS[sub][0])
		"spot":sub=i
		"category":sub=i;selection=5
		"sheet","sheetprev":
			sub=posmod(sub+(-1 if id=="sheetprev" else 1),3)
			selection=2 if sub==1 else 1
		"track":
			var active=game.s.lead==arg
			game.s.lead="" if active else arg
			game.pin=""
			if not active:game.config.nav=true
			play()
			flash("已取消追踪" if active else "已追踪，随时可在江湖簿更换")
		"unpin":
			game.s.lead=""
			game.pin=""
			play()
			flash("已清除标记，随心游历")
		"save":save_now()
		"loadslot","backup":load_slot(i,parts[0]=="backup")
		"bind":binding=arg;keyboard=true
		"opt":set_option(arg)
		"default_keys":keys.reset();save_settings();flash("已恢复默认按键")
		"defaults":
			var defaults=Game.new()
			game.config=defaults.config.duplicate()
			defaults.free()
			save_settings()
			flash("已恢复默认设置")
		"answer":
			game.life.choose(arg)
			if game.dialog.is_empty():play()
			else:set_page("dialog")
		"cell":game.life.play_square(i);selection=0
		"export":
			var result=record.export_trace(game)
			flash("测试记录已保存到本地存档目录。" if result!="" else "导出失败",4.)
		"phase":
			if game.s.scene>0:
				game.sky.set_clock(i*720.+98.)
				game.land.sync(game.s)
				play()
		"flood":
			if game.s.scene>0:
				var state=1 if game.s.flood else (2 if game.s.lowwater else 0)
				game.s.lowwater=state==1
				game.s.flood=state==0
				game.land.sync(game.s)
				play()
func _notification(what):
	if not initialized:return
	if what==NOTIFICATION_WM_CLOSE_REQUEST:quit_game()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT and not in_test:
		if page=="play":menu("pause")
		keys.clear()
func _input(event):
	if not initialized:return
	if event is InputEventKey and event.echo:return
	if event is InputEventMouseMotion:
		if page=="play":
			if Time.get_ticks_msec()-last_motion>55:
				yaw=wrapf(yaw+event.relative.x*.00336*game.config.look,-PI,PI)
				pitch=clampf(pitch+event.relative.y*.00298*game.config.look*(-1. if game.config.invert else 1.),-.62,1.12)
		else:
			if last_cursor.distance_squared_to(event.position)>4.:
				keyboard=false
				last_cursor=event.position
			hud.queue_redraw()
		return
	if not (event is InputEventKey or event is InputEventMouseButton):return
	var code=keys.code(event)
	if binding!="":
		if event.pressed:
			if code!=KEY_ESCAPE:
				keys.assign(binding,code)
				save_settings()
				flash("已更新按键")
			binding=""
			hud.queue_redraw()
		return
	if event.pressed and code==KEY_ESCAPE:
		if page=="play":menu("pause")
		else:back()
		return
	if event.pressed and code==keys.bindings.full:fullscreen();return
	if page=="title" and event is InputEventKey and event.pressed and code>=KEY_1 and code<=KEY_5:
		open_scene(18+code-KEY_1)
		return
	if page=="title" and event is InputEventKey and event.pressed and code==keys.bindings.rage:
		action("quickfight")
		return
	if page=="play":
		if event is InputEventMouseButton and capture_mouse and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:capture();return
		var key=keys.feed(event)
		match key:
			"help","map","book","trials","arts":action(key)
			"save":save_now()
			"load":load_slot(0 if game.s.scene==0 else 1)
			"retry":action("retry")
			"toggle":hud.show_hud=not hud.show_hud
			"debug":game.debug=not game.debug
			"angle":
				if game.s.scene==21:
					view.h_view=(view.h_view+1)%3
					view.pose(.016,true)
					flash(["随身机位","正面机位","侧面机位"][view.h_view],1.1)
		return
	if not event.pressed:return
	if event is InputEventMouseButton:
		keyboard=false
		if event.button_index==MOUSE_BUTTON_LEFT:action(hud.action_at(event.position))
		if event.button_index==MOUSE_BUTTON_RIGHT:back()
	else:
		keyboard=true
		if page=="dialog" and code>=KEY_1 and code<=KEY_9:
			var i=code-KEY_1
			if game.dialog.kind=="board":action("cell:"+str(i))
			elif i<game.dialog.actions.size():action("answer:"+game.dialog.actions[i][1])
		elif page in ["map","book","trials","help","arts"] and keys.bindings.get(page,0)==code:back()
		elif page=="title" and code in [keys.bindings.help,keys.bindings.trials]:action(keys.bindings.find_key(code))
		elif page in ["choose","arts"] and code in [KEY_LEFT,KEY_RIGHT,KEY_1,KEY_2,KEY_3]:
			var old=choose_school if page=="choose" else sub
			var k=posmod(old+(1 if code==KEY_RIGHT else -1),3) if code in [KEY_LEFT,KEY_RIGHT] else code-KEY_1
			action("browse:"+str(k))
		elif page=="choose" and code==KEY_F:action("full_anger")
		elif page=="choose" and code==KEY_D:action("drill:"+str(choose_drill+1))
		elif page=="choose" and code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and selection in [1,2,3]:
			choose_school=selection-1
			launch_choice()
		elif page=="book" and code in [KEY_LEFT,KEY_RIGHT]:action("sheetprev" if code==KEY_LEFT else "sheet")
		elif page=="trials" and code in [KEY_LEFT,KEY_RIGHT]:
			sub=posmod(sub+(-1 if code==KEY_LEFT else 1),hud.CATEGORIES.size())
			selection=5
		elif page=="map" and code in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			sub=posmod(sub+{KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-2,KEY_DOWN:2}[code],guide.SPOTS.size())
			selection=1+guide.SPOTS.size()+sub
		elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			if page=="map":action("travel")
			else:action(hud.chosen())
		elif code in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT,KEY_TAB] and hud.buttons.size()>0:
			var amount=-1 if code in [KEY_LEFT,KEY_UP] else 1
			if page=="trials" and selection<5 and code==KEY_DOWN:selection=5
			else:selection=posmod(selection+amount,hud.buttons.size())
	hud.queue_redraw()
func _physics_process(dt):
	if not initialized or page!="play" or (controller and controller.manual):return
	# Let the player read the first exchange. The opening arrow volley and the
	# inn ambush start on a movement or combat input, including a quick click.
	if game.s.tick==0 and game.s.act in [18,19,20,21]:
		var start_now=false
		for key in ["f","b","left","right","jump","attack","guard","rage","point","pull","evade","interact"]:
			if keys.taps.has(key) or keys.down.has(key):start_now=true
		if not start_now:
			if keys.taps.has("lock") and game.s.act in [18,19,21]:
				game.p.lock="" if game.p.lock!="" else "gang0"
			keys.discard()
			game.p.yaw=yaw
			game.p.pitch=pitch
			view.pose(dt)
			return
	var axis=0.
	var tilt=0.
	for pair in [[KEY_LEFT,-1.],[KEY_RIGHT,1.]]:
		if Input.is_physical_key_pressed(pair[0]) and not pair[0] in keys.bindings.values():axis+=pair[1]
	for pair in [[KEY_UP,-1.],[KEY_DOWN,1.]]:
		if Input.is_physical_key_pressed(pair[0]) and not pair[0] in keys.bindings.values():tilt+=pair[1]
	yaw=wrapf(yaw+axis*dt*2.15,-PI,PI)
	pitch=clampf(pitch+tilt*dt*1.25,-.62,1.12)
	if game.p.lock!="" and game.n.has(game.p.lock) and not keys.down.has("backview"):
		var dir=game.n[game.p.lock].pos-game.p.pos
		yaw=lerp_angle(yaw,atan2(dir.x,-dir.z),.19)
	# During hit stop keep both press and release edges queued. A quick click must survive the pause.
	game.step(keys.poll(yaw,pitch))
	if game.time_lapse():
		var limit=Time.get_ticks_usec()+6500
		var cap=200
		while game.time_lapse() and Time.get_ticks_usec()<limit and cap>0:
			game.step({})
			cap-=1
		if game.time_lapse():
			game.sounds.clear()
			game.effects.clear()
	if game.p.yaw!=yaw:yaw=game.p.yaw
	if game.p.pitch!=pitch:pitch=game.p.pitch
	if game.s.scene>0 and game.s.complete and not completion_seen:
		completion_seen=true
		if game.s.scene not in passed and not game.s.practice_full and game.s.drill==0:
			passed[game.s.scene]=game.Routes.LIST[game.s.scene][0]
			if not record.write_blob("trials.cfg",passed):flash("场景已达成，记录未能写入")
	if game.need_save and not in_test:
		game.need_save=false
		save_now(false)
	if not game.dialog.is_empty():set_page("dialog")
func _process(dt):
	if not initialized:return
	var refresh=status_time>0.
	status_time=maxf(0.,status_time-dt)
	if page=="play" or not in_session:
		if page=="title":
			view.title_tick(dt)
		elif page=="play":
			if last_drawn!=game.s.tick or view.prev_scene!=game.loaded_count:
				view.pose(minf(.05,dt))
				last_drawn=game.s.tick
			elif game.frame_pause>0.:view.freeze(minf(.05,dt))
		refresh=true
	if refresh:hud.queue_redraw()
	audio.update(game,dt,page!="play")
