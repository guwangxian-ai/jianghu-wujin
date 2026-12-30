extends Node
const Atlas=preload("res://world/land.gd")
const Routes=preload("res://core/routes.gd")
const Actors=preload("res://core/people.gd")
const Motion=preload("res://core/motion.gd")
const Courier=preload("res://core/courier.gd")
const Law=preload("res://core/law.gd")
const Fight=preload("res://core/fight.gd")
const Stories=preload("res://core/stories.gd")
const Weather=preload("res://core/weather.gd")
const Life=preload("res://core/life.gd")
const Use=preload("res://core/use.gd")
const Search=preload("res://core/search.gd")
const RoofTrial=preload("res://core/roof_trial.gd")
const Course=preload("res://core/course.gd")
const VERSION=3
const BUILD="0.7.0 · J"
const DT=1./60.
const tune=Routes.TUNE
var land=Atlas.new()
var people
var motion
var cargo
var law
var fight
var story
var sky
var use
var life
var course
var roof_trial
var search
var rng=RandomNumberGenerator.new()
var p={}
var s={}
var n={}
var config={"clean_fx":false,"reduce_flash":false,"nav":true,"audio":true,"contact_audio":true,"subs":true,"sprint":false,"shake":true,"fov":true,"assist":false,"scale":1.0,"look":1.0,"detail":true,"invert":false,"trail":true,"hint":true,"training":false}
var frame={}
var last={}
var pressed={}
var released={}
var dialog={}
var notice=[]
var sounds=[]
var effects=[]
var journal=[]
var timeline=[]
var focus={}
var initial={}
var fail_reason=""
var pin=""
var loaded_count=0
var need_save=false
var practice_retry=0
var frame_pause=0.
var debug=false
var sample=[]
var case_events=[]
func forward()->Vector3:
	return Vector3(sin(p.yaw),0,-cos(p.yaw))
func right_dir()->Vector3:
	return Vector3(cos(p.yaw),0,sin(p.yaw))
func move_dir()->Vector3:
	var axis=frame.get("axis",Vector2.ZERO)
	return (forward()*axis.y+right_dir()*axis.x).limit_length(1.)
func held(k):return frame.get(k,false)
func hit(k):return pressed.has(k)
func lift(k):return released.has(k)
func bag_held():return s.bag.owner=="hero" and s.bag.status=="hand"
func loaded():return bag_held() or p.load!=""
func wanted():return s.heat>0
func calm():return not wanted() and not loaded() and not p.ride and p.station!="passage" and p.combat<=0. and not s.duel and not s.spar and s.battle!=1 and not s.brawl_engaged
func at(x,north,h=0.):return Vector3(x,h,-north)
func notify(label:String,period=3.0,style=0):
	if label=="":return
	if not notice.is_empty() and notice[-1][0]==label:
		notice[-1][1]=period
		return
	notice.append([label,period,style])
	if notice.size()>4:notice.pop_front()
func record(tag,detail=""):
	var entry=[s.tick,str(tag),str(detail)]
	journal.append(entry)
	if journal.size()>260:journal.pop_front()
	if debug or s.scene!=0:
		case_events.append(entry)
		if case_events.size()>1000:case_events.pop_front()
func pay(amt,reason):
	s.cash=maxi(0,s.cash+amt)
	record("银钱","%s %+d  余 %d"%[reason,amt,s.cash])
	notify("%s   %+d 文   ·   余 %d 文"%[reason,amt,s.cash],3.4,1)
	if amt>0:sounds.append(["coin",Vector3.INF])
func trust(change,reason):
	s.trust=clampi(s.trust+change,-3,3)
	record("镖局",reason+"  信任 %+d"%s.trust)
func goal(text):
	if not s.achievements.has(text):
		s.achievements.append(text)
		record("留名",text)
		notify("◆  "+text,4.,1)
		sounds.append(["success",Vector3.INF])
func done(text):
	goal(text)
	if s.scene>0 and not s.complete:
		s.complete=true
		timeline.append([s.tick,"达成",text])
		notify("已达成  ·  可继续游历，或打开菜单重试",4.3,1)
var stopped_edges=[]
var stopped_tap=[]
var stopped_up=[]
func reset_input():
	stopped_edges=[]
	stopped_tap=[]
	stopped_up=[]
	frame={}
	last={}
	pressed={}
	released={}
	if not p.is_empty():
		p.h_queue={}
		p.h_dirs=[]
		p.i_pending=0
		p.i_buffer=0
		p.i_taps=0
		p.h_hold=false
		p.aim=0.
		p.use=0.
		p.use_id=""
		p.block=false
		p.charge=0.
		p.charging=false
		p.guard_time=0.
		p.evade_hold=0.
		p.buffer=""
		p.buffer_time=0.
		p.queued_taps=0
func initialize_systems():
	people=Actors.new(self)
	motion=Motion.new(self)
	cargo=Courier.new(self)
	law=Law.new(self)
	fight=Fight.new(self)
	story=Stories.new(self)
	sky=Weather.new(self)
	use=Use.new(self)
	life=Life.new(self)
	course=Course.new(self)
	roof_trial=null
	if s.scene==13:
		roof_trial=RoofTrial.new(self)
		roof_trial.prepare()
	search=Search.new(self)
const H_NAMES=["独孤九剑","降龙十八掌","风神腿"]
const DRILLS=Stories.DRILLS
func at_school():
	if s.scene!=0 or not calm() or s.act!=0 or s.fire==1 or s.raid or s.watch_called or s.snow==1 or s.tour!=0:return false
	if not p.ground or p.hang or p.wall>=0 or p.swim or p.hp<=0 or p.dead>0. or p.atk!="" or p.block or p.charging or p.stun>0 or p.down>0 or p.evade>0:return false
	if s.clash>0 or (s.brawl==1 and s.brawl_engaged) or not s.pending.is_empty() or p.aim>0 or p.use>0 or not dialog.is_empty():return false
	if absf(p.pos.y)>.9:return false
	var here=p.pos.distance_to(at(20,60))<4.6 or (absf(p.pos.x-28.)<5.7 and absf(p.pos.z+32.)<4.3)
	if not here:return false
	for a in n.values():
		if a.active and a.hp>0 and (a.attacking or a.target=="hero") and a.pos.distance_squared_to(p.pos)<225. and fight.hostile(a):return false
	return true
func change_school(id):
	if id not in [0,1,2] or id==p.school_h or not at_school():return false
	fight.reset_chain(true)
	fight.set_school(id)
	reset_input()
	record("改修",H_NAMES[id])
	need_save=true
	return true
func setup(index:int=0,seed_value:int=271207,school:int=0,full:bool=false,drill:int=0):
	var start=Routes.LIST[index]
	rng.seed=seed_value
	p={
		"id":"hero","pos":at(start[3],start[4],start[5]),"face":Vector3.FORWARD,"yaw":start[6],"pitch":.22,
		"vel":Vector3.ZERO,"push":Vector3.ZERO,"hp":100.,"qi":100.,"energy":100.,"poise":60.,"ground":true,
		"surface":"road","under":-1,"stand":.6,"hang":false,"ledge":Vector3.ZERO,"wall":-1,"wall_norm":Vector3.ZERO,
		"wall_time":0.,"wall_count":0,"no_wall":0.,"forbid":-1,"wall_grace":0.,"coyote":.1,"jump_buf":0.,
		"braking":false,"slide":false,"swim":false,"skips":0,"water_lock":0.,"stealth":false,"run":false,
		"guard_time":0.,"block":false,"qi_time":1.,"evade":0.,"evade_dir":Vector3.ZERO,"evade_hold":0.,"combo":0,
		"school_h":clampi(school,0,2),"h_move":"","h_frame":0,"h_length":0,"vault_targets":[],"borrow":0,"landing_bonus":false,
		"skill":2,"atk":"","atk_t":0.,"wind":0.,"rec":0.,"did_hit":false,"charge":0.,"charging":false,"dir":Vector3.FORWARD,
		"lock":"","hit":0.,"down":0.,"stun":0.,"immune":0.,"combat":0.,"dead":0.,"life":0.,"safe":at(28,28),
		"use":0.,"use_id":"","aim":0.,"aim_cancel":false,"load":"","ride":false,"wear":false,
		"stride":0.,"foot":0.,"station":"","touch":0.,"throw":0.,"landing":0.,"air_time":0.,"echo":0.,
		"mounted_speed":0.,"jump_start":Vector3.ZERO,"vault":0.,"roll":0.,"turn":0.,"master_air":false,"rebound":0.}
	p.face=forward()
	s={
		"scene":index,"drill":clampi(drill,0,7) if index==21 else 0,"practice_full":full and index in [18,19,20,22],"tick":0,"time":0.,"seed":seed_value,"complete":false,"day":1,"clock":156.,"phase":0,"season":0,
		"climate":0,"next_climate":1,"change":175.,"wet":0.,"slip":false,"rain":0.,"wind":.28,"fog":0.,"precip":0.,
		"flash":0.,"thunder":0.,"dry_time":99.,"storm_total":0.,"roof_clock":0.,"next_day_flood":false,"rain_used":false,
		"lowwater":false,"flood":false,"shift_change":false,"climate_hold":0.,"awake":0.,"tracks":[],"rest_until":0,"rest_phase":-1,
		"cash":20,"trust":0,"debt":0,"broken":false,"repair":0.,"fixed":false,"help_owner":false,"vendor_saw":false,
		"heat":0,"lost":0.,"last_seen":Vector3.ZERO,"pending":[],"cases":{},"charges":{},"arrests":0,"reports":[],
		"warrant":0,"unknown":0.,"escape_count":0,"seen_by":"","incident":0,"echoes":[],"last_noise":Vector3.ZERO,
		"journey":0,"bag":{},"cart":{},"truck":{},"block":{},"ferry":{},"skiff":{},"deals":{},"recent":[],
		"passage":{"pos":at(51.8,98.92),"on":false,"west":false,"age":0.,"who":"","speed":0.},
		"switch_route":false,"safe_runs":0,"depart":15.,"next_cart":0.,"horses":{},"horse":at(71,32),"spooked":0.,
		"store_bolt":0.,"disabled_lamps":[],"backdoor":false,"cell_open":false,"key":false,"book":false,"proof":false,"token":false,
		"ledger_taken":false,"evidence_used":false,"wages":0,"letter":false,"ending":"","aid_trip":0,"brother":"cell","help_cart":false,"companion_hp":76.,
		"medicine":false,"heal_time":0.,"dropped":0.,"last_friend":at(139,-18),"cart_help":at(139,3.3),
		"gate_safe":false,"silence":0.,"first_rescue":false,"court_time":0.,"patrol_order":0.,
		"battle":0,"brawl":0,"brawl_engaged":false,"duel":false,"duel_t":0.,"ring":false,"flag":true,"formation":0,"soldiers":24,
		"battle_time":0.,"witness_ok":false,"paper":false,"rope":true,"ladder":false,"fire":0,"fire_time":0.,
		"fire_pos":at(52,121),"fire_vel":0.,"life_saved":0,"ferry_pass":false,"arrived":false,"mountain":false,
		"ford":0,"ford_time":0.,"seat":"","packet":"clinic","grain":"bank","promise":"","late":false,"grain_late":false,
		"fraud":0,"fraud_time":0.,"fraud_clue":0,"fraud_witness":"face","wine_tab":0,"snow":0,"snow_time":0.,"snow_help":false,
		"fish":0,"day_tea":0,"relation":0,"master_trial":false,"mastered":false,"school":false,"pupils":0,
		"student_day":0,"teaching":false,"guild_pass":false,"underworld":0,"office":0,"boat_rep":0,"guard_post":false,
		"shop":false,"stock":0,"supply":4,"earnings":0,"herbs":0,"gathered":[],"fish_timer":0.,"bite":0.,"mini":"",
		"board":[],"dice":[],"stake":0,"dice_opp":0,"board_turn":1,"bamboo":[0.,0.,0.],"spar":false,"delay":0.,
		"sights":[],"achievements":[],"stats":{"jump":0,"wall":0,"kick":0,"step":0,"parry":0,"fall":0,"guard":0,"cut":0,"attack":0},
		"tour":0,"run_pad":0,"run_t":0,"run_wall":false,"run_kick":0,"run_trace":PackedVector3Array(),
		"run_splits":[],"best_splits":[],"run_best":0,"ghost":PackedVector3Array(),"teach_step":0,"belt":false,"lunged":false,"back_street":false,"notices":[],"lead":""
	}
	n={}
	reset_transients()
	initialize_systems()
	people.populate()
	cargo.begin()
	story.prepare(index)
	fight.set_school(clampi(school,0,2))
	p.rage=100. if s.practice_full else float({6:50,19:30,20:60,22:70}.get(index,0))
	land.sync(s)
	motion.sample_floor()
	focus=use.prompt()
	record("起点",start[0]+"  ·  "+BUILD+"  ·  "+str(seed_value))
	initial=snapshot()
	practice_retry=0
	if index==0:
		notify("「借过，镖车一刻便走！」",3.5,1)
		sounds.append(["bell",at(8,40)])
func reset_transients():
	notice=[]
	sounds=[]
	effects=[]
	dialog={}
	journal=[]
	sample=[]
	case_events=[]
	timeline=[]
	focus={}
	fail_reason=""
	pin=""
	frame_pause=0.
	need_save=false
	reset_input()
	loaded_count+=1
func snapshot()->Dictionary:
	return {"version":VERSION,"build":BUILD,"s":s.duplicate(true),"p":p.duplicate(true),
		"people":n.duplicate(true),"rng":rng.state,"log":journal.duplicate(true),"pin":pin,"frame_pause":frame_pause}
func restore(d:Dictionary):
	reset_transients()
	p=d.p.duplicate(true)
	s=d.s.duplicate(true)
	n=d.people.duplicate(true)
	rng.seed=s.seed
	rng.state=d.rng
	journal=d.log.duplicate(true)
	pin=d.get("pin","")
	frame_pause=d.get("frame_pause",0.)
	initialize_systems()
	land.sync(s)
	cargo.recover()
	focus=use.prompt()
	record("读档",Routes.LIST[s.scene][0])
func retry():
	var saved=initial
	var retained=p.rage
	restore(saved)
	if s.scene in [18,19,20,22]:p.rage=maxf(p.rage,retained)
	practice_retry+=1
	record("重试","恢复起点 "+str(practice_retry))
	notify("已回到起点",2.)
func time_lapse():
	return s.rest_until>0 or (roof_trial!=null and roof_trial.data.until>s.tick)
func step(input:Dictionary):
	if not dialog.is_empty():return
	if frame_pause>0.:
		# Hardware and deterministic replays follow the same ordered edge queue.
		frame_pause=maxf(0.,frame_pause-DT)
		if frame_pause<.00001:frame_pause=0.
		if input.has("yaw"):p.yaw=input.yaw
		if input.has("pitch"):p.pitch=input.pitch
		stopped_edges.append_array(input.get("events",[]))
		stopped_tap.append_array(input.get("tap",[]))
		stopped_up.append_array(input.get("up",[]))
		if stopped_edges.size()>128:stopped_edges=stopped_edges.slice(-128)
		return
	if not stopped_edges.is_empty() or not stopped_tap.is_empty() or not stopped_up.is_empty():
		input=input.duplicate()
		input.events=stopped_edges+input.get("events",[])
		input.tap=stopped_tap+input.get("tap",[])
		input.up=stopped_up+input.get("up",[])
		stopped_edges=[]
		stopped_tap=[]
		stopped_up=[]
	if s.rest_until>0:
		if input.get("axis",Vector2.ZERO)!=Vector2.ZERO or input.get("jump",false):sky.cancel_rest()
		else:input={}
	last=frame
	frame=input
	pressed={}
	released={}
	for k in input:
		if typeof(input[k])==TYPE_BOOL and input[k] and not last.get(k,false):pressed[k]=true
	for k in last:
		if typeof(last[k])==TYPE_BOOL and last[k] and not input.get(k,false):released[k]=true
	for k in input.get("tap",[]): pressed[k]=true
	for k in input.get("up",[]): released[k]=true
	s.tick+=1
	s.time=s.tick*DT
	if frame.has("yaw"):p.yaw=frame.yaw
	if frame.has("pitch"):p.pitch=frame.pitch
	for i in range(notice.size()-1,-1,-1):
		notice[i][1]-=DT
		if notice[i][1]<=0.:notice.remove_at(i)
	if debug and (s.tick%6==0 or not pressed.is_empty()):
		sample.append([s.tick,frame.get("axis",Vector2.ZERO),pressed.keys(),p.pos,p.vel,p.wall,p.under])
		if sample.size()>3600:sample.pop_front()
	sky.step()
	fight.prepare()
	cargo.vehicles()
	if roof_trial:roof_trial.before_move()
	motion.step()
	if roof_trial:roof_trial.after_move()
	course.step()
	people.step()
	fight.resolve()
	cargo.objects()
	focus=use.prompt()
	use.step()
	cargo.resolve()
	law.step()
	story.step()
	if s.rest_until>0:sky.rest_step()
	if effects.size()>72:effects=effects.slice(-30)
	if sounds.size()>64:sounds=sounds.slice(-30)
	if s.tick%60==0:land.sync(s)
	if s.scene==0 and s.tick%12==0 and s.sights.size()<8:visit_sight()
	if s.tick%3600==0 and s.scene==0 and calm():need_save=true

func visit_sight():
	if p.hp<=0. or not p.ground:return
	for stop in land.Region.STOPS:
		var key=stop[1]
		if key in s.sights or p.pos.distance_squared_to(land.places[key])>8.*8.:continue
		s.sights.append(key)
		var num=s.sights.size()
		pay(34 if num==8 else 4,"八景  %d/8   ·   %s"%[num,stop[0]])
		if num==8:goal("走遍临川八景")
		if pin==key:pin=""
		if calm():need_save=true
		break
