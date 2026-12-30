extends "res://core/system.gd"
## Combat state lives in the simulation snapshot. No timers or hit results live in the renderer.
const HERO_FIELDS={
	"i_q":0,"i_e":0,"i_strike":0,"i_paid":false,"i_pending":0,"i_taps":0,"i_borrow":0,"i_focus":"",
	"i_cast":0,"i_armed":false,"i_guard":0,"i_hang":0,"i_buffer":0,
	"h_queue":{}, "h_dirs":[], "h_hold":false, "h_pre_axis":Vector2.ZERO, "h_axis":"","h_input":-1,
	"h_wind":0, "h_active":0, "h_side":1., "h_id":0, "h_start":0, "h_contact":-1000,"h_kind":"",
	"h_hits":[], "h_label":"", "h_hint":"", "h_prompt":"", "h_prompt_until":0, "h_tech_cd":0, "h_q_until":0,
	"h_prev":[], "h_meta":{}, "h_ready":false, "h_still":0,"h_shift":Vector3.ZERO, "h_moved":0.,
	"h_break":0, "h_balance":0, "h_guard":-99, "h_blocked":0, "h_pressure":-99, "h_free":0, "h_chain":0, "h_last_stun":0,
	"h_part":"", "impact":Vector3.ZERO, "h_true":0,  "h_air_used":false, "h_stance":0, "h_nine":0, "h_return":"",
	"h_paid":{}, "h_stop":[],  "h_loud":-1, "h_drift":Vector3.ZERO,
	"rage":0., "rage_idle":0., "wound_rage":0., "burn":0., "counter":0., "counter_id":"",
	"perfect":0., "armor":0., "reflect":0., "break_time":0., "break_id":"", "combo_time":0.,
	"chain":0, "link":0., "chain_kind":"", "buffer":"", "buffer_time":0., "buffer_hold":0.,
	"strike_skill":2, "dodge_from":Vector3.ZERO, "dodge_age":1., "vault_foe":false, "wall_strike":0.,
	"peak_y":0., "slice":0, "slash_cd":0., "targets":[], "surge_cd":0.,
	"last_contact":-1, "last_break":-1, "last_save":-1, "last_blow":-1,"last_pulse":-1,
	"finish_bonus":false, "air_charge":false,
	"penetrate":false,"air_chase":false,"form":1,"edge":1,"umbrella":0.,"catch_time":0.,"ascent":false,"crown":0.,"wall_origin":Vector3.ZERO,"flight":1,
	"schools":[0,1,1,1,1],"inner":1,"tech":1,"shell":0.,"nine":0.,
	"redirect":0.,"crash_cd":0.,"queued_taps":0,"tap_age":0.,"manual":0,"charge_bonus":0.,"drain":0.
}
const FORMS=preload("res://core/h_forms.gd")
const WORLD_FIELDS={"i_waves":[], "i_contacts":{},"h_trace":[],"arrows":[], "splinters":{}, "combat_log":{},"volley":[]}
const SUPERS=["mountain","flurry","meteor","stars","ignite","burst","reflect","dragon","nine","blades","ray","roar","shell","vortex","flash","cyclone","darts"]
const BOOK=[[],["meteor","cyclone"],["mountain","dragon","vortex","roar"],["flurry","nine","blades","flash"],["stars","ray","darts"]]
const NAMES={"mountain":"山河破","flurry":"惊鸿十三式","meteor":"天外流星","stars":"漫天星雨","ignite":"赤血燃心","reflect":"乾坤回澜","burst":"爆气解围","dragon":"降龙十八掌","nine":"独孤九剑","blades":"万剑归宗","ray":"六脉神剑","roar":"狮子吼","shell":"金刚护体","vortex":"乾坤大挪移","flash":"天外飞仙","cyclone":"风神腿","darts":"小李飞刀"}
const FURNITURE=preload("res://world/land.gd").BENCHES
func _init(game):
	super(game)
	p.merge(HERO_FIELDS.duplicate(true))
	s.merge(WORLD_FIELDS.duplicate(true))
func stat(key):
	s.combat_log[key]=s.combat_log.get(key,0)+1
func reset_chain(clear_rage=false):
	p.atk=""
	p.i_guard=0
	p.i_buffer=0
	p.i_hang=0
	p.i_pending=0
	p.i_taps=0
	p.h_queue={}
	p.h_dirs=[]
	p.h_hold=false
	p.h_hits=[]
	p.h_kind=""
	p.h_move=""
	p.h_id=0
	p.h_hint=""
	p.h_label=""
	p.h_prev=[]
	p.h_contact=-1000
	p.h_stance=0
	p.h_return=""
	p.h_shift=Vector3.ZERO
	p.h_drift=Vector3.ZERO
	p.charging=false
	p.block=false
	p.air_charge=false
	p.chain_kind=""
	p.queued_taps=0
	p.manual=0
	p.combo=0
	p.chain=0
	p.buffer=""
	p.targets=[]
	p.did_hit=false
	for k in ["combo_time","link","charge","buffer_time","counter","reflect","armor","perfect","evade","break_time","wall_strike"]:p[k]=0.
	if clear_rage:
		p.wound_rage=0.
		p.burn=0.
		p.surge_cd=0.
		p.nine=0.
		p.shell=0.
		p.redirect=0.
		p.catch_time=0.
		p.umbrella=0.
		p.drain=0.
		p.charge_bonus=0.
		s.volley.clear()
func gain(amount):
	if s.scene==21 or p.hp<=0. or amount<=0. or p.burn>0. or p.atk in SUPERS:return
	var before=p.rage
	p.rage=minf(200.,p.rage+amount)
	p.rage_idle=0.
	if int(before/100.)<int(p.rage/100.):
		fx("ready",p.pos,p.face)
		sound("ready",p.pos)
		stat("满怒")
		if p.rage>=200.:stat("双绝")
func available_enemy(a):
	return ready_person(a) and a.intent not in ["rout","yield"] and g.fight.hostile(a) and (a.role!="brawler" or s.brawl_engaged)
func candidates(reach,angle,limit,center,aim,height=2.):
	var choices=[]
	for a in n.values():
		if not available_enemy(a) or absf(a.pos.y-center.y)>height:continue
		var delta=flat(a.pos-center)
		if delta.length_squared()>reach*reach:continue
		var dot=aim.dot(delta.normalized())
		if dot<angle and delta.length()>.4:continue
		if not land.clear(center+UP,a.pos+UP):continue
		var weight=delta.length()+2.7*(1.-dot)-(2.2 if a.id==p.lock else 0.)
		choices.append([weight,a.id])
	choices.sort_custom(func(l,r):return l[0]<r[0])
	var result=[]
	for i in range(mini(limit,choices.size())):result.append(choices[i][1])
	return result
func damage_props(center,aim,reach,cone):
	g.story.smash_wood(center,aim,reach,cone)
	var changed=false
	for i in range(FURNITURE.size()):
		if s.splinters.has(i):continue
		var delta=FURNITURE[i]-center
		if delta.length()>reach or absf(delta.y)>1.7 or aim.dot(flat(delta).normalized())<cone:continue
		if not land.clear(center+UP,FURNITURE[i]+UP):continue
		s.splinters[i]=s.time
		changed=true
		fx("debris",FURNITURE[i]+UP*.65,aim)
		sound("crash",FURNITURE[i])
		log_it("碎木","长凳倒下")
		stat("碎木")
	if changed:land.sync(s)
func set_school(id):
	if id not in [0,1,2]:return false
	reset_chain(true)
	p.school_h=id
	p.skill=3-id
	p.strike_skill=p.skill
	p.flight=id+1
	p.schools=[0,2,2,2,1]
	p.inner=1
	p.form=1
	p.tech=1
	p.edge=1
	p.h_q_until=0
	p.h_tech_cd=0
	p.h_prompt=""
	p.h_prompt_until=0
	p.h_pre_axis=Vector2.ZERO
	p.h_guard=-99
	p.h_meta={}
	p.h_paid={}
	p.h_stop=[]
	return true

static func valid_h(save):
	var hero=save.p
	if hero.school_h not in [0,1,2] or hero.skill!=3-hero.school_h or hero.flight!=1+hero.school_h:return false
	if hero.schools!=[0,2,2,2,1] or hero.inner!=1 or hero.tech!=1 or hero.form!=1 or hero.edge!=1:return false
	for key in ["h_id","h_length","h_frame","h_start","h_active","h_wind","h_contact","h_input","h_nine","h_q_until"]:
		if typeof(hero[key])!=TYPE_INT:return false
	if hero.h_id<0 or hero.h_id>=FORMS.TIMES[hero.school_h].size():return false
	if hero.h_nine<0 or hero.h_nine>3 or not hero.h_drift.is_finite() or hero.h_drift.length_squared()>1.01:return false
	if not hero.h_shift.is_finite() or not hero.h_pre_axis.is_finite() or not hero.dir.is_finite():return false
	if hero.h_meta and (typeof(hero.h_meta.get("point"))!=TYPE_VECTOR3 or not hero.h_meta.point.is_finite()):return false
	if hero.h_return!="" and not save.people.has(hero.h_return):return false
	if hero.h_id>0:
		if hero.h_move!=FORMS.PREFIX[hero.school_h]+str(hero.h_id) or hero.atk!=FORMS.variety(hero.school_h,hero.h_id):return false
		if hero.h_length<=0 or hero.h_frame<0 or hero.h_frame>=hero.h_length or hero.h_length>360:return false
	elif hero.atk not in ["","burst"]:return false
	if hero.h_prev.size() not in [0,2] or hero.h_hits.size()>215 or hero.h_dirs.size()>2 or hero.h_stop.size()>12:return false
	for hand in hero.h_prev:
		if typeof(hand)!=TYPE_VECTOR3 or not hand.is_finite():return false
	for id in hero.h_hits:
		if typeof(id)!=TYPE_STRING or not save.people.has(id):return false
	for entry in hero.h_dirs:
		if typeof(entry)!=TYPE_ARRAY or entry.size()!=2 or entry[0] not in ["f","b","left","right"] or typeof(entry[1])!=TYPE_INT:return false
	for entry in hero.h_stop:
		if typeof(entry)!=TYPE_ARRAY or entry.size()!=2 or typeof(entry[0])!=TYPE_INT or typeof(entry[1])!=TYPE_INT:return false
	if not hero.h_queue.is_empty():
		var q=hero.h_queue
		if typeof(q.get("until"))!=TYPE_INT or typeof(q.get("cmd"))!=TYPE_DICTIONARY:return false
		if not q.cmd.has_all(["key","side","id","input","aim","steer"]):return false
		if q.cmd.key not in ["attack","jump","rage"] or q.cmd.id not in range(1,8):return false
		if typeof(q.cmd.input)!=TYPE_INT or q.cmd.side not in [-1.,1.] or q.until>save.s.tick+26:return false
		for v in [q.cmd.aim,q.cmd.steer]:
			if typeof(v)!=TYPE_VECTOR3 or not v.is_finite() or v.length_squared()>1.01:return false
	if hero.i_focus!="" and not save.people.has(hero.i_focus):return false
	if hero.i_pending not in [0,1,2] or hero.i_taps not in range(4) or hero.i_buffer not in range(24):return false
	if hero.chain not in range(7) or save.s.i_reinforcements not in [0,4,8]:return false
	if hero.i_q not in range(121) or hero.i_e not in range(181) or hero.i_strike not in range(10):return false
	if save.s.i_waves.size()>48 or save.s.i_contacts.size()>48:return false
	for w in save.s.i_waves:
		if not w is Dictionary or not w.has_all(["pos","origin","dir","age","speed","school","move","radius","life","index","side","seq","chain","air"]):return false
		if w.school not in [0,1,2] or w.move not in range(1,21) or w.life not in range(1,100) or w.age not in range(w.life+1):return false
		if not w.seq is int or not w.index is int or not w.chain is int or not w.air is bool:return false
		for k in ["pos","dir","origin"]:
			if not w[k] is Vector3 or not w[k].is_finite():return false
		for k in ["radius","speed","side"]:
			if typeof(w[k]) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(w[k]) or absf(w[k])>8.:return false
	for seq in save.s.i_contacts:
		if not seq is int or not save.s.i_contacts[seq] is Dictionary:return false
	if save.s.h_trace.size()>128 or hero.h_paid.size()>32:return false
	for key in hero.h_paid:
		if typeof(key)!=TYPE_INT or typeof(hero.h_paid[key])!=TYPE_INT:return false
	return true

func special_kind():return ["nine","dragon","cyclone"][p.school_h]
func special_name():return ["九剑齐出","亢龙有悔","风卷残云"][p.school_h]
func equip(_row,_idx):
	# The old loadout remains readable by the save inspector but is no longer an input route.
	return false

func tick_arts():
	for key in ["i_q","i_e","i_guard","i_hang","i_buffer"]:
		p[key]=maxi(0,p[key]-1)
	if p.ground:p.i_borrow=0
	for k in ["combo_time","link","counter","perfect","break_time","surge_cd","wall_strike","crash_cd"]:
		if p[k]>0.:p[k]=maxf(0.,p[k]-STEP)
	if p.combo_time<=0.:
		p.combo=0
		p.manual=0
	if p.counter<.0001:p.counter=0.
	if p.h_queue and p.h_queue.until<s.tick:p.h_queue={}
	if p.i_buffer==0:p.i_pending=0
	p.dodge_age+=STEP
	if p.ground:
		p.vault_foe=false
		p.h_air_used=false
	p.h_still=p.h_still+1 if p.ground and flat(p.vel).length_squared()<.35 and p.atk=="" else 0
	if not p.ground:p.h_ready=false
	if p.h_break>0 and s.tick>=p.h_break:
		p.h_break=0
		p.poise=30.
	if s.tick-p.h_pressure>=60 and p.h_break<=0:p.poise=minf(60.,p.poise+STEP*12.)
	if s.scene==21:p.rage=0.
	if p.h_stance>0:p.nine=maxf(0.,(p.h_stance-s.tick)*STEP)

func prompt_h(label,ticks=21):
	p.h_prompt=label
	p.h_prompt_until=s.tick+ticks

func freeze(steps):
	# One hit-stop allowance shared by every target of the same input, capped across overlapping flurries.
	var history=p.h_stop
	while history and s.tick-history[0][0]>=30:history.pop_front()
	var left=12
	for event in history:left-=event[1]
	var current=history[-1][1] if history and history[-1][0]==s.tick else 0
	var extra=maxi(0,mini(left,steps-current))
	if extra==0:return
	if current:history[-1][1]+=extra
	else:history.append([s.tick,extra])
	g.frame_pause=maxf(g.frame_pause,(current+extra)*STEP-.0000001)

func result_fx(kind,pos,dir,frames,key):
	fx(kind,pos,dir)
	freeze(frames)
	if p.h_loud!=s.stats.attack or kind in ["crack","parry","finisher"]:
		p.h_loud=s.stats.attack
		sound(key,pos)

func award(seq,value):
	if seq<0:return
	var last=p.h_paid.get(seq,0)
	if value<=last:return
	p.h_paid[seq]=value
	if p.h_paid.size()>32:p.h_paid.erase(p.h_paid.keys()[0])
	gain(value-last)

func trace_h(label,id,point,before=0.,after=0.,recover=0):
	var row={"tick":s.tick,"input":p.h_input,"seq":s.stats.attack,"move":p.h_move,"result":label,"id":id,
		"point":point,"poise":[before,after],"hero_ready":maxi(s.tick+ceili(p.stun/STEP),p.h_start+p.h_length if p.atk!="" else s.tick),
		"foe_ready":recover}
	s.h_trace.append(row)
	if s.h_trace.size()>128:s.h_trace.pop_front()
	if g.debug or s.scene==21:log_it("交锋",str(row))

func perfect_dodge(a):
	if p.dodge_age>5.01*STEP or p.perfect>0. or not available_enemy(a):return
	p.perfect=.24
	p.dodge_age=1.
	gain(18)
	p.combat=4.
	fx("dodge",p.dodge_from,p.evade_dir)
	sound("dodge",p.pos)
	stat("极限闪避")
	prompt_h("擦身")
	log_it("闪身",a.title)

