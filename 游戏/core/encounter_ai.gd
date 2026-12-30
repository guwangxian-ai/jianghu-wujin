extends "res://core/system.gd"
## Local tactical decisions. All memory needed to replay a decision lives on an actor or s.
func live(a):
	return a.active and a.hp>0. and not a.intent in ["yield","rout"]
func aim(a,point,rate):
	var desired=flat(point-a.pos).normalized()
	if desired.length_squared()<.8:return
	var angle=a.face.signed_angle_to(desired,UP)
	a.face=a.face.rotated(UP,clampf(angle,-rate,rate)).normalized()
func begin_attack(a):
	a.h_feint=false
	var prev=a.get("h_posture","")
	if a.disarm>0.:return false
	if s.act not in [18,19,20,21]:return false
	if a.weapon=="bow":return false
	if a.role not in ["soldier","brawler"]:return false
	a.beats=a.get("beats",0)+1
	a.h_posture="probe"
	if a.weapon=="spear":
		a.attack="thrust"
		a.wind=26.*STEP if s.act==21 else 33.*STEP
		a.rec=.46
	elif a.weapon=="shield":
		a.attack="bash"
		a.wind=30.*STEP
		a.rec=.43
	elif a.weapon=="sword":
		var choice=(a.beats+a.order)%5
		if s.act==21:choice=(a.beats-1)%4
		if a.phase==2 or prev=="riposte":choice=0
		match choice:
			0,4:
				a.attack="stab"
				a.wind=15.*STEP
				a.rec=19.*STEP
			1,3:
				a.attack="cleave" if choice==1 else "cut"
				a.wind=22.*STEP
				a.rec=24.*STEP
			2:
				a.attack="stab"
				a.h_feint=true
				a.wind=33.*STEP
				a.rec=21.*STEP
	else:return false
	# The warning comes from the attacker's actual position. The decision never peeks at inputs.
	if a.target=="hero" and a.attack in ["cleave","thrust","bash"] and flat(a.pos-p.pos).normalized().dot(g.forward())<.37:
		a.wind=maxf(a.wind,27.*STEP)
		sound("foot",a.pos)
		var side=g.right_dir().dot(a.pos-p.pos)
		info("左后方  ·  提防重击" if side<0. else "右后方  ·  提防重击",.64,2)
	if a.role=="brawler" and a.target=="hero":
		log_it("敌手",a.title+"  "+("假劈真刺" if a.h_feint else a.attack)+"  "+str(roundi(a.wind*60.))+" 步")
	return true
func watch(a,pos):
	# Only see an exposed opening. A response is scheduled after the observed move, never before.
	if s.tick<a.get("h_observe",0) or a.guard and s.tick<a.get("h_commit",0):return
	var diff=flat(pos-a.pos)
	if diff.length_squared()>13.69 or diff.normalized().dot(a.face)<.22 or not land.clear(a.pos+UP,pos+UP):return
	var seen=p.get("h_move","")
	if seen=="" or a.get("h_seen",0)==s.stats.attack:return
	a.h_seen=s.stats.attack
	a.h_observe=s.tick+(9 if a.get("style","") in ["assassin","captain"] else 14)
	a.h_exposed=seen
	a.h_perceived=s.tick
	a.h_mark=pos
func decide(a,dt):
	var old=a.get("h_posture","")
	if a.get("h_break",0)>s.tick or a.disarm>0.:
		a.guard=false
		return false
	if a.get("h_free",0)>=s.tick:
		a.guard=true
		a.h_posture="brace"
		return true
	if a.h_commit<=s.tick:
		var choice=g.rng.randi_range(0,99)
		var press=dist(a.pos,p.pos)
		var current=a.get("h_exposed","") if s.tick>=a.get("h_observe",0) else ""
		var fatigue=a.poise<14. or a.hp<a.max_hp*.28
		var repeat=a.get("h_repeat",0)>=2
		var combatant=s.act==21 or a.id=="gang0"
		var pose="probe"
		var span=16
		if fatigue and choice<36 and old!="retreat":
			pose="retreat"
			span=14
		elif old in ["brace","hold"] and press<2.3:
			pose="riposte"
			span=15
		elif a.cool<.02 and press<2.04 and old!="probe":
			pose="probe"
			span=14
		elif a.weapon=="shield" or choice<(54 if repeat else (32 if combatant else 19)):
			pose="brace" if repeat or choice<8 else "hold"
			span=18 if combatant else 16
		elif press<1.8 and choice>=84 and old!="retreat":
			pose="retreat"
			span=11
		if current!="":
			if current==a.get("h_last","") and a.get("h_blocked",false):
				a.h_repeat=a.get("h_repeat",0)+1
			elif current!=a.get("h_last",""):
				a.h_repeat=0
			a.h_last=current
			a.h_exposed=""
			a.h_blocked=false
			if combatant:
				log_it("见招","%s 第 %d 步见 %s，%d 步后 %s"%[a.title,a.h_perceived,current,s.tick-a.h_perceived,pose])
		a.h_posture=pose
		a.h_commit=s.tick+span
		if pose=="brace" and old!="brace":
			a.h_parry=s.tick+5
		if pose=="retreat":
			a.h_away=flat(a.pos-p.pos).normalized()
	a.guard=a.h_posture in ["hold","brace"] and a.hit<=0.
	if a.guard:
		if a.poise<a.get("h_previous",a.poise):a.h_blocked=true
		a.h_previous=a.poise
		aim(a,p.pos,.045)
		return dist(a.pos,p.pos)<2.66
	if a.h_posture=="retreat":
		if g.people.direct(a,a.pos+a.h_away,3.56,dt):
			face(a,p.pos)
			return true
		a.h_commit=0
	return false
func drill(a,dt):
	if s.act!=21 or s.drill in [0,5]:return false
	if s.drill==6:
		a.guard=a.disarm<=0. and a.get("h_break",0)<=s.tick
		a.h_posture="hold"
		return true
	if s.drill==7:
		if s.tick>=a.get("h_next",24):
			g.fight.wind_up(a,"hero")
			if a.attacking:a.h_next=s.tick+115
		return true
	if s.tick>36:
		if not a.get("h_drilled",false):
			a.h_drilled=true
			a.guard=false
			a.h_commit=0
			a.h_posture="probe"
		return false
	match s.drill:
		1:
			a.guard=a.hp<a.max_hp and s.tick>=a.get("h_last_stun",0)
			if a.guard:a.h_posture="hold"
			if s.tick<=7:g.people.direct(a,p.pos,1.37,dt)
		2,4:
			a.guard=true
			a.h_posture="brace" if s.drill==4 else "hold"
			if s.drill==4 and s.tick<=9:a.h_parry=9
			if s.drill==4 and s.tick>=13:
				a.cool=0.
				g.fight.wind_up(a,"hero")
		3:
			a.guard=false
			if s.tick<=14:
				g.people.direct(a,a.pos+Vector3.FORWARD,5.6,dt)
				face(a,p.pos)
			elif s.tick>=16:
				g.people.direct(a,p.pos,4.,dt)
				if dist(a.pos,p.pos)<1.97:g.fight.wind_up(a,"hero")
	return true
func stair_route(a,goal,dt):
	if s.act!=18:return false
	var above=a.pos.y>=1.8 and a.pos.x<=26.39 and a.pos.z>=-32.62
	var wants=goal.x<26.37 and goal.z>=-32.62 and goal.y>1.8
	if above and wants:return false
	if not above and not wants and not (a.pos.x<24.45 and a.pos.z< -32.3 and a.pos.y>.19):return false
	if not wants and a.pos.y<.26:return false
	if above and not wants and not land.named.inn_frag10.on and goal.z> -29.2 and a.pos.x>23.65 and a.pos.x<25.88:
		g.people.direct(a,at(24.78,26.),3.55,dt)
		return true
	# Lower landing is against the north wall. Enter the first tread from the east.
	if wants and a.pos.y<.05:
		if a.pos.z> -35.24 or a.pos.x>24.57:
			g.people.go(a,at(24.47,35.34),3.45,dt,.06)
		else:g.people.direct(a,at(23.43,35.34),3.05,dt)
		return true
	var stage_point=at(23.43,31.77)
	if wants and not above:
		stage_point=at(23.43,35.34) if a.pos.x>23.77 and a.pos.y<.46 else at(23.43,31.54)
	elif a.pos.z<=-35.26:stage_point=at(24.7,35.34)
	elif absf(a.pos.x-23.43)<.41:stage_point=at(23.43,35.34)
	if not g.people.direct(a,stage_point,3.05,dt):g.people.direct(a,Vector3(23.43,a.pos.y,a.pos.z),2.,dt)
	return true
func hall_guest(a,dt):
	if s.act!=18:return false
	if a.id=="inn":
		face(a,p.pos)
		return true
	if a.id not in ["master","clerk","local0","local1","local2"]:return false
	var goal=at(27.39+(a.order%4)*.56,25.04-float(a.order%3))
	if a.pos.z< -27.:
		g.people.go(a,goal,3.36,dt,.21)
	else:
		face(a,p.pos)
	return true
func set_slots():
	if s.act!=18:return
	var ranks=[]
	for i in range(12):
		var a=n["gang"+str(i)]
		if not live(a):continue
		var score=a.pos.distance_squared_to(p.pos)
		if a.stun>0.:score+=1.
		if a.attacking:score-=100.
		if not land.clear(a.pos+UP,p.pos+UP):score+=10.
		ranks.append([score+float(i)*.0001,i])
	ranks.sort_custom(func(x,y):return x[0]<y[0])
	for i in range(ranks.size()):
		n["gang"+str(ranks[i][1])].h_slot=i
func hall_sword(a,dt):
	if drill(a,dt):return
	var distance=a.pos.distance_to(p.pos)
	var melee=2.02
	if a.weapon=="shield":melee=1.83
	if a.weapon=="spear":melee=2.86
	var k=int(a.id.trim_prefix("gang"))
	if s.act==18:
		# First the captain engages. Two swords can pressure at once, and a third blocks a route.
		var limit=1 if s.tick<58 else 2
		if a.h_slot>=limit:
			a.guard=a.weapon=="shield" and a.disarm<=0.
			if k==6 and p.pos.distance_to(n.inn.pos)>12. and s.tick>280:
				g.people.go(a,n.inn.pos,2.4,dt,1.7)
				if a.pos.distance_to(n.inn.pos)<1.89:g.fight.wind_up(a,"inn")
				return
			if k==10 and a.pos.y>1.7 and p.pos.y<1.65 and s.remaining>3:
				face(a,p.pos)
				return
			var offset=(k+1)*2.3999
			var orbit=Vector3(cos(offset),0.,sin(offset))
			var goal=p.pos+orbit*(2.21 if a.h_slot==2 else (3.26 if a.h_slot<6 else 4.28))
			if stair_route(a,p.pos,dt):return
			if distance<2.24 and a.h_slot>=3:
				g.people.direct(a,a.pos+flat(a.pos-p.pos),2.23,dt)
			elif distance>5.2 or a.h_slot<=3:
				g.people.go(a,goal,2.5,dt,.36)
			aim(a,p.pos,.07)
			return
	if stair_route(a,p.pos,dt):return
	watch(a,p.pos)
	if decide(a,dt):return
	if distance<melee and land.clear(a.pos+UP,p.pos+UP):
		aim(a,p.pos,.13)
		if a.face.dot(flat(p.pos-a.pos).normalized())>.75:
			if s.act==18 and s.tick<s.get("h_flank_at",0):
				a.guard=a.h_posture=="brace"
				return
			g.fight.wind_up(a,"hero")
			if s.act==18 and a.attacking:s.h_flank_at=s.tick+31
		return
	var goal=p.pos+flat(a.pos-p.pos).normalized()*minf(1.22,melee-.68)
	if s.act==18 and a.h_slot==1 and distance>2.65:
		goal+=flat(a.pos-p.pos).cross(UP).normalized()*.87
	if distance<4.9 and land.clear(a.pos+UP,goal+UP) and g.people.direct(a,goal,3.94,dt):return
	g.people.go(a,p.pos,3.9,dt,melee-.25)
func separate_hall(a,dt):
	if s.act not in [18,21] or a.role!="brawler" or not live(a) or a.attacking:return
	for i in range(12 if s.act==18 else 2):
		var b=n["gang"+str(i)]
		if a==b or not live(b):continue
		var v=a.pos-b.pos
		if v.length_squared()>.48:continue
		var d=flat(v).normalized() if v.length()>.001 else Vector3.RIGHT
		var q=a.pos+d*minf(.69-v.length(),dt*1.74)
		if land.fits(q,.24,1.5):a.pos=q
func fugitive(a,dt):
	var path=g.story.ROOFS
	var clear=land.clear(a.pos+UP,p.pos+UP)
	var close=clear and a.pos.distance_to(p.pos)<2.84
	if a.pos.y<1.2:s.pursuit_street=true
	if close:
		if not a.get("engaged",false):
			a.engaged=true
			log_it("相遇","夜行人发觉近敌 %s，落脚 %s"%[p.pos,a.pos])
		s.pursuit_until=s.tick+282
	if s.pursuit_until>s.tick and absf(p.pos.y-a.pos.y)<1.65 and dist(a.pos,p.pos)<8.2 and clear:
		watch(a,p.pos)
		if decide(a,dt):return
		aim(a,p.pos,.14)
		if dist(a.pos,p.pos)<1.87:
			if a.face.dot(flat(p.pos-a.pos).normalized())>.65:g.fight.wind_up(a,"hero")
		else:
			if not g.people.direct(a,p.pos,4.64,dt) and a.pos.y<1.2:g.people.go(a,p.pos,4.1,dt,.9)
		return
	a.guard=false
	if s.pursuit_street:
		g.people.go(a,g.story.escape_point(),3.96,dt,.28)
		return
	if s.beat==0:
		face(a,p.pos)
		if a.pos.x>=28.:s.beat=1
		elif s.tick>155 or (p.pos.y>3.75 and p.pos.z< -43.1 and dist(a.pos,p.pos)<6.35):
			if dist(a.pos,path[0])>.55:
				g.people.direct(a,path[0],4.,dt)
				return
			g.people.jump_to(a,path[1])
			if a.leap<=0.:return
			s.beat=1
			sound("tile",a.pos)
			info("夜行人向东跃过了第一条巷子。",1.6,1)
			log_it("飞檐","第一巷起跳 %s"%a.pos)
		return
	if s.beat==1:
		if dist(a.pos,path[2])>.18:
			g.people.direct(a,path[2],5.9,dt)
			return
		face(a,p.pos)
		if s.flight_edge==0:s.flight_edge=s.tick
		if p.pos.y>3.45 and dist(a.pos,p.pos)<7.5 or s.tick-s.flight_edge>=65:
			g.people.jump_to(a,path[3])
			if a.leap<=0.:return
			s.beat=2
			sound("tile",a.pos)
			log_it("飞檐","第二巷起跳 %s"%a.pos)
		return
	if s.beat==2:
		s.beat=3
		s.flight_edge=s.tick
		a.phase=1
		face(a,p.pos)
		a.cool=0.
		info("夜行人回身，提防空中反刺！",1.7,2)
	if a.phase==1 and s.tick-s.flight_edge<133:
		face(a,p.pos)
		if p.pos.x>=35.3 and p.pos.x<40.45 and absf(p.pos.z+48.)<3.7 and not p.ground and p.pos.y>4.11 and clear:
			a.phase=2
			a.leap=.68
			a.from=a.pos
			a.land_at=path[3]+Vector3(1.35,0.,0.)
			a.h_swoop_z=clampf(p.pos.z+48.,-2.5,2.5)
			sound("tile",a.pos)
			log_it("回身","夜行人凌空折返 %s"%a.pos)
		return
	# The last roof drains to the market road. Get to the eave first, then leap onto the street.
	var edge=at(45.3,43.97)
	if dist(a.pos,edge)>.23:
		g.people.direct(a,edge,4.23,dt)
		return
	if a.climb_at<=0.:
		a.phase=4
		g.people.jump_to(a,at(47.3,40.63))
		sound("tile",a.pos)
		log_it("跃街","断雁沿街向东桥逃离")
		info("断雁落街了，快追到桥前！",1.96,2)
func begin_fall(a):
	if a.get("h_falling",false):return
	a.h_falling=true
	a.leap=.012
	a.h_fall_velocity=flat(a.push).limit_length(7.)+UP*.12
	a.push=Vector3.ZERO
	a.guard=false
	log_it("截空","%s 离地 %s"%[a.title,a.pos])
func fall(a,dt):
	a.h_fall_velocity.y-=GRAVITY*dt
	var next=a.pos+a.h_fall_velocity*dt
	if not land.fits(next,.224,1.46):
		next.x=a.pos.x
		next.z=a.pos.z
		a.h_fall_velocity.x=0.
		a.h_fall_velocity.z=0.
	var floor_info=land.ground(next,a.pos.y+.05)
	if next.y<=floor_info[0]:
		next.y=floor_info[0]
		a.leap=0.
		a.h_falling=false
		a.stun=maxf(a.stun,.18)
		a.h_posture="recover"
		sound("land",next)
		fx("land",next)
		log_it("坠落","%s 落在 %s"%[a.title,next])
	a.pos=next
func counter_flight(a,dt):
	if a.down>0. or a.stun>0.:
		a.phase=3
		begin_fall(a)
		return
	a.leap=maxf(0.,a.leap-dt)
	var t=1.-a.leap/.68
	var arc=sin(PI*t)
	a.pos=a.from.lerp(a.land_at,t)+Vector3(-2.62,1.39,a.h_swoop_z)*arc
	if not a.attacking and t<.38 and not a.get("h_countered",false):
		face(a,p.pos)
		g.fight.wind_up(a,"hero")
		if a.attacking:
			a.wind=.29
			a.h_countered=true
			log_it("空战","夜行人迎面刺剑")
	if a.leap<=0.:
		a.phase=3
		sound("tile",a.pos)
		s.pursuit_until=s.tick+215
func clean_shot(a,target_pos):
	var from=a.pos+UP*1.32
	var to=target_pos+UP
	if not land.clear(from,to):return false
	for ally in n.values():
		if a==ally or not ally.active or ally.down>0. or ally.role!=a.role:continue
		var body=ally.pos+UP
		var closest=Geometry3D.get_closest_point_to_segment(body,from,to)
		if body.distance_squared_to(closest)<(.69 if ally.weapon=="shield" and ally.guard else .27):return false
	return true
func flag_loss(a,unit):
	if s.squad_flags.has(unit):return
	s.squad_flags[unit]=25
	for adj in [unit-1,unit+1]:
		if adj<0 or adj>=s.squads.size():continue
		for i in range(adj*10,mini((adj+1)*10,s.soldiers)):
			var ally=n["troop"+str(i)]
			if live(ally) and dist(ally.pos,a.pos)<12. and land.clear(ally.pos+UP,a.pos+UP):
				s.squad_flags[adj]=8
				break
	log_it("断旗","第 %d 队失旗，目击邻队 %s"%[unit+1,s.squad_flags])
func army_morale():
	var total=0
	var losses=[]
	losses.resize(s.squads.size())
	losses.fill(0)
	for i in range(s.soldiers):
		var a=n["troop"+str(i)]
		var unit=int(i/10.)
		if a.hp<=0.:a.morale_loss=10
		elif a.down>0. or (a.disarm>0. and a.intent not in ["rout","yield"]) or a.get("h_break",0)>s.tick:
			a.morale_loss=maxi(a.morale_loss,4)
		losses[unit]+=a.morale_loss
		if a.weapon=="flag" and not s.flag:flag_loss(a,unit)
	for unit in range(s.squads.size()):
		var value=maxi(0,100-losses[unit]-s.squad_flags.get(unit,0))
		s.squads[unit]=value
		total+=value
		if value>=30 or s.squad_rout.has(unit):continue
		s.squad_rout[unit]=s.tick
		var count=0
		for i in range(unit*10,mini((unit+1)*10,s.soldiers)):
			var a=n["troop"+str(i)]
			if not live(a) or a.weapon=="flag":continue
			if a.style=="brute" and a.hp>a.max_hp*.31:continue
			g.fight.cancel(a)
			a.intent="yield" if i%2 else "rout"
			a.guard=false
			a.retire_at=s.time+3.25
			a.disarm=4.
			if p.lock==a.id:p.lock=""
			count+=1
		log_it("队伍溃退","第 %d 队，%d 人弃阵，士气 %d"%[unit+1,count,value])
		if count>0:info("第 %d 队退了！小心两边补位。"%[unit+1],1.9,1)
	s.morale=roundi(float(total)/maxi(1,s.squads.size()))
	s.routed=s.squad_rout.size()==s.squads.size()
func shield_blocks(a):
	if not live(a) or a.weapon!="shield" or a.stun>0. or a.down>0. or a.disarm>0. or a.grace>0.:return false
	return a.guard or (a.attacking and not a.struck)
func escort(a,dt):
	if s.witness_wait:
		face(a,p.pos)
		return
	var gap=p.pos.x-a.pos.x
	var road=p.pos-Vector3.RIGHT*.94+Vector3.BACK*.37
	if p.pos.x>170.:road=at(175,20)
	if a.pos.x>=171.8 and p.pos.x>170.:
		face(a,p.pos)
		return
	if gap>11.9 and p.pos.x<170.:
		face(a,p.pos)
		return
	var blocked=null
	var best=INF
	for i in range(s.soldiers):
		var b=n["troop"+str(i)]
		if b.pos.x<a.pos.x-.25 or b.pos.x>a.pos.x+1.44 or absf(b.pos.z-a.pos.z)>1.02:continue
		if not shield_blocks(b):continue
		if b.pos.x<best:
			blocked=b
			best=b.pos.x
	if blocked!=null and gap>.48:
		if a.get("h_call",0)<s.tick:
			a.h_call=s.tick+136
			info("谢六被拦住了！回身掩护，或把他带到侧翼。",1.92,2)
			log_it("被截","谢六 %s，盾手 %s"%[a.pos,blocked.id])
		if best<141.12 and s.breach>=1.33:
			road=Vector3(a.pos.x,0.,s.breach_z)
		elif absf(p.pos.z-a.pos.z)>1.23:
			road=Vector3(a.pos.x-.06,0.,p.pos.z)
		elif best>141.5:
			var sign_z=-1. if blocked.pos.z>=a.pos.z else 1.
			road=Vector3(a.pos.x,0.,a.pos.z+sign_z*1.47)
		else:
			face(a,blocked.pos)
			return
	var speed=5.31 if a.hp>17. else 4.16
	if gap>5.:speed+=.58
	if a.pos.distance_to(road)>.32:
		if not g.people.direct(a,road,speed,dt):g.people.go(a,road,speed,dt,.32)
	else:face(a,p.pos)
func reinforce(a,dt):
	if s.act!=20 or s.tick<132 or not live(a) or a.grace>0.:return false
	var idx=int(a.tag)
	# Only respond to a visible opening in front of one's own line. Walk there before blocking it.
	if idx not in [21,22,27,28] or a.weapon!="shield":return false
	if s.breach<1.33 and s.tick>a.get("h_relay",0):return false
	if s.breach>=1.33 and s.tick>a.get("h_relay",0):
		var flank=-1. if idx%10<5 else 1.
		a.h_goal=Vector3(140.,0.,s.breach_z-flank*(.57 if idx%10 in [2,7] else 1.6))
		a.h_relay=s.tick+155
		fx("dust",a.pos)
	if not a.has("h_goal"):return false
	if p.pos.x>145.2 and n.witness.pos.x>141.4:return false
	a.guard=a.disarm<=0.
	a.intent="line"
	if a.pos.distance_to(p.pos)<1.68:g.fight.wind_up(a,"hero")
	elif a.pos.distance_to(a.h_goal)>.17:g.people.direct(a,a.h_goal,2.61,dt)
	aim(a,p.pos,.092)
	return true
