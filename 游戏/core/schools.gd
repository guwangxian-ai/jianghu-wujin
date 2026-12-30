extends "res://core/arts.gd"
## Interpret directions at the instant of the command. Replays can send either ordered
## input events (real device) or a fixed-step axis and buttons (controller recording).
func aiming():
	if p.lock!="" and n.has(p.lock):
		var line=flat(n[p.lock].pos-p.pos).normalized()
		if line!=Vector3.ZERO:return line
	return g.forward()

func sector(axis,aim):
	if axis.length_squared()<.09:return ""
	var vec=g.forward()*axis.y+g.right_dir()*axis.x
	var forward=aim.dot(vec)
	var lateral=aim.cross(UP).dot(vec)
	var x="right" if lateral>0. else "left"
	var y="f" if forward>0. else "b"
	if is_equal_approx(absf(forward),absf(lateral)) and p.h_axis in [x,y]:return p.h_axis
	return y if absf(forward)>absf(lateral) else x

func remember(k):
	p.h_axis=k
	p.h_dirs.append([k,s.tick])
	if p.h_dirs.size()>2:p.h_dirs.pop_front()

func command(key,axis,seq):
	var aim=aiming()
	var d=sector(axis,aim)
	var id={"":1,"f":2,"b":3,"left":4,"right":4}[d]
	if p.h_dirs.size()==2:
		var one=p.h_dirs[0]
		var two=p.h_dirs[1]
		if two[1]-one[1]<=12 and s.tick-two[1]<=6 and (d==two[0] or d==""):
			id={"ff":5,"bf":6,"bb":7}.get(one[0]+two[0],id)
	# After the oblique second kick the target is often 45-60 degrees off
	# camera. Pulling back follows the known axis of the previous side-step.
	if p.h_move=="L15" and axis.y<-.5 and absf(axis.x)<.5:
		id=3
		if p.lock=="" and p.dir.dot(aim)>.98:aim=p.dir.rotated(UP,p.h_side*.74)
	var steer=(g.forward()*axis.y+g.right_dir()*axis.x).normalized()
	if key in ["attack","rage"]:p.h_dirs.clear()
	return {"key":key,"side":-1. if d=="left" else 1.,"id":id,"aim":aim,"steer":steer,"input":seq}

func input_h():
	var cmd={}
	var events=g.frame.get("events",[])
	var axis=g.frame.get("axis",Vector2.ZERO)
	var was_down=g.last.duplicate() if events else {}
	var have_motion=false
	var have_attack=false
	for edge in events:
		var key=edge[0]
		if key in ["left","right","f","b"]:
			if not edge[1]:
				was_down.erase(key)
				have_motion=true
				continue
			if was_down.has(key):continue
			was_down[key]=true
			have_motion=true
			if edge[1]:
				p.h_axis=key
				var d=sector(edge[2],aiming())
				if d!="" and (not p.h_dirs or p.h_dirs[-1][0]!=d or key==d):remember(d)
		elif edge[1] and key in ["attack","rage","jump"]:
			if key=="attack":have_attack=true
			if cmd.is_empty() or key=="rage" or (key=="attack" and cmd.key=="jump"):cmd=command(key,edge[2],edge[3])
	if not have_motion:
		var d=sector(axis,aiming())
		if d!="" and d!=sector(p.h_pre_axis,aiming()):remember(d)
	p.h_pre_axis=axis
	if g.hit("rage") and cmd.get("key","")!="rage":cmd=command("rage",axis,s.tick)
	elif not have_attack and g.hit("attack") and cmd.is_empty():cmd=command("attack",axis,s.tick)
	elif g.hit("jump") and cmd.is_empty():cmd=command("jump",axis,s.tick)
	return cmd

func end_form():
	p.i_taps=0
	p.h_move=""
	p.h_id=0
	p.h_hint=""
	p.h_prev=[]
	p.h_hits=[]
	p.h_contact=-1000
	p.h_kind=""
	p.h_meta={}
	p.h_shift=Vector3.ZERO
	p.h_hold=false
	p.charging=false
	p.charge=0.
	p.did_hit=false
	p.atk=""
	p.chain=0


# Soft facing is re-evaluated between strokes. No teleport and no cross-wall lock.
func aim_line(wish,span,cone):
	var best=INF
	var chosen=""
	for a in n.values():
		if not available_enemy(a):continue
		var delta=a.pos-p.pos
		if absf(delta.y+a.get("launch",0.))>4.8:continue
		var v=flat(delta)
		if v.length_squared()>span*span or v.length_squared()<.015:continue
		var align=v.normalized().dot(wish)
		if align<cone and a.id!=p.lock:continue
		var score=v.length()+2.1*(1.-align)-(.66 if a.id==p.i_focus else 0.)-(5. if a.id==p.lock else 0.)
		if score>=best or not land.clear(p.pos+UP,a.pos+UP):continue
		best=score
		chosen=a.id
	p.i_focus=chosen
	return flat(n[chosen].pos-p.pos).normalized() if chosen!="" else wish

func begin_h(id,cmd,link=false):
	p.roll=0.
	p.vault=0.
	if not link:p.i_taps=0
	var prior=p.chain
	var times=FORMS.TIMES[p.school_h][id]
	p.h_queue={}
	p.h_hits=[]
	p.h_meta={}
	p.h_prev=[]
	p.h_label=FORMS.NAMES[p.school_h][id]
	p.h_id=id
	p.h_move=FORMS.PREFIX[p.school_h]+str(id)
	p.h_frame=0
	p.h_start=s.tick
	p.h_wind=times[0]
	p.h_active=times[1]
	p.h_length=times[0]+times[1]+times[2]
	p.h_input=cmd.input
	p.h_side=cmd.side
	p.h_moved=0.
	p.h_hold=id==1 and g.held("attack") and not g.lift("attack") and not link and not g.loaded()
	p.h_contact=-1000
	p.h_kind=""
	p.h_shift=Vector3.ZERO
	p.h_ready=p.ground and p.h_still>=12
	p.h_hint=""
	p.atk=FORMS.variety(p.school_h,id)
	p.atk_t=0.
	p.wind=p.h_wind*STEP
	p.rec=(p.h_length-p.h_wind)*STEP
	p.strike_skill=p.skill
	p.chain=mini(6,prior+1) if link else 1
	p.counter=0.
	p.did_hit=false
	p.block=false
	p.use=0.
	p.use_id=""
	p.charging=false
	p.charge=0.
	p.stealth=false
	p.i_armed=false
	var wish=cmd.aim if cmd.aim.length_squared()>.05 else g.forward()
	var far=id in [11,13,14,15,16,18,20]
	p.dir=aim_line(wish,12. if far else (6.8 if id in [2,5,17,19] else 3.75),.22 if link or id==14 else .5)
	p.face=p.dir
	p.peak_y=p.pos.y
	p.jump_buf=0.
	if p.ground:p.vel=Vector3.ZERO
	s.stats.attack+=1
	if g.debug or s.scene==21:log_it("出招",[cmd.input,p.h_move,s.stats.attack])
	if id==10:stat("反击")
	if id==3 and p.ground and not p.ride:g.motion.jump(4.2)
	if id==8 and link and prior==3:
		if p.ground:g.motion.jump(7.3)
		elif p.i_borrow<2:
			p.vel.y=maxf(p.vel.y,4.8)
			p.i_borrow+=1
		p.i_hang=12
		stat("凌空追击")
	if id==5 and link and not p.ground:
		p.i_hang=12
		p.vel.y=maxf(p.vel.y,1.8)
	if id==19:
		p.i_hang=11
		p.vel.y=maxf(1.9,p.vel.y)
		p.vel=p.vel.lerp(UP*p.vel.y,.67)
	if id==20 and p.school_h==0:
		p.i_hang=14
		p.vel.y=maxf(p.vel.y,1.6)
	if id==9 or (id==20 and p.school_h!=0) or id in [15,16]:
		p.i_hang=0
		if not p.ground:p.vel.y=-9.
	if id==17:
		p.h_q_until=s.tick+13
	if id==17 or id==19:
		p.i_guard=10
		fx("dodge",p.pos,p.dir)
	if id in [17,18,19,20]:
		stat(p.h_label)
		sound("wind" if p.school_h!=2 else "kick",p.pos)
	if id in [8,19] and not p.ground and p.i_focus!="" and dist(n[p.i_focus].pos,p.pos)<3.:
		p.vel=UP*p.vel.y+flat(p.vel)*.32
	if id==7:fx("wind",p.pos,p.dir)
	return true

func stagger_end(frames):
	p.h_active=0
	p.h_wind=p.h_frame
	p.h_length=p.h_frame+frames
	p.h_queue={}
	p.h_hold=false
	p.charging=false
	p.charge=0.
	p.h_hint=""

func advance_h():
	var id=p.h_id
	var frame=p.h_frame
	if id<1 or id==13 or p.charging or p.h_active==0:return
	var wind=maxi(1,p.h_wind)
	if frame==maxi(0,wind-3):
		sound("sword" if p.school_h==0 else "swing",p.pos)
	if frame<=wind:
		var progress=smoothstep(0.,float(wind),float(frame))
		var step=progress-p.h_moved
		p.h_moved=progress
		var side=p.dir.cross(UP)*p.h_side
		var travel=FORMS.FORWARD[p.school_h][id]
		var arc=0.
		if id==4:arc=.68 if p.chain>1 else 1.42
		if id==5 and p.school_h==2:arc=.42
		if id==14 and p.school_h!=1:arc=.58 if p.school_h==0 else .42
		if id in [17,19]:arc=.31
		if id==5 and p.chain==5:arc=-.67
		if id==8 and not p.ground and p.i_focus!="":travel=1.25
		if p.i_focus!="" and travel>0.:
			var gap=dist(p.pos,n[p.i_focus].pos)-(.93 if p.school_h==0 else .8)
			travel=minf(travel,maxf(0.,gap/maxf(.03,1.-progress+step)))
		var movement=(p.dir*travel+side*arc)*step
		g.motion.solve_xz(movement)
	p.face=p.dir

func start_rage(cmd,_guarding=false):
	if s.scene==21:
		info("单挑练功禁用绝招",.8)
		return
	if g.loaded() or p.hang or p.ride or p.swim or p.aim>0. or p.down>0. or p.hp<=0.:return
	if p.rage<100.:
		info("还差 %d 怒"%ceili(100.-p.rage),.78)
		return
	if p.wall>=0:g.motion.wall_jump()
	if p.wall>=0:return
	p.combat=4.
	p.i_strike=0
	p.i_cast=s.tick
	p.i_paid=false
	p.i_buffer=0
	p.i_pending=0
	p.i_guard=0
	p.i_hang=0
	p.stun=0.
	p.hit=0.
	p.evade=0.
	p.push=Vector3.ZERO
	p.h_break=0
	p.h_balance=0
	p.poise=60.
	begin_h(13,cmd)
	if not p.ground:
		p.vel=flat(p.vel)*.48+UP*1.2
		p.i_hang=17
	sound("surge",p.pos)
	fx("ready",p.pos+UP,p.dir)
	log_it("蓄势",special_name())

func progress_ultimate():
	var id=p.h_id
	if id==13 and p.h_frame<p.h_length:
		if p.h_frame==8 and p.ground and p.school_h!=1:g.motion.jump(5.7)
		return
	if p.h_frame<p.h_length:
		advance_h()
		return
	var rounds=[9,2,7][p.school_h]
	var cmd={"aim":aiming(),"input":p.h_input,"side":1. if p.i_strike%2==0 else -1.}
	if id==13 or (id==14 and p.i_strike<rounds):
		p.i_strike+=1
		begin_h(14,cmd)
		if p.school_h!=1:
			if p.ground and p.i_strike==1:g.motion.jump(5.4)
			if not p.ground:
				p.i_hang=p.h_length
				p.vel=flat(p.vel)*.31+UP*clampf((p.jump_start.y+1.54-p.pos.y)*3.,-1.8,2.9)
		return
	if id==14:
		begin_h(16 if p.school_h==2 else 15,cmd)
		sound("surge",p.pos)
		return
	log_it("收招",special_name())
	end_form()
	p.i_strike=0
	p.i_guard=5

func special_input():
	var q=g.hit("point")
	var r=g.hit("pull") and s.act in [18,19,20,21]
	var e=g.hit("interact") and (g.focus.is_empty() or p.atk!="" or not p.ground)
	if not (q or e or r):
		if p.i_buffer<=0:return false
		q=p.i_pending==1
		e=p.i_pending==2
	if g.loaded() or p.swim or p.ride or p.hang or p.aim>0.:return false
	if r:g.pressed.erase("pull")
	if e and g.hit("interact"):g.pressed.erase("interact")
	if p.stun>0. or (p.h_id>=17 and p.h_frame<p.h_wind+2):
		if g.hit("point") or g.hit("interact") or r:
			p.i_pending=1 if q else 2
			p.i_buffer=23
		return false
	p.i_buffer=0
	p.i_pending=0
	if q and p.i_q>0 or not q and p.i_e>0:
		prompt_h("调息 %.1f 秒"%((p.i_q if q else p.i_e)*STEP),20)
		return false
	if p.wall>=0:g.motion.wall_jump()
	if p.wall>=0:return false
	if p.stun>.0 or p.down>.0:return false
	if q:p.i_q=120
	else:p.i_e=180
	p.evade=0.
	p.combat=4.
	var side=1. if g.frame.get("axis",Vector2.ZERO).x>=0. else -1.
	begin_h((17 if q else 18)+(0 if p.ground else 2),{"aim":aiming(),"input":s.tick,"side":side})
	return true

func start_hit(cmd,link=false):
	if p.wall>=0:
		g.motion.wall_jump()
		if p.wall>=0:return
	var id=cmd.id
	if p.counter>0.:
		id=10
		if n.has(p.counter_id):cmd.aim=flat(n[p.counter_id].pos-p.pos).normalized()
	elif link and (id==1 or (id==2 and not g.hit("f"))):
		id=FORMS.SERIES[p.chain]
	elif not p.ground and not p.ride:
		id=9 if id in [3,7] else 8
	p.combat=4.
	begin_h(id,cmd,link)

func current_form(cmd):
	p.h_frame=s.tick-p.h_start
	p.atk_t=p.h_frame*STEP
	if p.atk in SUPERS:
		progress_ultimate()
		return true
	if p.h_hold:
		if g.lift("attack") or not g.held("attack") or p.h_frame>=36:
			if p.h_frame>=18:
				begin_h(11,{"input":p.h_input,"aim":p.dir,"side":1.})
			else:
				p.h_frame=mini(p.h_frame,5)
				p.h_start=s.tick-p.h_frame
				p.charging=false
				p.charge=0.
				p.h_hint=""
			p.h_hold=false
		elif p.h_frame>=5:
			p.charging=true
			p.charge=p.h_frame*STEP
			p.h_frame=4
			p.h_start=s.tick-roundi(p.charge/STEP)
			p.h_hint="松开重击" if p.charge>=.3 else "蓄势"
			return true
	if g.hit("evade") and p.energy>=15. and not g.loaded() and (p.ground or p.flight==1 or p.vel.y< -6.):
		end_form()
		return false
	if cmd.get("key","")=="attack" and p.h_active>0:
		if p.h_queue.is_empty() or (cmd.id!=1 and g.hit("f")):
			p.h_queue={"cmd":cmd,"until":s.tick+26}
		elif cmd.id in [1,2] and p.chain<5:
			p.i_taps=mini(3,p.i_taps+1)
		else:p.h_queue={"cmd":cmd,"until":s.tick+26}
	# A buffered tap survives the full windup. A miss can flow into a cut, but
	# a parry or a wall still enforces recovery. A late tap starts a fresh set.
	if p.h_frame>=p.h_length:
		if p.h_queue:
			var last=p.h_queue.cmd
			end_form()
			start_hit(last)
			return true
		end_form()
		return false
	if cmd.get("key","")=="jump" and p.h_frame>=p.h_wind:
		if not p.ground and p.h_kind in ["hit","lift"] and p.i_borrow<2 and p.h_id not in [9,20]:return true
		if p.h_id==7:
			begin_h(8,cmd,true)
			if p.ground:g.motion.jump(7.)
		else:
			end_form()
			return false
		return true
	var free=p.h_frame>=p.h_wind+7 and p.h_active>0
	if free and p.h_queue and p.chain<6:
		var next=p.h_queue.cmd
		if p.h_id>=17 or p.h_id==10 or p.h_id==11:
			end_form()
			start_hit(next)
		else:
			start_hit(next,true)
			if p.i_taps>0 and p.chain<6:
				p.i_taps-=1
				p.h_queue={"cmd":command("attack",Vector2.ZERO,s.tick),"until":s.tick+26}
	advance_h()
	return true

func prepare():
	for key in ["hit","down","stun","immune","combat","life"]:
		p[key]=maxf(0.,p[key]-STEP)
		if p[key]<.00001:p[key]=0.
	tick_arts()
	if g.story.clash_step():return
	p.qi_time+=STEP
	if p.qi_time>=1.:p.qi=minf(100.,p.qi+12.*STEP)
	if p.lock!="" and (not n.has(p.lock) or not ready_person(n[p.lock]) or n[p.lock].pos.distance_to(p.pos)>18. or not clear_to(n[p.lock].pos) or n[p.lock].intent in ["rout","yield"]):p.lock=""
	if g.hit("lock"):
		p.lock=g.fight.target(g.forward(),15.,-.06,false,true) if p.lock=="" else ""
		if p.lock=="":info("已自由转向",1.25)
	if g.hit("point") and p.qi>=15. and p.stun<=0. and p.down<=0. and p.atk=="":
		if p.load=="brother" or s.brother=="ground" and close_to(n.brother.pos,2.2) and clear_to(n.brother.pos):
			p.qi-=15.
			p.qi_time=0.
			s.heal_time=12.
			s.companion_hp=minf(100.,s.companion_hp+(18. if p.load=="brother" else 28.))
			sound("success",p.pos)
			info("封穴止血  ·  师兄气血回升")
			return
	if p.down>0. or p.hp<=0. or p.hang or p.load=="brother" or p.swim or p.aim>.0:
		if p.atk!="":end_form()
		p.h_queue={}
		p.h_dirs=[]
		p.block=false
		return
	var cmd=input_h()
	var guarding=g.held("guard") or g.hit("guard")
	if p.atk in SUPERS:
		current_form(cmd)
		return
	if cmd.get("key","")=="rage":
		start_rage(cmd,guarding)
		if p.atk in SUPERS:return
	if g.hit("jump") and p.ground and p.atk=="" and not g.loaded() and not p.ride and p.stun<=0. and (cmd.get("key","")=="attack" or g.hit("point") or g.hit("pull") or g.hit("interact")):
		g.motion.jump()
	if special_input():return
	if p.atk!="" and current_form(cmd):return
	p.block=false
	if p.stun>0.:
		p.block=guarding and p.h_blocked>s.tick and p.h_break<=s.tick and p.h_balance<=s.tick
		if cmd.get("key","")=="attack" and p.stun<.155:p.h_queue={"cmd":cmd,"until":s.tick+12}
		return
	if p.evade>0.:
		if p.evade<=7.*STEP and cmd.get("key","")=="attack":p.h_queue={"cmd":cmd,"until":s.tick+10}
		return
	if p.h_queue:
		if cmd.is_empty():cmd=p.h_queue.cmd
		p.h_queue={}
	if p.counter>0. and cmd.get("key","")=="attack":
		start_hit(cmd)
		return
	if guarding and p.wall<0 and not p.aim_cancel:
		p.block=true
		p.face=aiming()
		if g.hit("guard"):p.h_guard=s.tick
		p.guard_time=(s.tick-p.h_guard)*STEP
		return
	if cmd.get("key","")=="attack":start_hit(cmd)

