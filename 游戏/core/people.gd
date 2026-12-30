extends "res://core/system.gd"
## Each actor follows its own path and its own observations. A distant patrol stays on the same clock.
const Tactics=preload("res://core/encounter_ai.gd")
var tactics
var officers=[]
var troops=[]
var active_attacks=0
var attacking_witness=false
func _init(game):
	super(game)
	tactics=Tactics.new(game)
	for a in n.values():
		if a.role in ["marshal","jailer","palace"]:officers.append(a.id)
		if a.role=="soldier":troops.append(a.id)
func person(id,title,role,x,y,yaw=0.,health=56.,h=0.):
	var loc=at(x,y,h)
	var a={"id":id,"title":title,"role":role,"pos":loc,"home":loc,"face":yaw_dir(yaw),"home_face":yaw_dir(yaw),
		"hp":float(health),"max_hp":float(health),"down":0.,"hit":0.,"stun":0.,"immune":0.,"poise":60.,"guard":false,
		"push":Vector3.ZERO,"vel":Vector3.ZERO,"stride":0.,"speed":0.,"active":true,"intent":"idle","familiar":false,
		"way":0,"path":PackedVector2Array(),"next":0,"refresh":0.,"destination":Vector3.INF,"target":"",
		"heard":Vector3.INF,"listening":0.,"look":0.,"flee":0.,"danger":loc,"idea":0.,"alert":0.,"clue":Vector3.INF,
		"clue_age":0.,"flank":false,"report":"","report_at":loc,"identified":false,"talk":0.,"to_guard":"",
		"attack":"","attacking":false,"wind":0.,"atk_t":0.,"rec":0.,"struck":false,"aim":Vector3.ZERO,
		"cool":.5+fmod(n.size()*.42,1.),"weapon":"sword","disarm":0.,"hold":0.,"order":n.size(),"last_step":0.,
		"tag":"","phase":0,"grace":0.,"leap":0.,"from":loc,"land_at":loc,"climb_at":0.,"wait":0.,"timer":0.}
	n[id]=a
	if role in ["marshal","jailer","palace"]:officers.append(id)
	if role=="soldier":troops.append(id)
	return a
func populate():
	person("esc1","前哨 · 段七","escort",10,41,1.57,84)
	person("esc2","镖师 · 罗成","escort",6,39,1.57,78)
	person("thief","蒙面客","thief",52,42,-1.57,48)
	person("guard1","巡捕 · 孟","marshal",88,40.8,-1.57,72)
	person("guard2","巡捕 · 高","marshal",42.8,41.9,1.57,72)
	person("roof_guard","飞捕 · 燕回","marshal",73,42,-1.57,90)
	person("chief","名捕 · 裴","marshal",86,43,-1.57,100)
	person("guard3","巡捕 · 孙","marshal",35,77,1.57,72)
	person("guard4","巡捕 · 林","marshal",115,44,-1.57,72)
	person("sentry1","提灯卫","palace",146,68,3.14,64)
	person("sentry2","值夜卫","palace",157,80,3.14,66)
	person("sentry3","后廊卫","palace",156,96,0,60)
	person("gaoler","狱吏","jailer",136,-9,0,64)
	person("gaoler2","狱卒","jailer",143,-13,0,64)
	person("vendor","果贩 · 阿杏","vendor",42.94,37.1,-1.1,38)
	person("inn","掌柜 · 沈娘","inn",31.55,31.4,-1.89,44)
	person("master","老师傅 · 魏九","master",25.35,33.6,2.53,94)
	person("clerk","伙计 · 小石","clerk",26.03,35.1,1.88,40)
	person("contact","接应 · 万三","receiver",95,12,-2.27)
	person("dispatcher","镖头 · 秦","guild",8,44.1,3.14,82)
	person("archivist","案牍 · 于","office",88.6,43.2,3.14)
	person("witness","证人 · 谢六","witness",130,19,4.5,60)
	person("blade","叶青","duelist",114,116,-1.57,78,1.68)
	person("brother","师兄 · 陆衡","patient",139,-18,0,76)
	person("abbot","住持","abbot",115,156.7,3.32,65)
	person("rescuer","山路茶翁","healer",107.5,142.43,1.57,40,6.46)
	person("ferryman","东渡船工","ferryman",73.6,95,-1.57)
	person("porter","码头脚夫","carrier",46,93.8,0.)
	person("doctor","郎中 · 何","doctor",44.2,97.,2.2)
	person("son","药童","apprentice",30.,102.2,3.14)
	person("fisher","渔家","fisher",52.65,75.2,3.14)
	person("smith","商行 · 周","trader",105,41.8,3.14)
	person("student","弟子 · 林生","student",20.7,64,3.14,64)
	person("fake","另一名红巾人","fake",47.2,89.5,3.14).active=false
	person("sailor","被困船工","friend",52,121,-1.57).active=false
	person("cartman","接应车夫","friend",137.2,3.,3.14).active=false
	for i in range(4):
		var a=person("gang"+str(i),"青衣帮众","brawler",39.6+1.3*i,39.65+(i%2)*1.4,3.14,40)
		a.active=false
		a.weapon="fist" if i%2==1 else "sword"
	for i in range(24):
		var col=i%6
		var row=int(i/6.)
		var a=person("troop"+str(i),"守阵","soldier",143+row*6,10.+col*3.8,-1.57,36.)
		a.active=false
		a.weapon="shield" if row%2==0 else "spear"
		if i==21:a.weapon="flag"
		a.title={"shield":"盾手","spear":"枪手","flag":"掌旗官"}[a.weapon]
		a.tag=str(i)
	for i in range(30):
		var a=person("local"+str(i),["过路人","挑夫","商贩","船客"][i%4],"villager",11.+fmod(i*13.1,96.),37.92+fmod(i*2.2,4.2),i*2.44,36)
		if i>=15:
			var loc=[[31.8,25.85],[30,21],[34,53],[27,55],[51,72],[74,98],[46,97],[108,42],[66,16],[89,12],[104,62],[130,52],[44,109],[9,38],[42,38]][i-15]
			a.pos=at(loc[0],loc[1])
			a.home=a.pos
		a.wait=fmod(i*1.83,5.)
		a.weapon="fist"
	for i in range(4,12):
		person("gang"+str(i),"刀客","brawler",27,34,3.14,40).active=false
	# Residents use a short local circuit even in rain. They never route to the city inn.
	for i in land.Region.STOPS.size():
		var st=land.Region.STOPS[i]
		for side in [-1,1]:
			var x=st[2]+side*3.
			var north=st[3]+(6. if side>0 else 1.7)
			if st[1]=="lake":x=26.+side*.92;north=-165+side*5.
			if st[1]=="reach":x=41.+side*2.5;north=225.-side*2.
			var v=at(x,north)
			var floor_y=land.ground(v,land.Region.relief(x,north)+.4)[0]
			var actor=person("station_%d_%d"%[i,side],["茶农","酒客","渔翁","山民","关客","樵夫","行脚客","摆渡人"][i],"villager",x,north,PI if side>0 else 0.,36.,floor_y)
			actor.active=s.scene==0
			actor.weapon="fist"
			actor.wait=.5+i*.32
			actor.tag="local"
func activate_brawl():
	if s.brawl==1:return
	s.brawl=1
	s.quick_fight=false
	s.brawl_engaged=s.scene==8
	s.market_harm=false
	deploy_gang(1)
	info("果贩被围  ·  可先找青衣头领讲和。" if s.brawl_engaged else "果贩被围  ·  可旁观、说和或出手。",3.8,2)
func deploy_gang(wave):
	s.wave=wave
	s.wave_due=0.
	s.morale=100
	s.routed=false
	s.volley_at=s.time+.85
	s.delay=s.time+98.
	# The four street positions are reused only after every fighter has left the first wave.
	var reserve=wave==2
	var lineup=["captain","","","assassin"]
	if reserve:lineup=["captain","brute","assassin","archer"]
	elif s.feud>0:
		lineup[1]="brute"
		if s.feud>1:lineup[2]="archer"
	var reinforcements=[at(46.,39.7),at(45.,41.35),at(48.,38.7),at(51.2,40.9)]
	var health=[68.,58.,38.,32.] if reserve else [52.,40.,44.,40.]
	var weapons={"captain":"sword","brute":"shield","assassin":"sword","archer":"bow"}
	var titles={"captain":"青衣头领","brute":"铁甲力士","assassin":"青衣快刺","archer":"青衣弓手"}
	for id in range(4):
		var a=n["gang"+str(id)]
		a.style=lineup[id]
		a.max_hp=health[id]+s.feud*3.
		a.title=titles.get(a.style,"青衣帮众")
		a.weapon=weapons.get(a.style,"fist" if id%2==1 else "sword")
		a.active=true
		a.hp=a.max_hp
		a.poise=60.
		a.pos=reinforcements[id] if reserve else a.home
		if reserve and p.pos.x>43.:a.pos.x-=16.
		face(a,p.pos)
		a.intent="watch"
		a.push=Vector3.ZERO
		a.vel=Vector3.ZERO
		a.guard=false
		a.path=PackedVector2Array()
		a.riposte=false
		a.beats=0
		a.morale_loss=0
		a.erase("retire_at")
		a.erase("launch")
		for key in ["hit","down","stun","hold","disarm","speed","immune","refresh","leap"]:a[key]=0.
		g.fight.cancel(a)
		a.cool=.64 if reserve and a.style=="archer" else (1.05 if s.quick_fight else 1.45)+id*.38
	if reserve:
		p.lock=""
		sound("bell",n.gang0.pos)
func join_brawl():
	if s.brawl!=1 or s.brawl_engaged:return
	s.brawl_engaged=true
	s.delay=s.time+98.
	log_it("护摊","出面迎战青衣帮")
	info("青衣帮应战  ·  小心别误伤摊主。",2.6,2)
func raid():
	s.raid_at=0.
	s.last_raid=s.day
	s.raid=true
	s.brawl=1
	s.brawl_engaged=true
	s.market_harm=false
	s.quick_fight=false
	deploy_gang(1)
	var entry=[at(27,37.9),at(29.,38.45),at(25.,26.2),at(30.,26.2)]
	for i in range(4):
		var a=n["gang"+str(i)]
		a.pos=entry[i]
		face(a,p.pos)
	p.combat=2.8
	sound("alarm",n.gang0.pos)
	log_it("寻仇","青衣帮堵住醉月楼前后门")
	info("青衣帮寻仇  ·  护住掌柜，别砸了桌子。",3.7,2)
func close_brawl(show_retreat=false):
	if s.brawl!=1:return
	s.brawl=2
	s.brawl_engaged=false
	s.raid=false
	s.wave_due=0.
	for i in range(12):
		var a=n["gang"+str(i)]
		g.fight.cancel(a)
		if show_retreat and a.active and a.hp<=0.:a.retire_at=s.time+1.5
		elif not show_retreat or a.intent not in ["yield","rout"]:a.active=false
		if p.lock==a.id:p.lock=""
func start_field(count=100):
	s.battle=1
	s.battle_time=0.
	s.soldiers=clampi(count,6,100)
	s.squads=[]
	s.squads.resize(ceili(s.soldiers/10.))
	s.squads.fill(100)
	s.squad_rout={}
	s.squad_flags={}
	s.witness_wait=false
	s.morale=100
	s.routed=false
	s.volley_at=s.time+1.6
	for i in range(troops.size(),s.soldiers):
		var reserve=person("troop"+str(i),"守阵","soldier",160,20,-1.57,36.)
		reserve.tag=str(i)
	s.flag=true
	s.formation=1
	n.witness.pos=at(133.1,18.65)
	n.witness.hp=60.
	n.witness.down=0.
	n.witness.stun=0.
	n.witness.immune=0.
	n.witness.push=Vector3.ZERO
	n.witness.poise=60.
	n.witness.active=true
	for i in range(troops.size()):
		var a=n[troops[i]]
		a.active=i<s.soldiers
		if s.soldiers>24:
			var row=int(i/10.)
			a.home=at(140.1+row*3.32,8.23+(i%10)*2.61+sin(row*1.8)*.345)
		else:a.home=at(143+floorf(i/6.)*6,10.+(i%6)*3.8)
		a.pos=a.home
		a.intent="line"
		a.attack=""
		a.attacking=false
		a.push=Vector3.ZERO
		a.vel=Vector3.ZERO
		a.stun=0.
		a.guard=false
		a.morale_loss=0
		a.erase("retire_at")
		a.erase("launch")
		a.disarm=0.
		a.immune=0.
		a.hold=0.
		a.hit=0.
		a.grace=0.
		a.cool=.76+fmod(float(i)*.143,1.45)
		a.face=Vector3.LEFT
		a.path=PackedVector2Array()
		a.refresh=0.
		a.down=0.
		a.poise=60.
		a.weapon="flag" if i==s.soldiers-5 else ("shield" if int(i/(10. if s.soldiers>24 else 6.))%2==0 else "spear")
		a.style=""
		if a.weapon!="flag":
			if (s.soldiers>24 and i in [21,38,61,78]) or (s.soldiers==24 and i==13):
				a.weapon="bow"
				a.style="archer"
			elif a.weapon=="shield" and i%4==2:a.style="brute"
		a.title="重甲卫" if a.style=="brute" else {"shield":"盾手","spear":"枪手","flag":"掌旗官","bow":"弓手"}[a.weapon]
		a.max_hp=56. if a.style=="brute" else (30. if a.style=="archer" else 36.)
		a.hp=a.max_hp
	sound("bell",n.witness.pos)
	info("号令已下。护住谢六，穿过东门。",3.,2)
func direct(a,point,spd,dt):
	var dir=flat(point-a.pos)
	if dir.length_squared()<.0025:return false
	var d=dir.normalized()
	var target=a.pos+d*minf(spd*dt,dir.length())
	var surface=land.ground(target,a.pos.y+.4,.238)
	if surface[1]=="water" or (surface[0]-a.pos.y)> .41:return false
	target.y=surface[0]
	if not land.fits(target+UP*.13,.235,1.39):return false
	if a.listening<=0. or a.intent in ["pursue","recover","escape","fight","line","report"]:a.face=d
	a.pos=target
	a.speed=spd
	a.vel=d*spd
	a.stride+=spd*dt*2.8
	return true
func go(a,point,spd,dt,range_stop=.24):
	if not point.is_finite() or a.hold>0. or a.attacking or a.leap>0.:return
	if a.pos.y>=3. and g.search.leave_gallery(a,point,dt):return
	if absf(a.pos.z+117.)<3.15 and land.named.island.within(a.pos,.25) and not land.named.island.within(point,.25):
		a.isle_exit=1 if point.x>60. else -1
		return
	var distance=dist(a.pos,point)
	if distance<=range_stop:
		if distance>.03 and a.listening<=0.:face(a,point)
		return
	if distance<3.8 and (distance<.44 or land.trace(a.pos+UP*.85,point+UP*.85,.237)>.99) and direct(a,point,spd,dt):return
	if a.refresh<=0. and (a.destination.distance_squared_to(point)>2.25 or a.next>=a.path.size() or a.get("nav_rev",-1)!=land.revision or a.get("repick",0.)<s.time):
		a.nav_rev=land.revision
		a.repick=s.time+4.26
		a.destination=point
		a.path=land.route(a.pos,point)
		a.next=1 if a.path.size()>1 else 0
		a.refresh=.38+fmod(a.order*.354,.28)
	var target=point
	while a.next<a.path.size():
		var wp=a.path[a.next]
		target=Vector3(wp.x,0.,wp.y)
		if dist(a.pos,target)>.22:break
		a.repick=s.time+4.26
		a.next+=1
	if a.next>=a.path.size():target=point
	if not direct(a,target,spd,dt):
		if not direct(a,point,spd,dt):
			var dir=flat(target-a.pos).normalized()
			var swing=Vector3(-dir.z,0.,dir.x)
			if not direct(a,a.pos+swing,spd*.78,dt):direct(a,a.pos-swing,spd*.78,dt)
			a.refresh-=dt*.5
	if a.speed>3.2 and g.s.climate==5 and not land.shelter(a.pos) and s.time-a.last_step>.36:
		g.sky.print_track(a.pos,a.face,a.id)
		a.last_step=s.time
func jump_to(a,loc):
	if a.climb_at>0.:return
	a.leap=.68
	a.from=a.pos
	a.land_at=loc
	a.climb_at=1.03
	a.face=flat(loc-a.pos).normalized()
func rooftop(a,target,dt):
	if target.y<1.4 or a.pos.y>target.y-1.3:return false
	var best=INF
	var chosen=Vector3.INF
	for b in land.near(target):
		if not b.on or not b.within(target,.45) or absf(b.level(target)-target.y)>.75:continue
		for q in [Vector3(b.x1+.34,b.h,target.z),Vector3(b.x2-.34,b.h,target.z),Vector3(target.x,b.h,b.z1+.34),Vector3(target.x,b.h,b.z2-.34)]:
			q.y=b.level(q)
			var score=dist(q,a.pos)
			if score<best and land.fits(q,.21,1.5):best=score;chosen=q
	if chosen.is_finite() and best<4.65 and chosen.y-a.pos.y<6.8:
		jump_to(a,chosen)
		return true
	return false
func patrol(a,dt):
	var paths={
		"guard1":[at(88,40.8),at(56,40),at(76,38.8)],"guard2":[at(42.8,41.9),at(53,39),at(47,41.4)],
		"roof_guard":[at(73,42),at(69,40.7),at(86,42.5)],"chief":[at(86,43),at(100,40.2)],
		"guard3":[at(35,77),at(40,96),at(56,95),at(45,95)],"guard4":[at(115,44),at(123,15),at(125,45)],
		"sentry1":[at(146,68),at(156,68),at(156,63),at(146,64)],
		"sentry2":[at(157,80),at(145,79),at(146,69),at(153,78)],
		"sentry3":[at(156,96),at(160,96),at(160,83),at(160,96)],
		"gaoler":[at(136,-9),at(141,-9),at(141,-5)],"gaoler2":[at(143,-13),at(135,-13),at(138,-12)]}
	if a.listening>0. or a.wait>0.:return
	var points=paths[a.id]
	var target=points[a.way%points.size()]
	if a.id=="guard2" and s.patrol_order>s.time:target=at(55,40)
	if a.role=="palace" and s.shift_change:target=at(151,61)
	if dist(target,a.pos)<.53:
		a.way+=1
		a.wait=1.46
		a.face=a.home_face
	else:go(a,target,2.06 if s.phase<2 else 2.49,dt)
func watch(a,dt):
	if a.intent=="pursue" and s.heat>0 and a.clue.is_finite():
		var known=a.clue
		if s.lost>=3.:
			var phase=floori((s.lost-3.)/3.25)
			known+=Vector3(cos(phase*1.52+a.order),0,sin(phase*1.52+a.order))*minf(5.,(phase+1.)*1.4)
		elif a.flank and s.heat>=2:
			var exit_x=54.2 if known.x<60. else 66.
			if absf(known.x-exit_x)<16. and absf(known.z+40.)<12. and dist(a.pos,known)>5.:known=at(exit_x,40)
		if a.id=="roof_guard" and s.heat>=3 and rooftop(a,known,dt):return
		if a.pos.distance_to(p.pos)<2.19 and g.law.sees(a,p.pos,true) and s.lost<3.:
			g.fight.wind_up(a,"hero")
			return
		var speed=6.58 if a.id=="roof_guard" else 5.75
		if a.id=="chief":speed=6.2
		go(a,known,speed if s.lost<3. else 2.8,dt,.54)
		if a.clue_age>1. and dist(known,a.pos)<1.3:a.face=yaw_dir(s.time*1.9+a.order)
	elif a.intent=="inspect" and a.clue.is_finite() and a.clue_age<5.25:
		go(a,a.clue,2.73,dt,.8)
		if dist(a.pos,a.clue)<1.:a.face=yaw_dir(s.time*1.25)
	else:
		a.intent="patrol"
		patrol(a,dt)
func escort(a,dt):
	var c=s.cart
	var b=s.bag
	if b.status=="done":
		a.intent="retire"
		go(a,at(105 if c.rev else 12,41.4),2.25,dt)
		return
	if b.status=="hand" and b.owner==a.id:
		a.intent="return"
		if a.pos.y>.28 and a.pos.x>80. and a.pos.x<120. and a.pos.z< -137. and a.pos.z> -151.:
			# Follow the same graded mountain trail that the player uses.
			var line=at(121,141)
			if absf(a.pos.z+141.)>1.1:
				line.x=a.pos.x
				# Lower shelves meet the stairs at their eastern ends. A straight
				# line to the staircase would hit a riser higher than the carrier.
				if a.pos.z< -143. and a.pos.x>=93. and a.pos.x<113. and a.pos.y>=3.7:
					var exit_x=112.68 if a.pos.y<5. else (106.78 if a.pos.y<9. else 100.55)
					if a.pos.x<exit_x-.07:line=at(exit_x,maxf(143.55,-a.pos.z))
			if direct(a,line,3.38,dt):return
		go(a,g.cargo.receipt_point(),3.38,dt,1.6)
		if dist(a.pos,g.cargo.receipt_point())<2.16:g.cargo.submit("legal",a.id,b.v)
		return
	if b.status=="sealed":
		a.intent="watch"
		var flank=Vector3(-c.dir.z,0,c.dir.x)
		var dest=c.pos+(c.dir*2.2+flank*.96 if a.id=="esc1" else -c.dir*2.3-flank*1.21)
		go(a,dest,3.3,dt,.21)
		if a.id=="esc2":
			face(a,g.cargo.tail())
			if c.tied>.21 and a.pos.distance_to(n.thief.pos)<2.31 and ready_person(n.thief) and s.journey%3==0:g.fight.wind_up(a,"thief")
		if b.status=="sealed":a.clue=b.pos
		return
	if b.owner in ["esc1","esc2"]:
		go(a,n[b.owner].pos+Vector3.BACK,3.8,dt,.48)
		return
	if b.owner=="hero" and c.hero_first and not c.recognized:
		if g.law.sees(a,p.pos) and g.law.can_identify(a,p.pos):
			a.recognition=a.get("recognition",0.)+dt
			if a.recognition>=.8:
				c.recognized=true
				a.familiar=true
		else:a.recognition=0.
	if b.status=="ground" and a.clue_age>1.:g.search.ask_witness(a)
	if g.law.sees_bag(a):
		if a.intent!="recover" and b.status=="truck" and close_to(a.pos,22.):info("镖师  ·  货在车上！")
		a.intent="recover"
		a.clue=b.pos
		a.clue_age=0.
		if b.status=="ground":a.seek_until=s.time+6.
	elif a.listening>0. and a.heard.is_finite() and a.clue_age>1.25 and a.get("seek_until",0.)<s.time:
		a.clue=a.heard
	if b.status=="ground" and a.get("seek_until",0.)>s.time and a.clue.is_finite():
		if a.clue_age<.16 and b.stationary>.34:g.cargo.ask(a.id,b.v)
		g.search.move_to(a,a.clue,dt)
		if dist(a.pos,a.clue)<1.31:face(a,a.clue)
		return
	if b.status=="ground" and b.stationary>=45. and a.clue_age>2.:
		g.search.sweep(a,dt)
		return
	if a.clue.is_finite():
		var point=a.clue
		if a.id=="esc2" and a.clue_age>3.:
			point=at(54,38)
			if c.south:point=at(67,16)
		var speed=4.05 if a.id=="esc1" else 3.65
		if b.owner=="thief" and s.journey%3!=0:speed=3.55
		if point.y>2.3 and a.id=="esc1" and rooftop(a,point,dt):return
		go(a,point,speed,dt,.72)
		if dist(point,a.pos)<1.25 and a.clue_age>.5:a.face=yaw_dir(s.time*2.1+a.order)
		if b.status in ["ground","truck"] and a.clue_age<.16 and b.stationary>.34:g.cargo.ask(a.id,b.v)
		if b.owner in ["thief","hero"] and a.clue_age<.27 and a.pos.distance_to(b.pos)<2.19 and not (b.owner=="hero" and c.thief_first and not c.hero_first):
			g.fight.wind_up(a,b.owner)
	else:go(a,c.pos,3.2,dt)
func rogue(a,dt):
	var b=s.bag
	var c=s.cart
	if b.owner=="thief":
		a.intent="escape"
		if a.wait>0.:return
		var dest=g.cargo.FENCE
		if a.pos.x<65. and not s.flood:
			if a.pos.z< -33.32:dest=at(46.1,32.49)
			elif a.pos.z< -18.2:dest=at(53,16.4)
			else:dest=at(67,16.3)
		elif a.pos.x<83. and not s.flood:dest=at(84,16)
		elif a.pos.x>64. and a.pos.z< -26.:dest=at(91,25)
		elif a.pos.z> -10.07 and absf(a.pos.x-94.)>.86:dest=at(94.,8.95)
		go(a,dest,4.55,dt,.64)
		if a.pos.distance_to(g.cargo.FENCE)<2.4:g.cargo.submit("sell","thief",b.v)
		return
	if not c.ambush or c.t<0. or b.status=="done":
		if b.status=="done":go(a,at(48,24),3.,dt)
		return
	if b.status=="sealed" and not b.sealed and not c.arrived:
		var tail=g.cargo.tail()
		if c.pos.distance_to(a.pos)>20. and c.t>42.:return
		var goal=tail+(Vector3(.04,0,.76) if not c.rev else Vector3(0,0,-.63))
		go(a,goal,4.68,dt,.27)
		face(a,tail)
		if c.speed<.5 and g.cargo.can_untie(a.pos) and a.hit<=0.:
			c.tied+=dt
			if c.tied>=1.2:
				g.cargo.ask("thief",b.v,true)
				a.wait=.67
		else:c.tied=0.
	elif b.status=="ground" and not b.sealed and g.law.sees_bag(a):
		a.clue=b.pos
		go(a,a.clue,4.15,dt,.58)
		if b.stationary>.51:g.cargo.ask(a.id,b.v)
	elif b.owner=="hero" and g.law.sees_bag(a) and not c.thief_first:
		go(a,b.pos,4.75,dt,1.6)
		if a.pos.distance_to(p.pos)<2.1:g.fight.wind_up(a,"hero")
	else:go(a,at(47,26),3.2,dt)
func crowd(a,dt):
	if a.flee>0.:
		var dir=flat(a.pos-a.danger).normalized()
		if dir.length()<.05:dir=a.home_face
		direct(a,a.pos+dir*3.,4.8,dt)
		return
	if a.report!="" and a.to_guard!="" and not a.role in ["vendor","escort","inn"]:
		go(a,n[a.to_guard].pos,3.95,dt,1.52)
		return
	if a.role=="villager" and s.brawl==1 and s.brawl_engaged and p.combat>0. and a.report=="" and close_to(a.pos,14.) and land.clear(a.pos+UP,p.pos+UP):
		if close_to(a.pos,5.3):
			a.flee=1.45
			a.intent="flee"
			a.danger=p.pos
		else:
			a.intent="spectate"
			face(a,p.pos)
		return
	if a.intent in ["spectate","flee"]:a.intent="idle"
	if a.role!="villager":
		var aim=a.home
		if a.id=="vendor" and (s.rain>.5 or s.phase>1):aim=at(42.45,35.43)
		if a.id=="clerk" and s.phase==1:aim=at(27,31)
		if a.id=="clerk" and s.fraud==1 and s.fraud_witness=="none":aim=at(27,45)
		if a.id=="clerk" and s.fraud==1 and s.fraud_witness=="voice":aim=at(27,34)
		if a.id=="student" and s.pupils>0 and s.bag.status=="sealed":aim=s.cart.pos+Vector3.FORWARD*1.48
		if a.id=="porter" and s.grain=="sent" and s.ford==1:aim=at(73,95)
		if a.id=="doctor" and s.seat=="doctor" and s.ford==1:aim=at(74,97)
		if dist(a.pos,aim)>.53:go(a,aim,2.6,dt,.39)
		elif close_to(a.pos,3.7) and a.listening<=0:face(a,p.pos)
		elif a.listening<=0.:a.face=a.home_face
		return
	if a.listening>0. or a.wait>0.:return
	var target=a.home
	if a.tag=="local":
		if a.way%2==0:target+=a.home_face*3.75
		if dist(a.pos,target)<.31 or not direct(a,target,1.18,dt):
			a.way+=1
			a.wait=2.7+fmod(a.order*1.4,4.)
		return
	if s.phase==3:target=at(29+(a.order%3),29.7+(a.order%4))
	elif s.rain>.5:
		if a.home.x<55.:target=at(24.5+a.order%7,29.1+(a.order%3))
		else:target=at(69+a.order%6,30.4+a.order%4)
	elif a.way%2==0:
		target+=Vector3((4.+a.order%9)*(1 if a.order%2==0 else -1),0,0.)
	if dist(a.pos,target)<.8 or a.timer>18.:
		a.way+=1
		a.wait=1.+fmod(a.order*2.33,3.5)
		a.timer=0.
		return
	a.timer+=dt
	go(a,target,1.03+(a.order%5)*.15,dt,.39)

func clean_shot(a,target_position):
	return tactics.clean_shot(a,target_position)
func style_attack(a):
	if tactics.begin_attack(a):return
	if a.disarm>0.:return
	if a.id=="blade" and s.duel_round>=2:
		a.beats=a.get("beats",0)+1
		# A successful opener leads to a second strike. A parry breaks the chain.
		a.attack="stab" if a.beats%2==1 else ("cleave" if s.duel_round==3 else "cut")
		a.wind=.42 if a.attack=="stab" else (.67 if a.attack=="cleave" else .46)
		return
	match a.get("style",""):
		"archer":
			if a.pos.distance_to(p.pos)>4.:
				a.attack="arrow"
				a.wind=.89
				s.volley_at=s.time+2.25
			else:
				a.attack="fist"
				a.wind=.69
		"brute":
			a.attack="cleave"
			a.wind=.88
		"assassin":
			a.attack="stab"
			a.wind=.39
		"captain":
			a.beats=a.get("beats",0)+1
			if a.beats%3==0:
				a.attack="cleave"
				a.wind=.78
func archer(a,dt):
	var away=flat(a.pos-p.pos)
	var d=away.length()
	if d<4.5:
		if a.cool<=0. and d<1.95:
			face(a,p.pos)
			g.fight.wind_up(a,"hero")
		elif not direct(a,a.pos+away.normalized()*2.,2.62,dt):
			go(a,a.home,2.2,dt)
		return true
	var reach=10. if s.fog>.5 else 16.
	if d>reach or absf(a.pos.y-p.pos.y)>1.58 or not clear_to(a.pos):
		if a.role=="soldier":return false
		go(a,p.pos,3.82,dt)
		return true
	a.intent="fight"
	face(a,p.pos)
	if s.time>=s.volley_at and a.cool<=0.:
		if clean_shot(a,p.pos):
			g.fight.wind_up(a,"hero")
		elif a.role=="soldier":
			var side=flat(a.pos-p.pos).cross(UP).normalized()
			direct(a,a.pos+(side if a.order%2 else -side),1.82,dt)
	return true
func morale_step():
	if s.act in [19,21]:return
	if s.battle==1:
		tactics.army_morale()
		return
	if s.brawl!=1 or not s.brawl_engaged:return
	var count=12 if s.act==18 else 4
	var total=0
	for i in range(count):
		var a=n["gang"+str(i)]
		var loss=a.get("morale_loss",0)
		if a.hp<=0.:loss=100
		elif a.down>0. or a.disarm>0.:loss=maxi(loss,38)
		elif a.hit>0. and a.push.length_squared()>90.:loss=maxi(loss,15)
		a.morale_loss=loss
		total+=loss
	s.morale=clampi(100-roundi(float(total)/count),0,100)
	if n.gang0.hp<=0. or n.gang0.intent=="yield":s.morale=maxi(0,s.morale-(15 if s.act==18 else 8))
	var captain=n.gang0
	var cut_loose=captain.get("h_disarm_until",0)>=s.tick
	if s.act==18 and captain.hp>0. and captain.hp<17. and (cut_loose or captain.disarm>0. or captain.get("h_break",0)>s.tick) and captain.intent!="yield":
		g.fight.cancel(captain)
		captain.intent="yield"
		captain.guard=false
		captain.disarm=6.
		if p.lock==captain.id:p.lock=""
		captain.retire_at=s.time+6.
		log_it("求饶","青衣堂主弃刀")
		info("堂主弃刀  ·  收手，别伤了降者。",1.8,1)
	if s.morale>28 or s.routed or (s.act==18 and s.i_reinforcements>0):return
	s.routed=true
	var lost=0
	for i in range(count):
		var a=n["gang"+str(i)]
		if not a.active or a.hp<=0.:continue
		if a.get("style")=="captain" and a.hp>a.max_hp*.35:continue
		g.fight.cancel(a)
		a.intent="yield" if i%2==1 else "rout"
		a.retire_at=s.time+1.68
		a.guard=false
		a.disarm=4.
		if p.lock==a.id:p.lock=""
		lost+=1
	if lost==0:return
	info("青衣帮弃械求饶，余众四散。",2.3,1)
	log_it("溃退","青衣帮 %d 人"%lost)
func retreat(a,dt):
	if a.intent=="yield":
		face(a,p.pos)
		return
	var dir=flat(a.pos-p.pos).normalized()
	if not direct(a,a.pos+dir*2.,4.45,dt):direct(a,a.pos+dir.cross(UP),3.6,dt)
func enemy(a,dt):
	if s.act in [18,21] and a.role=="brawler":
		tactics.hall_sword(a,dt)
		return
	var target=p
	var reach=2.06 if a.weapon!="spear" else 3.07
	var speed=3.67
	var place=p.pos
	var style=a.get("style","")
	if a.role=="brawler":
		if not s.brawl_engaged:return
		if not s.quick_fight and s.time<s.delay-94. and p.combat<=0.:return
		if a.weapon=="fist" and style in ["brute","archer","assassin"]:
			a.style=""
			style=""
			a.title="徒手帮众"
	if style=="archer" and a.disarm<=0. and archer(a,dt):return
	if style=="brute" and a.disarm<=0.:
		reach=2.45
		speed=2.86
	if a.disarm>0.:reach=1.84
	if a.role=="soldier":
		var idx=int(a.tag)
		var row=int(idx/(10. if s.soldiers>24 else 6.))
		var cohesion=s.squads[int(idx/10.)]
		var formed=cohesion>=30 and not s.squad_flags.has(int(idx/10.))
		if tactics.reinforce(a,dt):return
		var distance=dist(a.pos,p.pos)
		var friend_dist=dist(a.pos,n.witness.pos)
		if s.act==20 and idx<10 and formed and cohesion>70 and p.pos.x<=a.pos.x and a.disarm<=0. and a.grace<=0.:
			# The front rank holds its ground. A bash opens a gap, and a broken
			# shield, a vault or a dodge lets the player cross the line normally.
			a.guard=true
			a.intent="line"
			face(a,p.pos)
			if distance<=1.75:g.fight.wind_up(a,"hero")
			elif not attacking_witness and friend_dist<1.75 and distance>3.5:
				g.fight.wind_up(a,"witness")
				if a.attacking:attacking_witness=true
			elif dist(a.pos,a.home)>.16:direct(a,a.home,2.5,dt)
			return
		if s.act==20 and idx<30 and formed and p.pos.x<a.home.x-2.1 and a.disarm<=0.:
			a.guard=a.weapon=="shield"
			face(a,p.pos)
			if dist(a.pos,a.home)>.21:direct(a,a.home,2.55,dt)
			return
		if a.weapon=="flag" and formed:
			if distance>3.1:
				a.intent="line"
				face(a,p.pos)
				return
		if not attacking_witness and friend_dist<distance-1.2 and friend_dist<3.6 and idx%3==1 and formed and absf(a.pos.y-n.witness.pos.y)<1.4:target=n.witness
		if not formed:speed=2.8
		if (distance>6.+minf(row,3.)*.47 and friend_dist>4.2) or (s.soldiers>24 and distance>4.35 and absf(p.pos.x-a.home.x)>5.2):
			var offset=sin(s.time*1.2+idx*.32)*.46
			var gap=clampf((p.pos.z+20.)*.33,-2.6,2.6)
			place=a.home+Vector3((-.52 if s.flag else 1.15)*row,0,gap+offset)
			if a.home.x<p.pos.x-2.5 and p.pos.x-a.home.x<9.5 and idx%3==0:place=target.pos+Vector3(-1.6,0,(idx%3-1)*1.65)
			go(a,place,2.35,dt,.22)
			face(a,target.pos)
			a.guard=a.weapon=="shield" and a.disarm<=0. and formed
			return
		var angle=idx*2.399
		place=target.pos+Vector3(cos(angle),0.,sin(angle))*(1.6 if idx%3 else 2.1)
		a.guard=a.weapon=="shield" and a.disarm<=0. and a.cool>.24 and formed
		if a.weapon=="spear" and distance>2.9 and formed:
			# A second rank attacks through the gap instead of stacking on top of shields.
			place=target.pos+flat(a.pos-target.pos).normalized()*2.64
	elif a.role=="duelist" or a.id=="master":
		if not (s.duel or s.spar) or s.snow==1:return
		speed=4.57
		a.guard=a.cool>.55 and fmod(s.time,2.45)<1.21
		if s.duel_round>=2:
			speed=5.14 if s.duel_round==2 else 5.68
			if a.get("riposte",false):
				a.riposte=false
				if a.hit<=0. and a.disarm<=0.:a.cool=minf(a.cool,.08)
			a.guard=a.cool>.27 and a.hit<=0. and a.disarm<=0.
		if a.get("h_read_at",0)>0 and s.tick>=a.h_read_at and a.disarm<=0.:
			a.h_read_at=0
			a.h_parry=s.tick+5
			a.h_guard_until=s.tick+14
		if a.get("h_guard_until",0)>=s.tick:
			a.guard=true
			tactics.aim(a,p.pos,.055)
			return
		if absf(a.pos.y-p.pos.y)>.7 and dist(a.pos,p.pos)<7. and a.climb_at<=0.:
			var pt=p.pos+a.face*(-.82)
			pt.y=land.ground(pt,p.pos.y+.45)[0]
			if land.fits(pt):jump_to(a,pt)
			return
		place=p.pos+Vector3(.86*cos(s.time*2),0,sin(s.time*2.)*.92)
	elif a.role=="brawler":
		var off=float(a.id.trim_prefix("gang"))*(2.39996 if s.act==18 else 1.57)
		place=p.pos+Vector3(cos(off),0,sin(off))*1.43
		if style=="assassin" and a.disarm<=0.:
			speed=4.43
			place=p.pos-p.face*1.13+p.face.cross(UP)*.58
		if style=="brute":a.guard=a.disarm<=0. and a.cool>.32 and s.morale>28
		if style=="captain":a.guard=a.cool>.58 and a.disarm<=0. and a.hit<=0. and (s.wave==2 or p.combat>0.)
		if n.gang0.hp>0. and n.gang0.disarm<=0. and s.morale>50 and s.feud>0:speed+=s.feud*.11
	a.intent="fight"
	if a.pos.distance_to(target.pos)<reach and land.clear(a.pos+UP,target.pos+UP):
		face(a,target.pos)
		g.fight.wind_up(a,target.id)
		if a.attacking and a.target=="witness":attacking_witness=true
	else:go(a,place,speed,dt,.31)
func witness(a,dt):
	if s.act==20:
		tactics.escort(a,dt)
		return
	if s.battle==1:
		if a.pos.distance_to(p.pos)<12.2 or p.pos.x>171.:
			var goal=p.pos-Vector3.RIGHT*1.17+Vector3.BACK*1.46
			if p.pos.x>=170.:goal=at(175,20)
			if a.hp<20.:goal=p.pos
			go(a,goal,4.57 if a.hp>=20. else 3.65,dt,.52)
		else:face(a,p.pos)
	else:
		if a.pos.distance_to(p.pos)<4.:face(a,p.pos)
func brother_support(a,dt):
	if s.aid_trip>0 and s.aid_trip==s.journey and s.bag.status!="done":
		if s.cart.hero_first:
			if g.law.sees(a,p.pos) and g.law.can_identify(a,p.pos):
				s.aid_trip=0
				g.trust(-1,"同行失信")
				info("陆衡  ·  这是你叫我来护的镖！我回酒楼了。",4.,2)
			return
		a.intent="watch"
		var thief=n.thief
		var near=thief.pos.distance_to(a.pos)
		if ready_person(thief) and near<9. and (s.cart.tied>.02 or s.bag.owner=="thief") and g.law.sees(a,thief.pos,true):
			a.intent="fight"
			if near<1.95:
				face(a,thief.pos)
				g.fight.wind_up(a,"thief")
			else:go(a,thief.pos,4.86,dt,1.2)
		else:
			var q=g.cargo.tail()+Vector3.BACK*.93
			go(a,q,5.25,dt,.58)
			if dist(a.pos,q)<1.32:face(a,g.cargo.tail())
		return
	a.intent="home"
	if dist(a.pos,a.home)>.72:go(a,a.home,3.2,dt,.63)
	else:face(a,p.pos)
func reach_bank(a,dt):
	# When the planks or shoal disappear, there is no legal first walking
	# step. Swim out to the nearer shore before asking the walking grid again.
	var surface=land.ground(a.pos,.35,.238)
	if surface[1]!="water":
		a.erase("swimming")
		return false
	swim_step(a,Vector3.LEFT if a.pos.x<60. else Vector3.RIGHT,dt," 游向最近的河岸")
	return true
func swim_step(a,direction,dt,purpose):
	if not a.has("swimming"):
		a.swimming=true
		a.path=PackedVector2Array()
		a.next=0
		a.refresh=0.
		a.nav_rev=-1
		log_it("入水",a.title+purpose)
		sound("splash",a.pos)
		fx("splash",a.pos)
	a.face=direction
	a.speed=2.62
	a.vel=a.face*a.speed
	a.stride+=dt*6.
	a.pos+=a.vel*dt
	var surface=land.ground(a.pos,.35,.238)
	a.pos.y=surface[0]
	if surface[1]!="water":
		a.erase("swimming")
		a.refresh=0.
		a.nav_rev=-1
		log_it("上岸",a.title)
func isle_crossing(a,dt):
	# -1 goes to the west dock, 0 to the island and +1 to the east shore.
	var shore=a.isle_exit
	var target=at(60.,117.9) if shore==0 else at(48.31 if shore<0 else 71.66,117.9)
	if dist(a.pos,target)<.35 or absf(a.pos.z+117.)>4. or a.pos.x<47. or a.pos.x>73.:
		a.erase("isle_exit")
		a.erase("swimming")
		a.nav_rev=-1
		a.refresh=0.
		return false
	var dir=flat(target-a.pos).normalized()
	var ahead=a.pos+dir*2.62*dt
	if land.ground(ahead,.35,.238)[1]=="water" or a.has("swimming"):
		swim_step(a,dir,dt," 游向河心" if shore==0 else " 游回岸边")
	else:
		a.face=dir
		a.speed=2.62
		a.vel=dir*a.speed
		a.stride+=dt*6.
		a.pos=ahead
		a.pos.y=land.ground(a.pos,.35,.238)[0]
	return true
func move_actor(a,dt):
	a.speed=0.
	a.vel=Vector3.ZERO
	if a.down>0. or a.stun>0. or a.attacking or (s.passage.on and s.passage.who==a.id):return
	if a.intent in ["rout","yield"]:
		retreat(a,dt)
		return
	if a.leap>0.:
		a.leap=maxf(0.,a.leap-dt)
		var t=1.-a.leap/.68
		a.pos=a.from.lerp(a.land_at,t)+UP*sin(PI*t)*1.22
		return
	if tactics.hall_guest(a,dt):return
	if a.id=="gang0" and s.act==19:
		tactics.fugitive(a,dt)
		return
	if a.has("isle_exit") and isle_crossing(a,dt):return
	if a.pos.x>=55. and a.pos.x<=65. and a.pos.y<.4:
		if (absf(a.pos.z+16.)<2.45 or absf(a.pos.z+78.)<4.) and reach_bank(a,dt):return
	if a.has("swimming"):a.erase("swimming")
	if a.role in ["marshal","palace","jailer"]:watch(a,dt)
	elif a.id=="brother" and s.brother=="safe":brother_support(a,dt)
	elif a.role=="escort":escort(a,dt)
	elif a.role=="thief":rogue(a,dt)
	elif a.role=="witness":witness(a,dt)
	elif a.role in ["brawler","soldier"] or (a.id=="blade" and s.duel) or (a.id=="master" and s.spar):enemy(a,dt)
	elif a.role in ["patient","duelist","friend","fake"]:return
	else:crowd(a,dt)
func step():
	if s.scene==1:return
	g.search.witnesses()
	if s.tick%5==0:morale_step()
	if s.tick%12==1:tactics.set_slots()
	active_attacks=0
	attacking_witness=false
	for a in n.values():
		if not a.active or not a.attacking:continue
		if a.target=="hero":active_attacks+=1
		if a.target=="witness":attacking_witness=true
		if a.id=="blade" and s.duel_round>=2 and a.struck and a.attack=="stab":a.riposte=true
	for a in n.values():
		if not a.active:continue
		# Keep the final knockback visible after the victory is already recorded.
		if a.has("retire_at") and s.time>=a.retire_at:
			a.active=false
			a.erase("retire_at")
			continue
		var close=a.pos.distance_squared_to(p.pos)<36.*36.
		var rate=1 if close or a.role in ["escort","thief","soldier","witness"] or (a.id=="brother" and s.aid_trip>0) or a.intent=="pursue" else (6 if a.role!="villager" else 12)
		if (s.tick+a.order)%rate!=0:continue
		var dt=rate*STEP
		for key in ["wait","listening","refresh","flee","hold","climb_at"]:a[key]=maxf(0.,a[key]-dt)
		a.clue_age+=dt
		if a.get("h_falling",false):
			tactics.fall(a,dt)
			continue
		if a.id=="gang0" and s.act==19 and a.phase==2 and a.leap>0.:
			tactics.counter_flight(a,dt)
			continue
		if not a.active or a.down>0. or a.stun>0.:continue
		if a.id=="thief" and a.hit>0.:s.cart.tied=0.
		move_actor(a,dt)
		if a.role=="brawler":tactics.separate_hall(a,dt)
		if close and a.speed>1.8 and a.role in ["marshal","palace","jailer","thief","escort","brawler","duelist"] and a.leap<=0.:
			if g.sky.hearing(a.pos,p.pos,9. if p.echo<=0. else 18.,"step") and s.time>=a.get("tap_time",0.):
				sound("splash" if a.has("swimming") else ("tile" if a.pos.y>2.2 else "foot"),a.pos)
				a.tap_time=s.time+clampf(1.33/a.speed,.235,.64)
		if close and a.role not in ["patient","friend"] and (a.role!="duelist" or s.duel) and a.leap<=0.:
			var dif=flat(a.pos-p.pos)
			if s.act==20 and a.role=="soldier" and a.weapon=="shield" and int(a.tag)<10 and a.intent=="line" and s.squads[0]>70 and a.grace<=0. and (a.guard or a.attacking and not a.struck):
				if p.ground and p.evade<=0. and p.pos.y<1. and dif.x>0. and dif.x<.91 and absf(dif.z)<.72:
					p.pos.x=a.pos.x-.91
					p.vel.x=minf(0.,p.vel.x)
					continue
			var min_dist=.96 if a.role=="duelist" and s.duel else (.76 if a.role in ["soldier","escort","marshal"] else .49)
			if dif.length()<min_dist and absf(a.pos.y-p.pos.y)<1.35:
				var d=dif.normalized() if dif.length_squared()>.0001 else -p.face
				var push=d*(min_dist-dif.length())
				var locked=a.role=="soldier" and a.weapon=="shield" and a.guard and p.evade<=0. and a.face.dot(-d)>.3
				if locked and p.ground:
					var q=p.pos-push*.58
					if land.fits(q):p.pos=q
				var v=a.pos+push*(.34 if locked else .72)
				if land.fits(v,.225,1.57) and not land.is_river(v):a.pos=v
				elif a.role=="duelist" and s.duel and a.pos.y<1.25:
					for angle in [PI*.5,-PI*.5]:
						var side=a.pos+d.rotated(UP,angle)*.073
						if land.fits(side,.213,1.47):
							a.pos=side
							break

