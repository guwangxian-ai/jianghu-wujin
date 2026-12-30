extends "res://core/system.gd"
## Shared world encounter rules. State is entirely inside s and actor dictionaries.
const INN_LINE=[
	Vector2(28.,30.8),Vector2(26.86,32.1),Vector2(29.18,31.57),
	Vector2(26.43,29.81),Vector2(29.56,29.8),Vector2(31.73,29.33),
	Vector2(31.64,34.73),Vector2(25.21,34.51),Vector2(26.5,34.75),
	Vector2(29.26,34.88),Vector2(24.36,30.56),Vector2(28.,33.42)]
const ROOFS=[Vector3(24.6,5.12,-48),Vector3(29.6,5.,-48),Vector3(36.72,5.,-48),Vector3(41.45,5.,-48)]
const FUGITIVE_EXIT=Vector3(54.,0.,-40.6)
const DRILLS=["自由交锋","进身受剑","横刀格挡","撤步诱空","迎刃反制","盾枪夹击","固定盾靶","长枪截击"]
func _init(game):
	super(game)
	s.merge({"inn_shift":{},"inn_flying":{},"inn_alarm":0,"guarded_time":0,"witness_wait":false,
		"i_reinforcements":0,"i_arrival":0,"breach":0.,"breach_z":-20.,"squads":[],"squad_flags":{},"squad_rout":{},
		"next_report":0,"pursuit_until":0,"flight_edge":0,"pursuit_street":false})
func act_target():
	if s.act in [18,21]:
		var q=Vector3.INF
		for i in range(INN_LINE.size()):
			var a=n["gang"+str(i)]
			if standing(a) and p.pos.distance_squared_to(a.pos)<p.pos.distance_squared_to(q):q=a.pos
		return q
	if s.act==19:return n.gang0.pos
	if s.act==20:return n.witness.pos if s.witness_wait or not close_to(n.witness.pos,9.) else at(175.,20.)
	return Vector3.INF
func escape_point():
	# The rooftop duel allows a full bridge-length chase after a knockdown.
	return at(81.,40.6) if s.scene==22 else FUGITIVE_EXIT
func standing(a):
	return a.active and a.hp>0. and a.intent not in ["rout","yield"]
func read_blade(a,type,source):
	# Reading an opening can only affect the next decision, never undo a contact.
	if source!="hero":return false
	if a.id=="gang0" and s.act==18 and type=="riposte" and p.school_h==0:
		# S10 is a confirmed riposte. Morale resolves after damage, never on a blocked sword.
		a.h_disarm_until=s.tick+5
	if a.id=="gang0" and s.act==19:
		if not a.get("engaged",false):
			log_it("截敌","%s 在 %s 首次接触，夜行人 %s"%[type,p.pos,a.pos])
		a.engaged=true
		s.pursuit_until=s.tick+420
	if not s.duel or a.id!="blade" or s.duel_round<=0:return false
	if s.time>s.read_until or type!=s.read_kind:s.read_count=0
	s.read_kind=type
	s.read_count+=1
	s.read_until=s.time+1.36
	if s.read_count>=2 and a.disarm<=0.:
		a.h_read_at=s.tick+9
		log_it("识破","叶青记下 %s，九步后尝试守反"%type)
	return false
func shatter_piece(i,dir):
	if i<0 or i>=land.INN_WOOD.size() or s.inn_ruin.has(i):return false
	var b=land.named["inn_frag"+str(i)]
	if not b.on and not (s.scene==0 and i<2):return false
	var first=s.inn_ruin.is_empty()
	s.inn_ruin[i]={"time":s.time,"dir":flat(dir).normalized()}
	s.inn_flying.erase(i)
	fx("crash",b.pos,dir)
	sound("crash",b.pos)
	log_it("破窗" if i==10 else ("破屏" if i>=8 else "破物"),"醉月楼 %d，%s"%[i,b.pos])
	land.sync(s)
	if s.scene==0 and first:
		g.law.incident("damage",b.pos,1,"inn")
		g.story.reputation(-1,"砸了醉月楼的桌案")
		info("沈娘记下了损失  ·  回醉月楼赔钱可修复。",3.,2)
	return true
func smash_wood(center,aim,reach,cone):
	if absf(center.x-28.)>reach+6. or absf(center.z+32.)>reach+5. or center.y>4.1:return false
	var result=false
	for i in range(land.INN_WOOD.size()):
		if s.inn_ruin.has(i):continue
		var b=land.named["inn_frag"+str(i)]
		if not b.on and not (s.scene==0 and i<2):continue
		if center.y>b.h+.46 or center.y+1.47<b.lo:continue
		var q=b.pos
		var v=flat(q-center)
		var span=maxf(b.w,b.d)*.46
		if v.length()>reach+span or v.length()>span and flat(aim).dot(v.normalized())<cone:continue
		if land.trace(center+UP*.97,q,.0,b.id)<.94:continue
		if shatter_piece(i,v if v.length()>.01 else aim):result=true
	return result
func encounter_offer():
	if p.down>0. or p.stun>0. or p.hp<=0. or not p.ground:return {}
	if s.act==20 and close_to(n.witness.pos,4.15) and clear_to(n.witness.pos):
		return {"id":"enc_wait","pos":n.witness.pos,"hold":0.,"version":0,"text":"谢六 · 跟我走" if s.witness_wait else "谢六 · 先避一避"}
	if not s.act in [18,21]:return {}
	var picked={}
	var best=INF
	for i in range(land.INN_WOOD.size()):
		var b=land.named["inn_frag"+str(i)]
		if not b.on or s.inn_flying.has(i) or absf(b.lo-p.pos.y)>.5:continue
		var v=flat(b.pos-p.pos)
		var ds=v.length()
		if ds>1.96 or ds>=best or p.face.dot(v.normalized())<.15:continue
		if land.trace(p.pos+UP,b.pos,0.,b.id)<.98:continue
		var verb="破窗跃下" if i==10 else ("撞开木屏" if i>=8 else ("推桌挡刀" if i<4 else "踢凳绊敌"))
		picked={"id":"enc_"+str(i),"pos":b.pos,"hold":0.,"version":0,"text":verb}
		best=ds
	return picked
func encounter_use(id):
	if encounter_offer().get("id","")!=id:return
	if id=="enc_wait":
		s.witness_wait=not s.witness_wait
		n.witness.refresh=0.
		log_it("护送","原地暂避" if s.witness_wait else "继续跟随")
		info("谢六  ·  我先在这里等。" if s.witness_wait else "谢六  ·  走！",1.48,1)
		return
	var i=id.trim_prefix("enc_").to_int()
	var b=land.named["inn_frag"+str(i)]
	var dir=flat(b.pos-p.pos).normalized()
	if i>=8:
		shatter_piece(i,dir)
		if i==10:
			# Keep carrying the player beyond the sill even if E is released immediately.
			p.push=dir*4.8
			p.vel=dir*5.8+UP*1.58
			p.ground=false
		return
	if s.inn_shift.has(i):
		shatter_piece(i,dir)
		return
	s.inn_flying[i]={"dir":dir,"born":s.tick,"hits":[]}
	log_it("推桌" if i<4 else "踢凳",str(i))
	fx("dust",b.pos,dir)
	sound("crash",b.pos)
func furniture_step():
	for i in s.inn_flying.keys():
		var f=s.inn_flying[i]
		var dt=s.tick-f.born
		var b=land.named["inn_frag"+str(i)]
		var dir=f.dir
		var current=s.inn_shift.get(i,Vector3.ZERO)
		var delta=dir*(.105 if i<4 else .147)
		if dt>14 or (delta+current).length()>1.5:
			s.inn_flying.erase(i)
			land.grid.clear()
			land.build_nav()
			continue
		var dest=b.pos+delta
		var stop=false
		for obj in land.near(dest):
			if not obj.on or obj==b or obj.lo>=b.h:continue
			if absf(dest.x-obj.pos.x)<.5*(b.w+obj.w) and absf(dest.z-obj.pos.z)<.5*(b.d+obj.d):
				stop=true
				break
		if stop:
			shatter_piece(i,dir)
			continue
		for k in range(12):
			var a=n["gang"+str(k)]
			if not standing(a) or a.id in f.hits or a.pos.y>b.h:continue
			if absf(dest.x-a.pos.x)>b.w*.5+.27 or absf(dest.z-a.pos.z)>b.d*.5+.27:continue
			g.fight.cancel(a)
			a.stun=maxf(.4,a.stun)
			a.push=dir*8.
			a.impact=dir
			a.hit=.17
			f.hits.append(a.id)
			fx("crash",dest,dir)
			stop=true
		if stop:
			shatter_piece(i,dir)
			continue
		s.inn_shift[i]=delta+current
		land.slide_piece(i,s.inn_shift[i])
func prepare_act(index):
	s.act=index
	s.act_end=s.time+([145.,84.,230.,180.][index-18])
	p.combat=3.
	if index==20:
		shield_line()
		return
	s.brawl=1
	s.brawl_engaged=true
	s.delay=s.time+90.
	s.remaining=INN_LINE.size() if index==18 else (2 if index==21 and s.drill==5 else 1)
	for i in range(s.remaining):
		var a=n["gang"+str(i)]
		var q=INN_LINE[i]
		a.pos=at(q.x,q.y,1.974 if i==10 else 0.) if index==18 else ROOFS[0]
		a.active=true
		a.intent="fight"
		a.title="青衣堂主" if i==0 else "快刀手"
		a.weapon="sword"
		a.style="captain" if i==0 else ""
		if i in [3,4]:
			a.title="伏刀客"
			a.style="assassin"
		elif i in [7,10]:
			a.title="铁臂刀客"
			a.style="brute"
		a.max_hp=124. if i==0 else (85. if a.style=="brute" else 48.)
		if index==18 and i>=4:a.active=false
		a.hp=a.max_hp
		a.cool=.38+fmod(i*.45,1.75)
		a.h_commit=0
		a.h_orders="probe"
		a.h_slot=i
		face(a,p.pos)
	var leader=n.gang0
	if index in [18,21]:
		p.pitch=.14
		n.inn.active=index==18
		n.inn.pos=at(32.96,32.4)
		n.inn.hp=68.
		n.inn.max_hp=68.
		for actor in [n.master,n.clerk]:actor.active=index==18
		for id in ["local0","local1","local2"]:
			n[id].active=index==18
		g.sky.force(0,200.,2)
		if index==18:
			n.local0.pos=at(27.,34.38)
			n.local1.pos=at(26.2,31.25)
			n.local2.pos=at(30.77,35.1)
			s.i_reinforcements=8
			s.i_arrival=400
			info("先破四刀  ·  护住沈娘，提防后巷伏兵。",2.6,2)
		else:
			leader.pos=at(28.,31.01)
			leader.title="刀客 · 沈七"
			leader.hp=84.
			leader.max_hp=84.
			leader.cool=.38
			if s.drill==5:
				n.gang1.pos=at(29.6,32.5)
				n.gang1.title="银枪手"
				n.gang1.weapon="spear"
				n.gang1.hp=47.
				n.gang1.max_hp=47.
				n.gang1.cool=.86
				face(n.gang1,p.pos)
			if s.drill in [5,6]:
				leader.title="重盾手"
				leader.weapon="shield"
				leader.style="brute"
				leader.guard=true
				leader.hp=64.
				leader.max_hp=64.
			elif s.drill==7:
				leader.pos=at(28.,32.12)
				leader.title="银枪手"
				leader.weapon="spear"
			if s.drill in [2,4]:leader.guard=true
			face(leader,p.pos)
			info("醉月楼  ·  "+DRILLS[s.drill]+"    双方零怒",2.,1)
		sound("metal",leader.pos)
	else:
		p.pitch=.12
		leader.title="夜行人 · 断雁"
		leader.max_hp=115.
		leader.hp=leader.max_hp
		leader.style="assassin"
		if s.scene==22:
			# The late encounter starts on the last roof. The same escape route
			# remains available if either fighter is swept down to the street.
			leader.pos=at(46.34,48.,5.)
			leader.title="白衣刀客 · 断雁"
			leader.max_hp=157.
			leader.hp=leader.max_hp
			leader.phase=1
			s.beat=3
			s.pursuit_until=720
			s.flight_edge=0
			s.act_end=s.time+75.
			face(leader,p.pos)
			p.lock="gang0"
			p.face=Vector3.RIGHT
			p.pitch=.21
			g.sky.force(0,171.,1)
			g.sky.set_clock(1320.)
			s.wet=.53
		else:
			g.sky.force(6,170.,2)
			s.wet=1.
			s.thunder=1.25
			info("北街  ·  蹬墙上屋，或沿街抄近路。",2.8,2)
	log_it("赴战",g.Routes.LIST[s.scene][0])
func shield_line():
	g.people.start_field(100)
	s.remaining=100
	p.pitch=.185
	g.sky.force(0,250.,1)
	s.clock=1340.
	# The volley has already cleared the friendly shield rank on the opening frame.
	for i in range(40):
		var a=n["troop"+str(i)]
		var row=int(i/10.)
		a.home=at(140.+row*2.38,20.+(i%10-4.5)*(1.14+row*.09))
		a.pos=a.home
		a.intent="line"
		if row==3:
			a.style="archer"
			a.title="连弩手"
			a.weapon="bow"
			a.hp=30.
			a.max_hp=a.hp
			var pos=at(139.25,20.+(i%10-4.5)*.97,1.49)
			var end=p.pos+Vector3(-.1,1.12,-(i%10-4.5)*.64)
			s.arrows.append({"pos":pos,"vel":(end-pos).normalized()*13.4,"origin":a.id,"target":"hero","ttl":1.3})
		elif row!=1:
			if a.style=="archer":a.style=""
			a.weapon="shield"
			a.title="重甲卫" if a.style=="brute" else "盾手"
			a.guard=true
		face(a,p.pos)
	sound("arrow",n.troop34.pos)
	log_it("箭雨","前排举盾，十弩齐发")
func end_act(ok):
	var index=s.act
	if index==0:return
	s.act=0
	s.act_fail=not ok
	p.lock=""
	if index in [18,19,21]:
		g.people.close_brawl(ok)
		if index in [18,21]:
			for actor in [n.inn,n.master,n.clerk,n.local0,n.local1,n.local2]:actor.active=true
	if not ok:
		g.fail_reason={18:"酒楼失守",19:("白衣刀客脱身" if s.scene==22 else "夜行人逃脱"),20:"护送失败",21:"落败 · 再试一招"}[index]
		info(g.fail_reason+"  ·  按 T 重试",4.,2)
		log_it("失手",g.fail_reason)
		return
	if index==20:return
	if index==21:
		g.done("醉月楼  ·  "+DRILLS[s.drill])
		return
	s.feud=mini(3,s.feud+1)
	g.story.reputation(1,"救下掌柜" if index==18 else "截下夜行人")
	if s.scene==22:
		g.done("落日决剑  ·  "+("瓦上封刀" if n.gang0.pos.y>3.45 else "长街截敌"))
		return
	if index==19:log_it("截获","夜行人 %s，玩家 %s，过檐 %s"%[n.gang0.pos,p.pos,s.beat])
	g.done("酒楼拔剑  ·  破十二刀" if index==18 else ("雨夜追杀  ·  飞檐截剑" if n.gang0.pos.y>3.45 else "雨夜追杀  ·  长街截敌"))
func breach_step():
	# Clearance is sampled from standing bodies near the front line, not from death counts.
	s.remaining=0
	var spans=[]
	for i in range(s.soldiers):
		var a=n["troop"+str(i)]
		if not standing(a):continue
		s.remaining+=1
		if a.down>0. or a.stun>0. or a.disarm>0. or absf(a.pos.x-140.)>1.05 or absf(a.pos.z+20.)>5.8:continue
		spans.append(a.pos.z)
	spans.sort()
	spans.append(-14.18)
	var prev=-25.82
	var widest=0.
	var middle=-20.
	for z in spans:
		if z-prev>widest:
			middle=(z+prev)*.5
			widest=z-prev
		prev=z
	s.breach=maxf(0.,widest-1.1)
	s.breach_z=middle
	var open=s.breach>=1.33
	if (s.beat==0)==open:
		s.beat=1 if open else 0
		if p.pos.x<=142. or n.witness.pos.x<=141.:
			info(("盾阵露出缺口  ·  护谢六过阵！" if open else "盾兵合拢  ·  换边走！"),1.65,1)
		log_it("阵线","%s 宽 %.2f 中心 %.2f"%["开" if open else "合",s.breach,middle])
	if s.tick>=s.next_report:
		s.next_report=s.tick+60
		log_it("护送","谢六 %s 气血 %d，存敌 %d，缺口 %.2f，士气 %s"%[n.witness.pos,n.witness.hp,s.remaining,s.breach,s.squads])
# Four guards inside, then two squads from opposite entrances. No spawn
# protection: a well-timed projectile really can catch them in the doorway.
func hall_reserves():
	if s.i_reinforcements<=0:return
	if s.remaining<=1:s.i_arrival=mini(s.i_arrival,s.tick+34)
	if s.tick>=s.i_arrival and not (p.atk in g.fight.SUPERS and s.remaining==0):
		var first=12-s.i_reinforcements
		var north=(first==4)
		if p.pos.z< -34.:north=false
		elif p.pos.z> -29.:north=true
		for j in range(4):
			var a=n["gang"+str(first+j)]
			a.active=true
			a.pos=at(28.+(j-1.5)*1.03,(36.53+.43*(j%2)) if north else (27.26-.49*(j%2)))
			a.cool=.24+j*.12
			a.h_commit=0
			a.h_posture="probe"
			face(a,p.pos)
			fx("dust",a.pos)
		s.i_reinforcements-=4
		s.remaining+=4
		s.i_arrival=s.tick+390
		sound("warn",n["gang"+str(first)].pos)
		var flank="北门" if north else "南门"
		info(flank+("伏刀客杀入  ·  踏桌迎击" if first==4 else "铁臂刀客压阵  ·  留神重劈"),2.,2)
		log_it("援兵",flank+" 四刀入楼")
	s.remaining+=s.i_reinforcements

func act_step():
	if not s.inn_flying.is_empty():furniture_step()
	if s.act==0:return
	p.combat=maxf(p.combat,.22)
	if s.act==20:
		if s.tick%5==0:breach_step()
		return
	s.remaining=0
	for i in range(INN_LINE.size() if s.act in [18,21] else 1):
		if standing(n["gang"+str(i)]):s.remaining+=1
	if s.act==18:
		hall_reserves()
		var far=not close_to(at(28,32),25.) and not close_to(act_target(),8.)
		s.inn_alarm=(s.inn_alarm+1) if far else 0
		if s.inn_alarm==60:info("青衣帮正在围攻掌柜，快回去！",3.,2)
		if n.inn.hp<=0. or s.inn_alarm>360:
			end_act(false)
			return
	if s.remaining==0:
		if p.atk not in g.fight.SUPERS:end_act(true)
	elif s.act==19:
		if n.gang0.pos.distance_to(escape_point())<1.:end_act(false)
	elif s.act==21 and (not close_to(at(28,32),10.) or s.time>=s.act_end):end_act(false)
	elif s.time>=s.act_end:end_act(false)
