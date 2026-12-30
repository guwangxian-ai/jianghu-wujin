extends "res://core/i_waves.gd"
## Joint sweeps -> one contact result -> reactions, event log, sound and impact.
const Sweep=preload("res://core/h_sweep.gd")
const Pose=preload("res://view/h_pose.gd")
var mutual=[]  # Only lives inside resolve(), never between simulation steps.
func hostile(a):
	if a.intent in ["yield","rout"]:return false
	if a.role=="thief":return s.cart.ambush and s.bag.status!="done"
	if a.role=="soldier":return s.battle==1
	if a.role=="brawler":return s.brawl==1
	if a.role=="duelist":return s.duel
	if a.role=="master":return s.spar
	if a.role=="escort":return g.bag_held() and s.cart.hero_first
	return a.intent=="pursue" and g.wanted()
func target(dir,reach,arc=.55,any=false,allow_high=false):
	var best=INF
	var id=""
	for a in n.values():
		if not ready_person(a) or a.intent in ["yield","rout"] or a.role in ["patient","friend","spectator"] or a.id=="witness" and s.battle==1:continue
		if not any and not hostile(a):continue
		var v=a.pos-p.pos
		var length=v.length()
		if length>reach or (not allow_high and abs(v.y)>1.78):continue
		var align=dir.dot(flat(v).normalized())
		if align<arc and length> .48:continue
		if not land.clear(p.pos+UP*1.2,a.pos+UP):continue
		var score=length+(1.-align)*3.2+(0. if hostile(a) else 2.7)
		if a.id==p.lock:score-=1.8
		if score<best:best=score;id=a.id
	return id
func wind_up(a,who):
	if a.attacking or a.cool>0. or a.stun>0. or a.down>0. or a.disarm>2.36:return
	if who=="hero" and (g.people.active_attacks>=2 or p.life>0.):return
	if who!="hero" and not ready_person(n[who]):return
	var actor=p if who=="hero" else n[who]
	if abs(a.pos.y-actor.pos.y)>1.64 or not land.clear(a.pos+UP,actor.pos+UP):return
	a.attack="thrust" if a.weapon=="spear" else ("bash" if a.weapon=="shield" else "cut")
	if a.disarm>0.:a.attack="fist"
	a.target=who
	a.guard=false
	a.attacking=true
	a.atk_t=0.
	a.wind=.58 if a.attack=="cut" else .72
	if a.role=="duelist":a.wind=.47 if a.hp<40. else .61
	a.rec=.42
	g.people.style_attack(a)
	
	if g.config.assist:a.wind+=.24
	a.struck=false
	face(a,actor.pos)
	a.aim=a.face
	if who=="hero":
		g.people.active_attacks+=1
		sound("warn",a.pos)
func cancel(a):
	a.attacking=false
	a.attack=""
	a.struck=false
	a.cool=maxf(a.cool,.48)
func whiff():
	if p.h_kind!="" or p.i_armed:return
	p.h_kind="miss"
	p.combo=0
	p.manual=0
	p.h_hint=""
	stat("挥空")
	prompt_h("挥空",15)
	trace_h("挥空","",p.h_prev[1] if p.h_prev else p.pos)

func mark_contact(a,kind):
	if not p.h_hits.has(a.id):p.h_hits.append(a.id)
	if p.h_contact<0 or kind in ["lift","break"]:
		p.h_contact=s.tick
		p.h_kind=kind
	p.did_hit=true
	p.combat=4.
	g.law.noise(p.pos,12.,"hit")

func hit_slice():
	var id=p.h_id
	if id<=0:return
	var now=Pose.weapon(p)
	var prev=p.h_prev if p.h_prev else now
	p.h_prev=now
	if id==13:
		if p.school_h==1:stop_front_arrows()
		return
	if id in [14,15] and p.school_h==1:stop_front_arrows()
	if p.h_frame<p.h_wind or p.h_frame>=p.h_wind+p.h_active:return
	if not p.i_armed:
		p.i_armed=true
		release_wave()
	if id not in [14,15,16,18,20]:
		var lines=Sweep.sample(prev,now)
		contacts_h(lines)
	if p.h_id==id and p.h_frame==p.h_wind+p.h_active-1:whiff()

func contacts_h(lines):
	var id=p.h_id
	var cut=p.h_id in [4,6,8,9,11,12,14,15,16]
	if not cut and p.h_hits:return
	var contacts=[]
	# First impact on a solid truncates the segment. An already broken obstacle
	# stops this frame and disappears from subsequent samples.
	var origin=p.pos+UP*1.13
	var obstacle=-1
	var stop
	for i in range(lines.size()):
		var ln=lines[i]
		var t=land.trace(origin,ln[1],.025)
		if t>.997:continue
		stop=origin.lerp(ln[1],t)
		obstacle=i
		ln[1]=stop
		break
	if obstacle>=0:lines.resize(obstacle+1)
	for a in n.values():
		if not ready_person(a) or a.id in p.h_hits or contact_book(s.stats.attack).has(a.id) or a.role in ["patient","friend","spectator"] or s.battle==1 and a.id=="witness":continue
		if a.intent in ["yield","rout"] and s.scene!=0:continue
		if a.pos.distance_squared_to(p.pos)>18.:continue
		if s.act in [18,19,20,21] and not available_enemy(a):continue
		var margin=.21 if p.school_h==0 and p.h_q_until>s.tick else .058
		var due=a.attacking and not a.struck and a.wind-a.atk_t<=margin
		var impact=Sweep.vs_enemy(a,p,lines,due)
		if impact.is_empty():continue
		var point=impact[2]
		if not land.clear(origin,point) or not land.clear(origin,a.pos+UP*(1.04+a.get("launch",0.))):continue
		var key=impact[0]*10.+point.distance_to(origin)
		contacts.append([key,a.order,a.id,impact[1],point])
	contacts.sort_custom(func(l,r):return l[1]<r[1] if l[0]==r[0] else l[0]<r[0])
	for event in contacts:
		if p.h_id!=id or not p.h_active:break
		var a=n[event[2]]
		if not ready_person(a) or a.id in p.h_hits:continue
		var kind=event[3]
		var point=event[4]
		if not p.h_meta:p.h_meta={"point":point,"part":kind,"id":a.id}
		if kind=="clash":
			contact_book(s.stats.attack)[a.id]=true
			if p.school_h==0 and p.h_q_until>s.tick:cross_blade(a,point,true)
			else:cross_blade(a,point,false)
			break
		contact_book(s.stats.attack)[a.id]=true
		var before=a.poise
		var values=FORMS.numbers(p.school_h,id)
		var pressure=values[1]+(5 if p.school_h==1 and p.h_ready else 0)
		if kind=="guard":
			meet_guard(a,point,pressure)
			break
		var dir=flat(a.pos-p.pos).normalized()
		if dir==Vector3.ZERO:dir=p.dir
		var force=FORMS.FORCE[p.school_h][id]
		if id==5 and p.chain==5:force=1.45
		if p.wall_strike>0. and id==8:
			force=9.
			stat("蹬墙追击")
		if id==4:dir=(p.dir+p.dir.cross(UP)*p.h_side*.37).normalized()
		# If the two bodies are reached in the same step, and no blade or
		# shield met the incoming line first, both retain their strike.
		if a.attacking and a.target=="hero" and not a.struck and a.attack!="arrow" and a.atk_t+STEP>=a.wind:
			var trade=Sweep.enemy_line(a,p.pos,STEP)
			if trade:mutual.append([a.duplicate(),trade])
		var lift=id==7 and (p.chain==3 or a.get("h_break",0)>s.tick)
		mark_contact(a,"lift" if lift else "hit")
		a.h_part=kind
		hit_npc(a,values[0],pressure,dir,force,"hero",p.atk,point)
		if p.h_id!=id:return
		trace_h("挑起" if lift else "直击",a.id,point,before,a.poise,s.tick+roundi(a.stun/STEP))
		if not cut:break
	if p.h_id!=id or p.h_active<=0:return
	if obstacle>=0 and (not p.h_hits or cut):
		var broken=false
		for obj in land.near(stop):
			if obj.on and obj.key.begins_with("inn_frag") and obj.box.grow(.07).has_point(stop):
				if id in [5,6,9,11,12,15,16,17,19]:broken=g.story.shatter_piece(int(obj.key.trim_prefix("inn_frag")),p.dir)
				break
		if not broken:
			result_fx("spark",stop,-p.dir,3,"guard")
			p.push-=p.dir*1.35
			p.h_kind="wall"
			prompt_h("碰壁")
			stagger_end(maxi(10,p.h_length-p.h_frame))
		trace_h("破物" if broken else "碰壁","",stop)
		return
	if p.h_frame==p.h_wind and s.scene not in [18,21] and not close_to(at(28,32),7.):
		var type="blade" if p.school_h==0 else "palm"
		if id==11:type="wave" if p.school_h==0 else "heavy"
		g.story.melee(type,p.dir,1.73)
		if id in [9,11,16]:damage_props(p.pos,p.dir,1.76,.54)

func cross_blade(a,point,perfect):
	mark_contact(a,"clash")
	cancel(a)
	p.h_queue={}
	a.h_part="blade"
	a.impact=p.dir
	a.hit=.15
	a.push=p.dir*1.7
	if not p.ground and p.borrow<2:
		p.borrow+=1
		p.vel.y=maxf(3.3,p.vel.y)
		p.vel+=p.dir*1.65
		award(s.stats.attack,15)
		stat("借剑")
	if perfect:
		a.stun=21.*STEP
		p.h_q_until=0
		p.counter=15.1*STEP
		p.counter_id=a.id
		p.qi=minf(100.,p.qi+6.)
		award(s.stats.attack,20)
		end_form()
		stat("截招")
		prompt_h("截锋")
		result_fx("parry",point,p.dir,6,"parry")
	else:
		a.stun=10.*STEP
		p.push=-p.dir*2.1
		p.h_part="blade"
		p.impact=-p.dir
		p.hit=.14
		stat("交刃")
		prompt_h("交刃")
		result_fx("spark",point,p.dir,3,"guard")
		stagger_end(10)
	trace_h("截招" if perfect else "交刃",a.id,point,a.poise,a.poise,s.tick+roundi(a.stun/STEP))

func meet_guard(a,point,pressure):
	var before=a.poise
	a.h_part="blade"
	a.impact=p.dir
	a.hit=.12
	p.h_queue={}
	p.combo=0
	p.manual=0
	a.h_chain=0
	a.h_blocked=true
	if a.get("h_parry",-1)>=s.tick or (s.scene==21 and s.drill==4 and a.id=="gang0" and s.tick<=30):
		mark_contact(a,"parry")
		p.h_balance=s.tick+21
		p.stun=21.*STEP
		p.hit=.15
		p.push=-p.dir*3.1
		p.impact=-p.dir
		p.h_part="blade"
		a.cool=0.
		a.h_counter=s.tick+12
		prompt_h("被反制")
		result_fx("parry",point,-p.dir,6,"parry")
		stat("被反制")
		trace_h("被反制",a.id,point,before,before,s.tick)
		end_form()
		return
	a.h_pressure=s.tick
	a.poise=maxf(0.,a.poise-pressure)
	if a.poise<=0.:
		mark_contact(a,"break")
		break_guard(a,point)
		if p.h_move=="L6":
			a.launch=.02
			a.lift_speed=2.9
			a.push=p.dir*4.5
	else:
		mark_contact(a,"guard")
		a.stun=maxf(a.stun,7.*STEP)
		a.push=p.dir*1.15
		p.push=-p.dir*1.32
		stagger_end(maxi(10,p.h_length-p.h_frame))
		result_fx("spark",point,p.dir,3,"guard")
		prompt_h("被挡")
		stat("被挡")
	trace_h("破架" if a.poise<=0. else "被挡",a.id,point,before,a.poise,s.tick+roundi(a.stun/STEP))

func break_guard(a,point):
	a.guard=false
	a.poise=0.
	a.h_break=s.tick+30
	a.h_last_stun=a.h_break
	a.stun=.5
	a.hit=.23
	cancel(a)
	p.break_time=.5
	p.break_id=a.id
	if p.atk not in SUPERS and available_enemy(a):award(s.stats.attack,20)
	stat("破架")
	prompt_h("破架",30)
	result_fx("crack",point,p.dir,7,"crack")

func hit_npc(a,damage,posture,dir,force=0.,source="hero",type="palm",point=null,wave={}):
	if not ready_person(a):return false
	if point==null:point=a.pos+UP
	if g.story.read_blade(a,type,source):return false
	var eligible=source=="hero" and (available_enemy(a) or (a.role=="brawler" and s.brawl==1 and a.intent not in ["rout","yield"]))
	var intercepted=a.attacking and not a.struck and a.target in ["witness","brother","cartman"]
	var hero=source=="hero"
	var seq=wave.get("seq",s.stats.attack)
	var move=wave.get("move",p.h_id)
	var chain=wave.get("chain",p.chain)
	var air=wave.get("air",not p.ground)
	var ultimate=type in SUPERS
	var launcher=hero and move==7 and (chain==3 or a.get("h_break",0)>s.tick)
	var follow=hero and (chain in [4,5,6] or ultimate)

	var broken=hero and a.guard and a.poise<=posture and a.face.dot(-dir)>.49 and type=="dragon"
	if not hero and a.guard and a.face.dot(-dir)>.5:
		a.poise=maxf(0.,a.poise-posture)
		a.h_pressure=s.tick
		fx("spark",point,dir)
		if a.poise>0.:return false
	a.hp=maxf(0.,a.hp-damage)
	a.impact=dir
	a.hold=.19
	a.hit=.23
	a.guard=false
	a.h_pressure=s.tick
	if hero:
		if a.role=="brawler":g.people.join_brawl()
		if g.law.officer(a):
			g.law.incident("resist",a.pos,3 if s.heat>0 else 2,a.id)
		elif not (a.role in ["thief","brawler","soldier","duelist"] or (a.id=="master" and s.spar)):
			g.law.incident("assault",a.pos,2,a.id)
			s.cart.civilian=true
			a.flee=2.75
			a.danger=p.pos
			if a.id=="vendor":g.story.smash("hero")
		if a.role=="duelist" and not s.duel and s.snow!=1:g.story.start_duel()
		if a.role=="thief" and not s.cart.stolen and (g.law.sees(n.esc1,p.pos,true) or g.law.sees(n.esc2,p.pos,true)):s.cart.helped=true
		if a.intent=="yield":g.law.incident("assault",a.pos,2,a.id)
	if a.role=="thief":
		s.cart.tied=0.
		if (type in ["heavy","point","wave","riposte"] or type in SUPERS) and s.bag.owner=="thief":g.cargo.drop("thief",true)
	var protection=a.get("h_free",0)>s.tick and not (launcher or follow)
	var stun=21 if move in [1,2,3,4,8] else 25
	if not protection:
		cancel(a)
		a.h_chain=(a.get("h_chain",0)+1 if a.get("h_last_stun",0)>s.tick else 1)
		a.stun=maxf(a.stun,stun*STEP)
		a.h_last_stun=s.tick+roundi(a.stun/STEP)
		if a.h_chain>=6 and not ultimate:
			a.h_free=a.h_last_stun+10
			a.h_chain=6
		if force>0.:
			a.push=dir*force
			a.collided=false
			a.h_wall=false
			a.h_seq=seq if eligible and not ultimate else -1
			a.grace=.62 if hero else 0.
			if force>=9.:
				a.launch=maxf(.01,a.get("launch",0.))
				a.lift_speed=clampf(force*.27,2.4,6.)
	if launcher and a.hp>0.:
		a.launch=.04
		a.lift_speed=8.25
		a.stun=.6
		a.h_break=0
		a.h_last_stun=s.tick+36
		a.poise=30.
		stat("挑起")
		fx("wind",point,UP)
	elif hero and move in [8,5,19,14] and force<6. and a.hp>0. and (air or a.get("launch",0.)>.08):
		a.launch=maxf(.05,a.get("launch",0.))
		a.lift_speed=clampf((1.72-a.launch)*3.5+1.25,-1.3,5.4)
	elif hero and move in [9,16,20] and a.get("launch",0.)>.1:
		a.lift_speed=-8.
	if a.weapon=="flag" and (force>4. or a.hp<=0.):
		s.flag=false
		s.formation=2
		info("旗令已断  ·  盾阵松动",2.4,1)
	if hero:
		var final=move in [15,16] or (chain==6 and move==9)
		var heavy=force>=7. or move in [5,6,7,9,10,11,15,16,18,20]
		var first=p.last_contact!=seq and not contact_book(seq).has("_marked")
		if first:
			contact_book(seq)["_marked"]=true
			var frames=8 if final else (1 if move==14 else (4 if heavy else 2))
			result_fx("finisher" if final else ("impact" if heavy else "hit"),point,dir,frames,"boom" if final else ("heavy" if heavy else "hit"))
		else:fx("impact" if heavy else "hit",point,dir)
		if broken:break_guard(a,point)
		elif first:prompt_h("挑起" if launcher else ("反击" if move==10 else ("重击" if heavy else "命中")),16)
		if eligible:
			stat("命中")
			if first:
				p.last_contact=seq
				if not ultimate:
					p.manual+=1
					stat("手动出招")
					s.combat_log["手动连击"]=maxi(s.combat_log.get("手动连击",0),p.manual)
				else:stat("绝招命中段")
				p.combo+=1
				p.combo_time=1.25
			p.h_true=0 if protection else a.get("h_chain",1)
			s.combat_log["最长真连"]=maxi(s.combat_log.get("最长真连",0),p.h_true)
			if intercepted:stat("护卫")
			if not ultimate:
				var reward=10 if chain>1 else 8
				if move>=17:reward=12
				if air or heavy:reward=15
				if intercepted or move==10:reward=20
				award(seq,reward)
				if first and chain==6 and move==9:
					gain(25)
					stat("六式贯通")
				if a.hp<=0. and not contact_book(seq).has("_kill"):
					contact_book(seq)["_kill"]=true
					gain(20)
			if move==15 and p.school_h==0:fx("slash",p.pos+UP*1.4,point)
	if a.hp<=0.:
		a.down=85. if a.role in ["brawler","soldier"] else 22.
		a.poise=30.
		a.immune=a.down+.8
		g.cargo.drop(a.id,true)
		cancel(a)
		if a.id=="blade" and s.duel:g.story.end_duel(true)
		if a.id=="master" and s.spar:g.story.end_duel(true)
	if a.id=="witness" and a.hp<=0. and s.battle==1:g.story.battle_end(false)
	if a.id=="cartman" and a.hp<=0. and s.help_cart:
		s.help_cart=false
		g.trust(-1,"接应失约")
		info("车夫受伤，转往醉月楼安置师兄。")
	return true

func in_arc(a,loc,reach):
	var dir=flat(loc-a.pos)
	return dir.length_squared()<=reach*reach and absf(a.pos.y-loc.y)<=1.62 and dir.normalized().dot(a.aim)>=.52 and land.clear(a.pos+UP,loc+UP)
func hit_hero(a,damage,point=null,zone="chest",arrow=false):
	if p.life>0. or p.hp<=0. or p.down>0.:return
	if p.atk in SUPERS or p.i_guard>0:
		fx("spark",p.pos+UP,-p.dir)
		stat("护体")
		return
	if point==null:point=p.pos+UP
	var v=flat(p.pos-a.pos).normalized()
	var front=p.face.dot(-v)>=.5
	var guarding=p.block and front
	var before=p.poise
	p.h_pressure=s.tick
	p.combat=4.
	p.impact=v
	p.h_part=zone
	if guarding and s.tick-p.h_guard<6 and s.tick>=p.h_blocked:
		if not arrow:
			cancel(a)
			a.stun=21.*STEP
			a.h_balance=s.tick+21
			a.hit=.14
			a.impact=-v
			a.h_part="blade"
		s.stats.parry+=1
		stat("精防")
		p.counter=12.1*STEP
		p.counter_id=a.id
		p.h_guard=-99
		if p.school_h==0:p.qi=minf(100.,p.qi+6.)
		gain(20)
		sound("parry",point)
		fx("parry",point,-v)
		freeze(6)
		prompt_h("精防",12)
		trace_h("精防",a.id,point,before,p.poise,s.tick+21)
		if s.master_trial:g.story.learn()
		return
	p.h_part="blade" if guarding else zone
	p.hit=.18
	p.use=0.
	p.use_id=""
	var brace=p.h_q_until>s.tick and p.school_h==1 and front
	if brace:p.h_q_until=0
	p.poise=maxf(0.,p.poise-(11. if guarding or brace else 16.))
	if guarding:
		p.h_blocked=s.tick+7
		p.stun=7.*STEP
		s.stats.guard+=1
		prompt_h("格挡",12)
		stat("格挡")
		freeze(3)
		if not brace:p.push=v*1.35
	else:
		if p.h_free<=s.tick or p.atk!="":
			end_form()
			p.h_stance=0
			p.nine=0.
			p.h_queue={}
			p.h_chain=p.h_chain+1 if p.h_last_stun>s.tick else 1
			var frames=21 if a.attack in ["cleave","bash"] else 15
			p.h_last_stun=s.tick+frames
			if p.h_chain>=3:p.h_free=p.h_last_stun+12
			p.stun=maxf(p.stun,frames*STEP)
		if not brace:p.push+=v*2.15
		p.counter=0.
		p.combo=0
		p.manual=0
		p.hp=maxf(0.,p.hp-damage*(.55 if g.config.assist else 1.))
		if p.load=="brother":s.companion_hp=maxf(0.,s.companion_hp-damage*.39)
		freeze(3)
		prompt_h("中招",13)
		gain(5)
		stat("受创")
	sound("guard" if guarding else "hurt",point)
	fx("spark" if guarding else "hit",point,v)
	if p.poise<=0. and p.h_break<=s.tick and p.h_free<=s.tick:
		reset_chain()
		p.h_break=s.tick+30
		p.stun=.5
		freeze(7)
		fx("crack",point,v)
		g.cargo.drop("hero",true)
		if p.load!="":g.story.put_down()
		if p.ride:g.story.dismount()
		prompt_h("架势尽失",30)
	trace_h("格挡" if guarding else "受创",a.id,point,before,p.poise,s.tick+roundi(a.stun/STEP))

func incoming_damage(a):
	if a.attack=="cleave":return 16.
	if a.attack=="stab":return 8.
	return 14. if a.role=="duelist" else (8. if a.role=="soldier" else 10.)

func npc_strike(a):
	var actor=p if a.target=="hero" else n[a.target]
	if a.attack=="arrow":
		if not g.people.clean_shot(a,actor.pos):return
		var from=a.pos+UP*1.34
		var tip=a.aim*maxf(1.,dist(a.pos,actor.pos))+UP*(actor.pos.y-a.pos.y-.25)
		if s.arrows.size()<18:
			s.arrows.append({"pos":from,"vel":tip.normalized()*22.,"origin":a.id,"target":a.target,"ttl":.98})
			sound("arrow",from)
		return
	var hit=Sweep.enemy_line(a,actor.pos)
	if hit.is_empty() or not land.clear(a.pos+UP,actor.pos+UP):
		if a.target=="hero" and p.dodge_age<=5.01*STEP and Sweep.enemy_line(a,p.dodge_from):perfect_dodge(a)
		return
	var dmg=incoming_damage(a)
	if a.target=="hero":hit_hero(a,dmg,hit[1],hit[0])
	else:hit_npc(actor,dmg,18.,a.aim,2.5,a.id,"cut",hit[1])

func stop_front_arrows():
	var count=0
	for i in range(s.arrows.size()-1,-1,-1):
		var bolt=s.arrows[i]
		var delta=bolt.pos-p.pos-UP
		if delta.length()>3. or delta.dot(p.dir)<.0 or flat(bolt.vel).normalized().dot(p.dir)>-.71:continue
		if not land.clear(p.pos+UP,bolt.pos):continue
		fx("spark",bolt.pos,-bolt.vel.normalized())
		s.arrows.remove_at(i)
		count+=1
		stat("截箭")
	if count:sound("metal",p.pos)

func arrows_step():
	for i in range(s.arrows.size()-1,-1,-1):
		var bolt=s.arrows[i]
		var a=n[bolt.origin]
		var victim=p if bolt.target=="hero" else n[bolt.target]
		if not a.active or not hostile(a) or victim.hp<=0.:
			s.arrows.remove_at(i)
			continue
		if s.climate in [4,6]:bolt.vel.x+=s.wind*STEP*2.8
		var finish=bolt.pos+bolt.vel*STEP
		bolt.ttl-=STEP
		if bolt.ttl<=0. or not land.clear(bolt.pos,finish):
			fx("spark",bolt.pos,bolt.vel.normalized())
			s.arrows.remove_at(i)
			continue
		var blocked=false
		if s.battle==1:
			for id in g.people.troops:
				var shield=n[id]
				if not shield.active or not shield.guard or shield.weapon!="shield" or shield.pos.distance_squared_to(finish)>5.:continue
				var pt=Sweep.shield(shield,[bolt.pos,finish])
				if pt!=null:
					fx("spark",pt,shield.face)
					blocked=true
					break
		if blocked:
			s.arrows.remove_at(i)
			continue
		bolt.pos=finish
		if dist(finish,victim.pos)<.45 and absf(victim.pos.y+.98-finish.y)<.93:
			if bolt.target=="hero":hit_hero(a,9.,finish,"chest",true)
			else:hit_npc(victim,6.,10.,flat(bolt.vel).normalized(),2.,a.id,"dart")
			s.arrows.remove_at(i)
		elif bolt.target=="hero" and p.dodge_age<.21 and not bolt.get("passed",false):
			# Award once, only after the arrow has passed the player and the original lane.
			var flight=flat(bolt.vel).normalized()
			var prior=flat(finish-p.dodge_from)
			var now=flat(finish-p.pos)
			if prior.dot(flight)>=0. and now.dot(flight)>=0.:
				bolt.passed=true
				if prior.slide(flight).length()<.45 and now.slide(flight).length()>=.45 and absf(finish.y-p.dodge_from.y-.98)<.93:
					perfect_dodge(a)

func resolve():
	if p.block and p.lock!="":p.face=aiming()
	hit_slice()
	if s.i_waves:step_waves()
	for entry in mutual:
		var foe=entry[0]
		if n[foe.id].attacking:continue
		hit_hero(foe,incoming_damage(foe),entry[1][1],entry[1][0])
		stat("互中")
	mutual.clear()
	if not s.arrows.is_empty():arrows_step()
	for a in n.values():
		if not a.active:continue
		if a.attacking:
			a.atk_t+=STEP
			if a.atk_t>=a.wind and not a.struck:
				a.struck=true
				npc_strike(a)
			if a.atk_t>=a.wind+a.rec:
				cancel(a)
				a.cool=1.37 if a.role!="duelist" else .66
		if a.get("launch",0.)>0.:
			a.launch=maxf(0.,a.launch+a.lift_speed*STEP)
			a.lift_speed-=22.*STEP
			if a.launch<=0.:fx("dust",a.pos)
		if a.push.length_squared()>.0001 and a.leap<=0.:
			var q=a.pos+a.push*STEP
			if a.grace>0. and a.push.length_squared()>81.:
				damage_props(q,a.push.normalized(),1.14,-1.)
				if not a.get("collided",false):
					for b in n.values():
						if a==b or q.distance_squared_to(b.pos)>.62 or not available_enemy(b) or (b.pos-q).dot(a.push)<0.:continue
						b.push+=a.push*.48
						b.stun=maxf(.26,b.stun)
						b.hit=.21
						b.impact=a.push.normalized()
						cancel(b)
						a.collided=true
						fx("crash",b.pos+UP,b.impact)
						if p.crash_cd<=0.:
							sound("crash",b.pos)
							p.crash_cd=.16
						stat("撞人")
						break
			if a.grace>0.:
				if not s.broken and absf(q.x-40.)<2.63 and absf(-q.z-36.)<1.27:g.story.smash("hero")
				if q.distance_to(s.block.pos)<1.4:g.cargo.push_block(a.push,5.)
			if land.fits(q,.211,1.55):
				var ground=land.ground(q,a.pos.y+.26)
				if ground[1]!="water":
					a.pos=q
					if s.act in [18,19] and a.role=="brawler" and q.y-ground[0]>.75:
						g.people.tactics.begin_fall(a)
					else:a.pos.y=ground[0]
			elif a.grace>0. and a.push.length_squared()>42.:
				fx("crash",a.pos+UP,a.push.normalized())
				sound("crash",a.pos)
				a.stun=maxf(.48,a.stun)
				if not a.get("h_wall",false):
					a.h_wall=true
					award(a.get("h_seq",-1),20)
					if a.hp>0.:hit_npc(a,4.,0.,a.push.normalized(),0.,"wall","wall")
				a.push*=-.16
				cancel(a)
				stat("撞墙")
			a.push=a.push.move_toward(Vector3.ZERO,25.*STEP)
		if a.down>0.:
			a.down=maxf(0.,a.down-STEP)
			if a.down<=0. and a.hp<=0.:
				a.hp=a.max_hp*.72
				if a.role in ["soldier","brawler"]:a.active=false
				elif a.role=="thief" and s.bag.status!="sealed":a.active=false
				else:a.pos=a.home
		if a.stun>0.:a.stun=maxf(0.,a.stun-STEP)
		if a.immune>0.:a.immune=maxf(0.,a.immune-STEP)
		if a.hit>0.:a.hit=maxf(0.,a.hit-STEP)
		if a.disarm>0.:a.disarm=maxf(0.,a.disarm-STEP)
		if a.cool>0.:a.cool=maxf(0.,a.cool-STEP)
		if a.grace>0.:a.grace=maxf(0.,a.grace-STEP)
		if a.get("h_break",0)>0 and a.h_break<=s.tick:
			a.h_break=0
			a.poise=30.
		if a.stun<.00001:a.stun=0.
		if a.poise<60. and s.tick-a.get("h_pressure",-99)>=60 and a.down<=0.:a.poise=minf(60.,a.poise+STEP*12.)
	if p.hp<=0.:reset_chain(true)
	g.law.fall()
