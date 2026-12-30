extends "res://core/system.gd"
## The calendar advances in simulation seconds. Sheltering is sampled at the listener's feet.
func force(kind,duration=230.,phase=-1):
	s.climate=kind
	s.change=s.time+duration
	s.next_climate=0 if kind!=0 else 1
	s.rain=1. if kind in [2,6] else 0.
	s.fog=1. if kind==3 else 0.
	s.precip=1. if kind==5 else s.rain
	s.wind=1. if kind in [4,6] else .23
	s.thunder=s.time+5.4
	if phase>=0:
		s.clock=phase*720.+96.
		s.phase=phase
	land.sync(s)
func forecast():
	if s.climate in [2,3,4,5,6]:return 0
	if s.climate==0:return 1
	if s.season==3 and g.rng.randf()<.72:return 5
	# Forecast the start of the next interval, not the moment we draw it.
	# Mist must have two minutes to gather before noon.
	var then=fposmod(s.clock+maxf(0.,s.change-s.time),2880.)
	if then<600. and g.rng.randf()<.4:return 3
	# Dry spells reopen the low crossing. A front already announced carries
	# across dawn and still counts towards the next day's river level.
	if s.flood or s.season==2:
		var roll=g.rng.randf()
		if not s.rain_used and roll<(.05 if s.season==2 else .12):return 2
		return 4 if roll<.56 else 0
	if s.rain_used:return g.rng.randi_range(0,1)*4
	return [0,2,2,4,6][g.rng.randi_range(0,4)]
func change_weather():
	var old=s.climate
	var target=s.next_climate
	if target==3 and s.phase!=0:target=1
	var period=g.rng.randf_range(180.,300.)
	if target==3:period=minf(period,720.-s.clock)
	force(target,period)
	if target in [2,6]:s.rain_used=true
	if old==0:s.rain_used=false
	s.next_climate=forecast()
	log_it("天象",g.Routes.WEATHER[old]+" → "+g.Routes.WEATHER[target])
	g.story.on_weather()
func set_clock(t):
	var old_phase=s.phase
	s.clock=t
	if s.clock>=2880.:
		s.clock=fmod(s.clock,2880.)
		s.day+=1
		var was_high=s.flood
		var was_low=s.lowwater
		s.season=int((s.day-1)/3)%4
		s.flood=s.next_day_flood
		s.lowwater=not s.flood and s.season==2
		s.next_day_flood=false
		s.storm_total=0.
		s.gathered=[]
		g.story.next_day()
		if s.lowwater and not was_low:
			info("秋水落了  ·  钓台北面的浅滩可以步行过河。",6.,1)
		elif was_high and not s.flood:
			info("水势已退  ·  南栈道重新通行。",5.,1)
		elif was_low and not s.flood and not s.lowwater:
			info("河水漫过浅滩，南栈道和白石桥仍通。",5.,1)
		log_it("换日","第 %d 日"%s.day)
	s.phase=floori(s.clock/720.)
	if old_phase!=s.phase:
		land.sync(s)
		info("临川  ·  第 %d 日  %s"%[s.day,g.Routes.PHASE[s.phase]])
		sound("bell")
		log_it("时辰",g.Routes.PHASE[s.phase])
		g.story.on_weather()
func can_rest():
	return g.calm() and s.brother!="ground" and not s.medicine and s.mini=="" and s.rest_until<=0
func rest():
	if not can_rest():info("摆脱追逐、安置同伴和货物后再歇脚。");return
	# Let the ordinary simulation decide the current journey. Main batches ticks with a frame time budget.
	s.rest_until=s.tick+60*165
	s.rest_phase=s.phase
	g.reset_input()
	log_it("投宿","等第 %d 趟镖"%s.journey)
	if s.bag.status=="done":finish_rest()
func cancel_rest():
	s.rest_until=0
	s.rest_phase=-1
	info("已起身，街上仍有动静。")
func rest_step():
	if not g.calm() or p.hit>0. or p.stun>0.:
		cancel_rest()
		return
	if s.phase!=s.rest_phase or s.bag.status=="done" or s.tick>=s.rest_until:
		finish_rest()
func finish_rest():
	var already_crossed=s.phase!=s.rest_phase
	s.rest_until=0
	s.rest_phase=-1
	g.sounds.clear()
	g.effects.clear()
	g.notice.clear()
	if not already_crossed:
		g.story.pass_time()
		set_clock((s.phase+1)*720.+1.)
	s.wet=1. if s.rain>=.5 else 0.
	s.slip=s.wet>.5
	if s.scene!=13 and not already_crossed:change_weather()
	p.hp=100.
	p.energy=100.
	p.qi=100.
	s.awake=0.
	for a in n.values():
		if a.role in ["villager","vendor","witness"] and a.down>0.:a.hp=a.max_hp;a.down=0.
	g.record("歇脚",g.Routes.PHASE[s.phase])
	if s.scene==0:g.need_save=true
	info("歇脚出门  ·  "+g.Routes.PHASE[s.phase],3.,1)
func print_track(pos,dir,id):
	s.tracks.append([pos,dir,s.time,id])
	if s.tracks.size()>96:s.tracks.pop_front()
func step():
	set_clock(s.clock+STEP)
	s.awake+=STEP
	if s.scene==13:
		if s.tick==1:
			s.change=15.
			s.next_climate=2
			info("阵雨将至  ·  收布留木架",4.,1)
		if s.tick==900:
			force(2,40.)
			info("雨势渐强  ·  露天脚步难辨")
		if s.tick==3300:
			force(0,9999.)
			info("雨歇  ·  瓦片仍湿")
		if s.tick==8700:info("屋瓦已晾干，湿滑试跑记录仍在。")
	else:
		if s.change<=s.time:change_weather()
		elif absf(s.change-s.time-15.)<STEP*.5 and g.config.subs:info(g.Routes.WEATHER[s.next_climate]+"天将至  ·  十五秒",3.)
	var old=s.slip
	if s.rain>=.5:
		s.wet=minf(1.,s.wet+STEP/20.)
		s.storm_total+=STEP
		s.dry_time=0.
		if s.storm_total>148. and not s.next_day_flood:
			s.next_day_flood=true
			info("渡头水痕过线，明日南栈道将封。白石桥仍通。",5.)
	else:
		s.wet=maxf(0.,s.wet-STEP/90.)
		s.dry_time+=STEP
	if s.wet>=.599999:s.slip=true
	if s.wet<=.400001:s.slip=false
	if old!=s.slip:
		log_it("湿瓦",str(s.slip))
		if s.scene==13 or p.surface=="roof":info("琉璃瓦已湿，留出急停距离。" if s.slip else "瓦面恢复抓地。")
	s.roof_clock=move_toward(s.roof_clock,1.0 if s.rain>.5 or s.phase>=2 else 0.,STEP*.76)
	s.flash=maxf(0.,s.flash-STEP*2.5)
	if s.climate==6 and s.time>=s.thunder:
		s.flash=1.
		s.thunder=s.time+g.rng.randf_range(9.,23.)
		sound("thunder")
	var shift=fmod(s.clock,90.)<12. and s.phase>=2
	if shift!=s.shift_change:
		s.shift_change=shift
		land.sync(s)
		if close_to(at(151,85),33.):info("换岗  ·  行宫后门开启" if shift else "已换岗，后门落闩")
	if s.tracks.size()>0 and s.time-s.tracks[0][2]>36.:s.tracks.pop_front()
	for i in range(3):s.bamboo[i]=maxf(0.,s.bamboo[i]-STEP)
func hearing(origin,listener,radius,kind):
	if kind=="step" and s.rain>=.5 and not land.shelter(listener):radius*=.625
	return origin.distance_squared_to(listener)<=radius*radius
func near_light(v):
	for a in land.lanterns:
		if not a[1] in s.disabled_lamps and v.distance_squared_to(a[0])<30.25 and land.clear(a[0],v+UP):return true
	return false
func day_weight():
	var c=s.clock
	if c<120:return lerpf(.62,1.,c/120.)
	if c<1290.:return 1.
	if c<1540.:return lerpf(1.,.08,(c-1290.)/250.)
	if c>2770.:return lerpf(.08,.62,(c-2770.)/110.)
	return .08
func clock_string():
	var mins=int(fmod(s.clock*.5+360.,1440.))
	return "%02d:%02d"%[int(mins/60.),mins%60]
