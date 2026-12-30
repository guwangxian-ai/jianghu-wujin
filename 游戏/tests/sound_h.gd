extends "res://tests/sound_check.gd"
## A real game input drives the pose and publishes the result. Observe the
## streams assigned by the regular mixer and capture only the game audio bus.
const Pose=preload("res://view/h_pose.gd")
const DT=1./60.
const BUTTON={"tap":["attack"],"up":["attack"]}
var cases=[]
var log_rows=[]
var bone_check={}
var checks=0
func verify(ok,topic):
	checks+=1
	super.verify(ok,topic)
func bones():
	var n=0
	var gap=0.
	var blade=0.
	for prefix in ["S","P","L"]:
		for i in range(1,17):
			for side in [-1.,1.]:
				for t in range(37):
					var p=Pose.sample(prefix+str(i),t,10,4,37,side)
					var shoulder=p.center+p.torso*Vector3(.239,.494,0.)
					var hip=p.center+Vector3(.113,0.,0.)
					for span in [[hip,p.knee,.445],[p.knee,p.ankle,.426],[shoulder,p.elbow,.304],[p.elbow,p.wrist,.3]]:
						gap=maxf(gap,absf(span[0].distance_to(span[1])-span[2]))
					if prefix=="S":blade=maxf(blade,absf(p.root.distance_to(p.tip)-Pose.BLADE))
					n+=1
	bone_check={"samples":n,"max_joint_error_m":gap,"max_blade_error_m":blade}
	verify(n==3552 and gap<.002 and blade<.0005,"动作采样与肢段长度")
func listen(frame):
	var start=sound.head
	sound.update(g,DT,false)
	while start!=sound.head:
		var v=sound.voices[start]
		log_rows.append({"tick":g.s.tick,"frame":frame,"key":sound.samples.find_key(v.stream),"pitch":v.pitch_scale})
		start=(start+1)%sound.voices.size()
func events(key):
	return log_rows.filter(func(row):return row.key==key)
func trial(school,drill,enabled=true):
	g.setup(21,271207,school,false,drill)
	g.config.contact_audio=enabled
	# Palm and leg variants use a stationary target for a common distance.
	if school>0:
		g.n.gang0.pos=g.p.pos+g.forward()*1.34
		g.n.gang0.stun=5.
		g.n.gang0.guard=false
	g.sounds.clear()
	await clear_bed()
	log_rows=[]
	var stop=0
	var tip_gap=-1.
	for frame in range(18):
		await physics_frame
		var now=g.s.tick
		g.step(BUTTON if frame==0 else {})
		if g.s.tick==now:stop+=1
		listen(frame)
		if tip_gap<0. and school==0 and g.p.h_meta.has("point"):
			var end=g.p.pos+Pose.local_frame(g.p)*Pose.visual(g.p,g.s.tick).tip
			tip_gap=end.distance_to(g.p.h_meta.point)
	var topic=["剑","掌","腿"][school]+["","直击","被挡","挥空","被反制"][drill]+("" if enabled else "关闭受击音")
	var mix=await read_level(topic,.19)
	var contact=g.s.h_trace[0] if g.s.h_trace else {"tick":-1,"result":"无"}
	var wind=events("sword" if school==0 else "swing")
	var expected=[] if not enabled or drill==3 else [["","slash" if school==0 else "hit","guard","","parry"][drill]]
	var actual=log_rows.filter(func(row):return row.key in ["slash","hit","guard","parry","heavy","boom","crack","hurt"]).map(func(row):return row.key)
	verify(contact.result==["","直击","被挡","挥空","被反制"][drill],topic+" 判定")
	verify(wind.size()==1 and wind[0].tick<contact.tick,topic+" 风声先于接触")
	verify(actual==expected and (not expected or events(expected[0])[0].tick==contact.tick),topic+" 接触主音")
	verify(stop==[0,2 if school==0 else 3,3,0,6][drill],topic+" 冻结步数")
	verify(mix.peak>.01,topic+" 混音有声")
	var wood=events("wood")
	if drill==1 and enabled:
		verify(wood.size()==1 and wood[0].tick==contact.tick+3 and wood[0].frame>=events(expected[0])[0].frame+stop+3,topic+" 停顿后退步")
		if school==0:verify(tip_gap>=0. and tip_gap<.025,topic+" 首刺剑尖距离")
		else:verify(events("hit").size()==1 and (events("hit")[0].pitch<.95 if school==1 else events("hit")[0].pitch>1.07),topic+" 掌腿音高区间")
	else:verify(wood.is_empty(),topic+" 无额外退步")
	var result={"name":topic,"contact":contact.result,"step":contact.tick,"pause":stop,"tip_gap_m":tip_gap,"voices":log_rows,"hp":g.n.gang0.hp}
	cases.append(result)
	print("CASE ",result)
	return result
func fixture():
	# Isolate crowded events from movement, then mute midway through a tail.
	g.setup(19,271207,1)
	g.p.pos.y=5.
	g.config.contact_audio=true
	g.sounds.clear()
	await clear_bed()
	log_rows=[]
	g.s.tick=60
	for k in ["hit","heavy","heavy","crash"]:g.sounds.append([k,g.p.pos])
	listen(0)
	verify(events("heavy").size()==1 and not events("hit") and not events("crash"),"同帧多人取一重音")
	verify(sound.wake.size()==2,"碎物与瓦片余音已排队")
	for frame in range(1,6):
		g.s.tick+=1
		listen(frame)
	verify(events("crash").size()==1 and events("crash")[0].tick==62 and events("tile").size()==1 and events("tile")[0].tick==63,"碎物和瓦片的先后")
	cases.append({"name":"同帧碰撞夹具","voices":log_rows})
	await clear_bed()
	g.s.tick=100
	g.p.pos=g.at(28.,32.)
	g.sounds=[["heavy",g.p.pos]]
	log_rows=[]
	listen(0)
	await create_timer(.09).timeout
	g.config.contact_audio=false
	listen(1)
	await create_timer(.12).timeout
	tap.clear_buffer()
	g.s.tick+=5
	for k in ["heavy","guard","hit","parry","hurt","slash","clash","boom"]:g.sounds.append([k,g.p.pos])
	listen(2)
	var quiet=await read_level("中途关闭受击音")
	verify(log_rows.size()==1 and sound.wake.is_empty() and quiet.peak<.001,"关闭受击音切断尾音并清空退步")
	g.sounds=[["foot",g.p.pos]]
	listen(3)
	var foot=await read_level("保留普通脚步")
	verify(foot.peak>.005 and events("foot").size()==1,"关受击音保留普通脚步")
	g.config.contact_audio=true
	g.sounds=[["parry",g.p.pos]]
	listen(4)
	var enabled=await read_level("恢复精准招架音")
	verify(enabled.peak>.05 and events("parry").size()==1,"恢复受击音")
	cases.append({"name":"切换和复原夹具","voices":log_rows})
	await clear_bed()
	g.setup(20,271207,1,true)
	g.p.pos=g.at(42.,40.)
	g.sky.force(2,300.)
	g.sounds.clear()
	# Start from settled rain instead of measuring within its fade-in.
	for i in range(120):sound.update(g,DT,false)
	var base=sound.rain.volume_db
	g.sounds=[["dragon",g.p.pos]]
	sound.update(g,.1,false)
	var damp=sound.rain.volume_db
	var palm=await read_level("雨中送掌")
	verify(sound.long_voice.stream==sound.samples.dragon and base-damp>8. and palm.peak>.05,"掌风长声道和环境压低")
	for i in range(120):sound.update(g,DT,false)
	verify(absf(sound.rain.volume_db-base)<.2,"雨声恢复")
	cases.append({"name":"掌风夹具","rain_db":[base,damp,sound.rain.volume_db]})
func run():
	g=Game.new()
	root.add_child(g)
	sound=Bank.new()
	root.add_child(sound)
	tap=AudioEffectCapture.new()
	tap.buffer_length=2.
	var index=AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,tap)
	sound.build()
	bones()
	var normal=await trial(0,1)
	for drill in [2,3,4]:await trial(0,drill)
	for school in [1,2]:await trial(school,1)
	var muted=await trial(0,1,false)
	verify(normal.hp==muted.hp and normal.step==muted.step and normal.pause==muted.pause,"静音不改伤害和判定")
	await fixture()
	sound.shutdown()
	AudioServer.remove_bus_effect(0,index)
	await create_timer(.39).timeout
	sound.free()
	g.free()
	await process_frame
	var data={"build":Game.BUILD,"driver":AudioServer.get_driver_name(),"sample_rate":AudioServer.get_mix_rate(),"poses":bone_check,
		"cases":cases,"mixer":samples,"checks":checks,"errors":errors}
	var path=out.path_join("日志")
	DirAccess.make_dir_recursive_absolute(path)
	var f=FileAccess.open(path.path_join("H受击音.json"),FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data,"\t"))
		f.close()
	else:errors.append("无法写入 H受击音.json")
	print("H SOUND ",checks," checks, ",samples.size()," mix windows, ",errors.size()," failed")
	quit(0 if errors.is_empty() else 1)
