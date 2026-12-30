extends "res://core/system.gd"
const LABELS={"robbery":"夺镖","mistake":"持袋待查","assault":"伤人","resist":"袭差","trespass":"闯禁地","escape":"劫狱","thievery":"窃物","damage":"毁物","horse":"夺马"}
const WATCH=["marshal","palace","jailer"]
func officer(a):return a.role in WATCH
func sees(a,point,ignore_fov=false,height=1.16):
	if not ready_person(a) or a.stun>.12:return false
	var v=point-a.pos
	var limit=g.tune.sight
	if s.fog>.5 and absf(a.pos.x-60.)<30.:limit*=.54
	if v.length_squared()>limit*limit:return false
	var d=flat(v)
	if not ignore_fov and d.length_squared()>.85 and d.normalized().dot(a.face)<.573576:return false
	var head=a.pos+UP*1.56
	return land.clear(head,point+UP*height) or (height>.75 and land.clear(head,point+UP*(height+.38)))
func sees_bag(a):
	var b=s.bag
	if b.status=="done":return false
	return sees(a,b.pos,false,.06)
func can_identify(a,point):
	var light_limit=g.tune.identify
	if s.phase>=2 and not g.sky.near_light(point):light_limit=4.1
	if s.fog>.5:light_limit*=.71
	if p.wear and not a.familiar:light_limit*=.5
	if p.stealth:light_limit*=.72
	return a.pos.distance_squared_to(point)<=light_limit*light_limit
func guard_sight():
	for id in g.people.officers:
		if sees(n[id],p.pos):return true
	return false
func noise(origin,radius,kind):
	if kind!="step":
		s.last_noise=origin
		s.echoes.append([origin,kind,s.time])
		if s.echoes.size()>9:s.echoes.pop_front()
	for a in n.values():
		if not a.active or a.down>0. or (a.pos-origin).length_squared()>radius*radius:continue
		if a.role in ["soldier","duelist","brawler","patient","spectator"]:continue
		if not g.sky.hearing(origin,a.pos,radius,kind):continue
		if a.intent in ["pursue","recover","escape","fight","report"] and kind=="step":continue
		if kind=="step" and not officer(a) and a.role!="escort":continue
		a.heard=origin
		a.listening=1.45 if kind=="step" else 3.25
		if kind!="step" or officer(a):face(a,origin)
		if officer(a) and a.intent!="pursue" and (kind!="step" or a.role=="palace"):
			a.intent="inspect"
			a.clue=origin
			a.clue_age=0.
			a.alert=maxf(.12,a.alert)
		if kind in ["hit","bag","theft"] and a.role=="villager":
			# Curious onlookers keep their distance. Witnesses still get to report.
			if kind=="hit" and s.brawl_engaged and a.report=="" and a.pos.distance_squared_to(origin)>36.:
				a.intent="spectate"
			else:
				a.flee=2.8
				a.danger=origin
func incident(kind,pos,level=1,victim="",case_key=""):
	if s.brawl==1 and kind in ["damage","assault","resist"]:s.market_harm=true
	var key=case_key
	if key=="":
		if kind in ["robbery","mistake"]:key=kind+str(s.journey)
		elif kind in ["escape","trespass","thievery"]:key=kind+str(s.day)
		else:key=kind+victim+":"+str(s.tick/180)
	if s.cases.has(key):return key
	s.incident+=1
	var data={"key":key,"kind":kind,"pos":pos,"level":level,"time":s.time,"victim":victim,"known":false,
		"clear":false,"paid":false,"observers":{},"origin":"","id":s.incident}
	s.cases[key]=data
	s.pending.append(key)
	log_it("事发",LABELS.get(kind,kind)+"  "+key)
	noise(pos,12.,"hit" if kind in ["assault","resist","damage"] else "theft")
	return key
func clue_to(a,point):
	if a.intent!="pursue":
		a.intent="inspect"
		a.clue=point
		a.clue_age=0.
		a.listening=4.3
		face(a,point)
func confirm(key,origin,where):
	if not s.cases.has(key):return
	var item=s.cases[key]
	if item.clear or item.paid or item.known:return
	item.known=true
	item.origin=origin
	s.charges[key]=item.level
	s.warrant=maxi(item.level,mini(5,s.warrant+1)) if s.warrant>0 else item.level
	s.warrant=clampi(s.warrant,1,5)
	s.heat=s.warrant
	s.lost=0.
	s.last_seen=where
	s.seen_by=origin
	if item.kind=="robbery" and origin in ["esc1","esc2"]:s.cart.recognized=true
	if item.kind in ["assault","resist","damage"] and not (item.kind=="damage" and item.victim=="inn"):
		g.story.reputation(-1,LABELS[item.kind]+"被指认")
	log_it("指认",key+"  证人 "+origin+"  "+str(s.heat)+" 级")
	info("官差  ·  "+LABELS.get(item.kind,item.kind)+"，站住！",3.,2)
	sound("alarm",where)
	send_watch(where)
func reinforce(dt):
	# The whistle brings a real patrolling marshal from the nearest available
	# post. Without continuous sight there is no target to relay.
	if s.watch_called or s.heat<2 or p.combat<=0.:
		s.watch_time=0.
		return
	s.watch_time+=dt
	if s.watch_time<5.5:return
	s.watch_called=true
	var nearest=""
	var best=INF
	for id in g.people.officers:
		var a=n[id]
		if a.role!="marshal" or a.intent=="pursue" or not ready_person(a):continue
		var d=a.pos.distance_squared_to(s.last_seen)
		if d<best:best=d;nearest=id
	if nearest=="":return
	var guard=n[nearest]
	guard.intent="pursue"
	guard.clue=s.last_seen
	guard.clue_age=0.
	guard.flank=true
	guard.alert=1.
	guard.path=PackedVector2Array()
	guard.refresh=0.
	sound("alarm",s.last_seen)
	info("巡哨响起  ·  "+guard.title+"正赶来增援。",2.6,2)
	log_it("增援",guard.title+"奉令合围")
func send_watch(where):
	land.sync(s)
	var remaining=[0,1,2,3,4,6][s.heat]
	var pool=[]
	for id in g.people.officers:
		var a=n[id]
		if not ready_person(a):continue
		var val=a.pos.distance_to(where)
		if a.role!="marshal" and val>34.:continue
		if id=="roof_guard" and s.heat>=3:val-=360.
		if id=="chief" and s.heat>=4:val-=360.
		pool.append([val,id])
	pool.sort_custom(func(a,b):return a[0]<b[0])
	for i in range(mini(remaining,pool.size())):
		var a=n[pool[i][1]]
		a.intent="pursue"
		a.clue=where
		a.clue_age=0.
		a.flank=i%2==1
		a.alert=1.
		a.path=PackedVector2Array()
func clear_mistake():
	var key="mistake"+str(s.journey)
	if not s.cases.has(key):return
	s.cases[key].clear=true
	s.charges.erase(key)
	for a in n.values():
		if a.report==key:a.report="";a.talk=0.
	reassess()
	log_it("澄清",key)
	info("镖师作证  ·  持袋误认已清。",3.,1)
func reassess():
	var value=0
	for key in s.charges:
		value=mini(5,maxi(value+1,s.charges[key]))
	s.warrant=value
	if s.heat>0:s.heat=value
	if value==0:stand_down()
	else:land.sync(s)
func stand_down():
	for id in g.people.officers:
		var a=n[id]
		a.intent="patrol"
		a.alert=0.
		a.look=0.
		a.clue=Vector3.INF
		a.listening=0.
		a.attack=""
		a.attacking=false
	s.heat=0
	s.watch_time=0.
	s.watch_called=false
	s.lost=0.
	land.sync(s)
func observe(dt):
	for k in range(s.pending.size()-1,-1,-1):
		var key=s.pending[k]
		var item=s.cases[key]
		if item.clear or item.known or item.paid or s.time-item.time>2.5:
			s.pending.remove_at(k)
			continue
		for a in n.values():
			if not ready_person(a) or a.role in ["thief","bandit","duelist","soldier","patient","brawler","spectator","friend","receiver","fake"]:continue
			if a.pos.distance_squared_to(item.pos)>400.:continue
			var prior=item.observers.get(a.id,[0.,0.,false])
			if not prior[2] and not sees(a,item.pos):
				prior[0]=0.
				item.observers[a.id]=prior
				continue
			prior[0]+=dt
			var id_ok=sees(a,p.pos) and can_identify(a,p.pos)
			if id_ok:prior[1]+=dt
			else:prior[1]=0.
			if prior[0]>=.349:prior[2]=true
			item.observers[a.id]=prior
			if not prior[2]:continue
			var certain=prior[1]>=.799 or (id_ok and a.pos.distance_to(p.pos)<2.35 and prior[1]>=.349)
			if a.role=="escort" and certain and item.kind=="robbery":s.cart.recognized=true
			if certain:a.familiar=true
			if officer(a):
				clue_to(a,item.pos)
				if certain:
					confirm(key,a.id,p.pos)
					break
			elif a.report=="" or a.report==key:
				if a.report=="":
					a.report=key
					a.talk=0.
					a.identified=false
					a.report_at=item.pos
				if certain:
					a.identified=true
					a.report_at=p.pos
				if a.role not in ["escort","vendor","inn"]:a.intent="report"
func nearest_watch(a):
	var best=INF
	var id=""
	for key in g.people.officers:
		var guard=n[key]
		if not ready_person(guard):continue
		var d=a.pos.distance_squared_to(guard.pos)
		if d<best:best=d;id=key
	return id
func talk_to_guard(a,dt):
	var key=a.report
	if key=="" or not s.cases.has(key):return
	var item=s.cases[key]
	if item.clear or item.paid or item.known or s.time-item.time>64.:
		a.report=""
		a.talk=0.
		if a.intent=="report":a.intent="home"
		return
	var id=nearest_watch(a)
	if id=="":return
	var guard=n[id]
	a.to_guard=id
	if a.pos.distance_to(guard.pos)<=2.1 and land.clear(a.pos+UP*1.3,guard.pos+UP*1.3) and a.down<=0. and a.stun<=0. and a.flee<=0.:
		a.talk+=dt
		guard.listening=1.5
		face(guard,a.pos)
		if a.talk>=.999:
			s.reports.append([key,a.id,a.identified,a.report_at,s.tick])
			if s.reports.size()>80:s.reports.pop_front()
			if a.identified:confirm(key,a.id,a.report_at)
			else:clue_to(guard,a.report_at)
			log_it("口述",key+"  "+a.id+"  "+str(a.identified))
			a.report=""
			a.intent="home" if not a.role=="escort" else "watch"
			a.talk=0.
	else:a.talk=0.
func restrict_area(a,dt):
	var palace=p.pos.x>129. and p.pos.x<173. and -p.pos.z>59. and -p.pos.z<99.
	var jail=p.pos.x>124. and p.pos.x<154. and p.pos.z>3. and p.pos.z<27.
	if (a.role=="palace" and palace) or (a.role=="jailer" and jail and not s.gate_safe):
		if sees(a,p.pos,false,.76 if p.stealth else 1.21):
			var rate=1. if g.sky.near_light(p.pos) or s.phase<2 else .49
			if p.stealth:rate*=.52
			if p.wear and not a.familiar:rate*=.4
			a.alert=minf(1.,a.alert+dt*rate)
			if a.alert>.29:
				clue_to(a,p.pos)
				a.intent="inspect"
			if a.alert>=.99 and can_identify(a,p.pos):
				var key=incident("trespass",p.pos,2)
				confirm(key,a.id,p.pos)
				return
			return
	a.alert=maxf(0.,a.alert-dt*.31)
func step():
	if s.tick%3!=0:return
	var dt=3.*STEP
	if not s.pending.is_empty():observe(dt)
	for a in n.values():
		if a.report!="":talk_to_guard(a,dt)
	var detected=false
	for id in g.people.officers:
		var a=n[id]
		if not ready_person(a):continue
		if a.role in ["palace","jailer"] and a.intent!="pursue":restrict_area(a,dt)
		if s.heat>0 and a.intent=="pursue":
			if sees(a,p.pos,false,.72 if p.stealth else 1.18):
				if p.wear and not a.familiar and a.pos.distance_to(p.pos)>5.:continue
				a.clue=p.pos
				a.clue_age=0.
				a.familiar=true
				s.last_seen=p.pos
				s.seen_by=a.id
				detected=true
			elif s.climate==5 and not s.tracks.is_empty() and a.clue_age>.55:
				for j in range(s.tracks.size()-1,-1,-1):
					var trace=s.tracks[j]
					if trace[3]=="hero" and trace[0].distance_to(a.pos)<6. and sees(a,trace[0],false,.12):
						a.clue=trace[0]
						break
		elif s.heat==0 and s.warrant>0 and p.life<=0.:
			if sees(a,p.pos) and can_identify(a,p.pos):
				a.look+=dt
				if a.look>=.8:
					s.heat=s.warrant
					s.last_seen=p.pos
					s.lost=0.
					send_watch(p.pos)
					info("旧案被认出，捕快追来了。",3.,2)
					sound("alarm",a.pos)
					break
			else:a.look=0.
	if s.heat>0:
		if detected:
			reinforce(dt)
			s.lost=0.
			for id in g.people.officers:
				var a=n[id]
				if a.intent=="pursue" and a.pos.distance_to(s.last_seen)<24.:a.clue=s.last_seen
		else:
			s.watch_time=0.
			s.lost+=dt
		if s.lost>=18.:
			s.escape_count+=1
			stand_down()
			log_it("脱身","旧案 "+str(s.warrant))
			info("追兵散去  ·  旧案仍在，熟人认得你。",3.,1)
			if s.scene==2:g.done("无影  ·  甩开屋顶追兵")
func settle():
	for key in s.charges:s.cases[key].paid=true
	s.charges.clear()
	s.warrant=0
	stand_down()
func fall():
	if p.hp>0.:return
	if s.duel or s.spar:
		g.story.end_duel(false)
		return
	if s.act in [18,19,21]:g.story.end_act(false)
	elif s.brawl==1:
		g.people.close_brawl()
		log_it("果摊","冲突结束  ·  可回去找阿杏")
	var detained=false
	if s.heat>0:
		for key in g.people.officers:
			var a=n[key]
			if ready_person(a) and a.pos.distance_to(p.pos)<5.2 and sees(a,p.pos,true):detained=true
	if g.bag_held():g.cargo.drop("hero",true)
	if p.load!="":g.story.put_down()
	if p.ride:g.story.dismount()
	if detained:
		g.pay(-mini(5,s.cash),"收押罚金")
		s.arrests+=1
		settle()
		p.pos=at(86,42)
		info("东岗获释  ·  当场案号已处置。",4.)
		log_it("被捕",str(s.arrests))
	else:
		p.pos=at(28,28)
		stand_down()
		info("在醉月楼醒来  ·  城里的一切还在继续。",4.)
		log_it("救起")
	p.hp=80.
	p.qi=85.
	p.energy=100.
	p.poise=60.
	p.life=7.
	p.vel=Vector3.ZERO
	p.push=Vector3.ZERO
	p.hang=false
	p.wall=-1
	g.fight.reset_chain(true)
	p.stun=0.
	p.down=0.
	p.combat=0.
	p.lock=""
	p.face=Vector3.FORWARD
	p.yaw=0.
	p.pitch=.2
	p.station=""
	p.safe=p.pos
	g.motion.sample_floor()
	g.reset_input()
	if s.battle==1:g.story.battle_end(false)


func sees_bag_from_hero():
	if s.bag.status=="done" or p.pos.distance_squared_to(s.bag.pos)>19.*19.:return false
	return land.clear(p.pos+UP*1.45,s.bag.pos+UP*.12)
func listen_points():
	# Sound gives a bearing and a category, never a witness name or exact distance.
	var result=[]
	var effects={"hit":"打斗","metal":"铁器","bag":"落银","theft":"呼喊","dart":"飞石"}
	for k in range(s.echoes.size()-1,-1,-1):
		var e=s.echoes[k]
		if s.time-e[2]>2.4:break
		if p.pos.distance_squared_to(e[0])>1. and p.pos.distance_squared_to(e[0])<22.*22.:
			result.append([e[0],effects.get(e[1],"响动")])
	if not s.cart.gone and s.cart.speed>0. and p.pos.distance_squared_to(s.cart.pos)<33.*33.:result.append([s.cart.pos,"镖铃"])
	for ship in [s.skiff,s.ferry,s.passage]:
		if ship.get("on",true) and ship.speed>0. and p.pos.distance_squared_to(ship.pos)<24.*24. and p.pos.distance_to(ship.pos)>1.25:result.append([ship.pos,"桨声"])
	if s.brawl==1 and s.act==0 and p.pos.distance_to(at(40,36))<20.:result.append([at(40,36),"争吵"])
	if s.brother=="ground" and p.pos.distance_to(n.brother.pos)<19.:result.append([n.brother.pos,"呼救"])
	for a in n.values():
		if a.active and a.down<=0. and a.speed>.6 and g.sky.hearing(a.pos,p.pos,18.,"step") and p.pos.distance_to(a.pos)>1.:
			result.append([a.pos,"脚步"])
	return result
