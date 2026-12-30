extends "res://core/acts.gd"
## Encounters only set up actors and goals. The normal perception, combat and cargo rules resolve them.
const ARCHIVE=Vector3(151,0,-90)
const KEY=Vector3(145,2.7,9)
const LATCH=Vector3(156,1.9,-99)
const GATE=Vector3(139,0,15)
const FERRY=Vector3(73.6,0,-95)
const HERBS=[Vector3(117,0,-148),Vector3(120,0,-125),Vector3(38,0,-109),Vector3(80,0,-120),Vector3(131,0,-140)]
const LABELS={"brother":"师兄","grain":"粮担","packet":"药包"}
## These values must survive both ordinary saves and retries between waves.
const DEFAULTS={
	"quick_fight":false,"wave":1,"wave_due":0.,"morale":100,"routed":false,"volley_at":0.,
	"duel_round":0,"clash":0.,"clash_ready":false,"renown":0,"feud":0,"market_day":0,
	"honor_tea":0,"watch_called":false,"watch_time":0.,"market_harm":false,
	"act":0,"act_fail":false,"beat":0,"remaining":0,"act_end":0.,"turn_at":0.,
	"read_count":0,"read_until":0.,"read_kind":"","inn_ruin":{},"last_raid":0,"raid_at":0.,"raid":false
}
func _init(game):
	super(game)
	s.merge(DEFAULTS.duplicate(true))
func reputation(delta,reason):
	var old=s.renown
	s.renown=clampi(old+delta,-5,5)
	if s.renown==old:return
	log_it("声望",reason+"  %+d  现为 %+d"%[s.renown-old,s.renown])
	info(reason+"  ·  江湖声望 %+d"%s.renown,2.5,1 if delta>0 else 2)
func market_result(peace):
	if peace:
		s.feud=maxi(0,s.feud-1)
		s.raid_at=0.
		log_it("说和","青衣帮退让  ·  积怨 %d"%s.feud)
	else:
		s.feud=mini(3,s.feud+1)
		log_it("结怨","青衣帮认得你了  ·  积怨 %d"%s.feud)
		if s.scene==0 and s.last_raid!=s.day:
			s.raid_at=s.time+42.
			info("青衣帮放话要在醉月楼堵你。可先找掌柜说和。",4.,2)
	if s.market_day!=s.day and not s.market_harm and not s.broken and s.debt==0:
		s.market_day=s.day
		reputation(1,"守住一街安宁")
func quick_fight():
	if s.scene!=8 or s.brawl!=1 or s.quick_fight:return
	s.quick_fight=true
	s.brawl_engaged=true
	g.notice.clear()
	p.rage=30.
	p.face=flat(n.gang0.pos-p.pos).normalized()
	p.yaw=atan2(p.face.x,-p.face.z)
	p.lock="gang0"
	g.people.deploy_gang(1)
	g.focus=g.use.prompt()
	info("护住果摊  ·  先破刀阵，留心后巷援手。",2.6,1)
	log_it("街战","第一拨  ·  青衣帮拦街")
	g.initial=g.snapshot()
func prepare(index):
	match index:
		0:p.pitch=.138
		1:
			for a in n.values():a.active=false
			s.cart.gone=true
			s.truck.gone=true
			s.bag.status="done"
			s.bag.owner=""
		2:
			for a in [n.guard1,n.guard2,n.roof_guard]:
				a.pos=at(17.6-a.order*.36,48,5.12) if a.id=="roof_guard" else at(25.+a.order,42)
				face(a,p.pos)
			var k=g.law.incident("resist",p.pos,3,"roof_guard","rooftops")
			g.law.confirm(k,"roof_guard",p.pos)
			s.trust=0
		3:
			p.pitch=.23
			s.ferry.pos=at(58.45,103.)
			g.sky.force(4,180.)
		4:
			n.blade.pos=at(114.,116.,1.68)
			n.blade.face=Vector3.LEFT
			p.pitch=.17
		5:
			s.mountain=true
			p.pitch=.49
		6:
			g.people.start_field(100)
		7:
			g.sky.force(0,260.,2)
			s.clock=1671.
		8:g.people.activate_brawl()
		9:
			g.sky.force(1,260.,2)
			s.help_cart=true
			n.cartman.active=true
			s.trust=1
		10:
			p.pitch=.18
			s.clock=685.
			s.relation=1
		11,12:
			var t=24.7 if index==11 else 29.75
			s.cart.t=t
			s.cart.pos=at(8.+1.6*minf(t,28.08),40)
			s.cart.speed=1.6
			s.cart.ambush=true
			s.cart.moving=true
			s.bag.pos=g.cargo.tail()+UP*1.26
			n.esc1.pos=s.cart.pos+Vector3(2.22,0.,.84)
			n.esc2.pos=s.cart.pos+Vector3(-2.03,0.,-1.)
			n.thief.pos=at(50,39.6)
			s.block.pos=at(54.84,40.)
			s.block.force="thief"
			n.guard2.pos=at(46,41.75)
			n.guard2.face=Vector3.RIGHT
			if index==12:
				s.cart.hero_first=true
				s.cart.original=false
				s.cart.stolen=true
				s.cart.recognized=true
				s.cart.stuck=1.7
				g.cargo.switch_to("hand","hero",g.cargo.carry_point(p))
				n.thief.pos=at(37,41)
				n.thief.wait=7.
				n.thief.hold=6.
				for a in [n.esc1,n.esc2]:
					a.pos=at(41,40)
					a.clue=p.pos
					a.hold=5.
				n.guard2.pos=at(38,40)
				p.pitch=.175
		13:p.pitch=.27
		14:
			start_fire()
		15:
			s.trust=1
			g.sky.force(2,150.)
			begin_ford()
		16:
			g.sky.force(2,180.,2)
			begin_fraud()
		17:
			s.season=3
			g.sky.force(5,240.,2)
			begin_snow()
			p.pitch=.32
		18,19,20,21:prepare_act(index)
		22:prepare_act(19)
func start_duel(master=false,challenge=false):
	if s.duel or s.spar:return
	s.duel=not master
	s.spar=master
	s.duel_t=0.
	s.duel_round=1 if challenge and not master else 0
	s.read_count=0
	s.clash=0.
	s.clash_ready=false
	var a=n.master if master else n.blade
	a.hp=a.max_hp
	a.poise=60.
	a.immune=0.
	a.disarm=0.
	a.erase("launch")
	a.push=Vector3.ZERO
	a.guard=false
	a.riposte=false
	a.beats=0
	a.cool=1.15
	a.stun=0.
	a.down=0.
	a.intent="fight"
	p.lock=a.id
	p.combat=4.
	if not master:g.pin="blade"
	if s.duel_round:
		info("叶青  ·  第一式「试锋」。连破三式才算赢。",3.,1)
	else:info("切磋开始  ·  破架或击败对手，退远可收手。",3.5,1)
	log_it("约战",a.title)
func next_exchange():
	var a=n.blade
	g.fight.cancel(a)
	g.fight.reset_chain()
	p.lock=a.id
	p.combat=4.
	a.down=0.
	a.hp=a.max_hp
	a.poise=60.
	a.immune=0.
	a.stun=.28
	a.cool=.56
	a.guard=false
	a.disarm=0.
	a.erase("launch")
	a.push=Vector3.ZERO
	a.grace=0.
	a.riposte=false
	a.beats=0
	s.duel_round+=1
	s.read_count=0
	s.clash_ready=s.duel_round==2
	g.fight.gain(20)
	var title="第二式「回燕」  ·  贴身架剑，提防二连刺。" if s.duel_round==2 else "第三式「断竹」  ·  快刺之后有重劈。"
	log_it("换招",title)
	sound("bell",a.pos)
	info("叶青  ·  "+title,2.8,1)
## Bind once in the second exchange. A ranged fighter can keep her at arm's length.
func clash_step():
	if not s.duel or s.duel_round!=2:return false
	var a=n.blade
	if s.clash_ready and p.ground and not p.ride and not g.loaded() and p.stun<=0. and p.down<=0. and p.atk=="" and a.stun<=.265 and a.down<=0. and not a.attacking and a.pos.distance_to(p.pos)<2.1 and clear_to(a.pos):
		s.clash_ready=false
		s.clash=1.2
		g.fight.reset_chain()
		p.vel=Vector3.ZERO
		p.push=Vector3.ZERO
		a.push=Vector3.ZERO
		a.stun=1.2
		a.guard=true
		face(a,p.pos)
		face(p,a.pos)
		var q=p.pos.lerp(a.pos,.5)+UP*1.27
		fx("clash",q,p.face)
		sound("clash",q)
		log_it("相持",["剑压刃","掌封腕","腿架膝"][p.school_h])
	if s.clash<=0.:return false
	s.clash=maxf(0.,s.clash-STEP)
	if g.hit("rage") and p.rage>=100.:
		s.clash=0.
		a.guard=false
		return false
	if s.clash>1.05:return true
	var choice=""
	if g.hit("evade") and p.energy>=15.:
		g.pressed.erase("evade")
		p.energy-=15.
		p.evade=.2
		var side=p.face.cross(UP)
		p.evade_dir=side*(-1. if g.move_dir().dot(side)<0. else 1.)
		a.stun=.55
		choice="借力  ·  绕至侧面"
	elif g.hit("point") and p.qi>=15. and s.tick>=p.h_tech_cd:
		p.qi-=15.
		p.h_tech_cd=s.tick+240
		p.qi_time=0.
		a.stun=.76
		if p.school_h==0:a.disarm=1.4
		elif p.school_h==1:a.push=p.face*10.
		else:p.push=p.face.cross(UP)*8.
		choice=["观招  ·  卸剑","沉桩  ·  震退","借步  ·  切侧"][p.school_h]
	elif g.hit("attack"):
		g.pressed.erase("attack")
		a.poise=maxf(1.,a.poise-21.)
		a.push=p.face*5.4
		a.stun=.41
		choice=["压剑","封腕","架膝"][p.school_h]+"  ·  削去架势"
	elif s.clash<=0.:
		p.push=-p.face*8.2
		p.poise=maxf(1.,p.poise-22.)
		p.stun=.35
		a.stun=0.
		choice="剑势落败  ·  退后重整"
	else:return true
	s.clash=0.
	a.guard=false
	a.cool=a.stun+.08
	sound("clash",a.pos)
	fx("clash",a.pos+UP,p.face)
	log_it("架剑",choice)
	info(choice,1.25,1)
	return true
func end_duel(won):
	if not (s.duel or s.spar):return
	if won and s.duel_round in [1,2]:
		next_exchange()
		return
	var challenge=s.duel_round==3
	var a=n.master if s.spar else n.blade
	var was_spar=s.spar
	s.duel_round=0
	s.clash=0.
	s.clash_ready=false
	s.spar=false
	s.duel=false
	a.down=0.
	a.hp=a.max_hp
	a.poise=60.
	a.stun=0.
	a.push=Vector3.ZERO
	a.erase("launch")
	a.immune=0.
	a.disarm=0.
	a.riposte=false
	a.guard=false
	a.intent="idle"
	a.cool=1.
	g.fight.cancel(a)
	g.fight.reset_chain(not won)
	p.lock=""
	p.combat=0.
	p.hp=maxf(p.hp,52.)
	p.stun=0.
	p.down=0.
	p.poise=60.
	if won:
		if was_spar:learn()
		else:
			s.ring=true
			s.token=true
			if s.scene==4:g.done("竹间夺信  ·  叶青认输")
			else:g.goal("竹间夺信")
			if challenge:
				if not "听竹三式  ·  剑心相照" in s.achievements:reputation(1,"连破三式")
				g.goal("听竹三式  ·  剑心相照")
				info("叶青  ·  三式尽破。这场我输得痛快！",4.,1)
			else:info("叶青  ·  这信物交你。再过我的三式如何？",4.,1)
	else:
		if not was_spar:
			p.pos=at(109,112.9)
			p.vel=Vector3.ZERO
			g.motion.sample_floor()
		info("点到为止。退一步，还能再来。")
	log_it("收手",str(won))
func learn():
	if s.mastered:return
	s.master_trial=false
	s.mastered=true
	s.relation+=1
	g.goal("习得折燕  ·  蹬墙省力")
	info("师傅  ·  给自己留一口气。蹬墙时借力，能省三点轻功。",5.,1)
func battle_end(ok):
	if s.battle!=1:return
	log_it("过门" if ok else "失守","玩家 %s 气血 %d，谢六 %s 气血 %d"%[p.pos,p.hp,n.witness.pos,n.witness.hp])
	s.witness_wait=false
	s.battle=2 if ok else 3
	s.witness_ok=ok
	for id in g.people.troops:
		var soldier=n[id]
		g.fight.cancel(soldier)
		if ok and soldier.active and soldier.hp<=0.:soldier.retire_at=s.time+1.5
		elif not ok or soldier.intent not in ["yield","rout"]:soldier.active=false
	var a=n.witness
	a.hp=60.
	a.down=0.
	a.stun=0.
	a.pos=at(175.,20.) if ok else a.home
	a.active=true
	p.lock=""
	if ok:
		if not s.paper:reputation(1,"护证出阵")
		s.paper=true
		g.trust(1,"护证出阵")
		if s.scene in [6,20]:g.done("一掌破阵  ·  护谢六出东门" if s.scene==20 else "护证出阵  ·  谢六平安")
		else:g.goal("护证出阵")
		info("谢六  ·  我肯作证，拿到账册就来找我。",4.,1)
	else:info("人已退回西门。找谢六可再闯一次。",3.5,2)
	log_it("校场","突围" if ok else "败退")
	if s.act==20:end_act(ok)
func view_book():
	s.book=true
	s.ledger_taken=true
	if g.law.guard_sight():g.law.incident("thievery",p.pos,2)
	info("账册上记着被扣的三个月渡钱，去找证人谢六。",4.5,1)
	g.pin="witness"
	g.goal("取出渡工账册")
func prove():
	if not s.book:return
	s.proof=true
	s.paper=true
	if s.scene==7:g.done("案中有据  ·  谢六签押")
	else:g.goal("谢六签押")
	g.pin="archivist"
	info("谢六  ·  此账无假。报东岗发工钱，或拿去县牢换人。",4.6,1)
func open_cell(legal):
	s.cell_open=true
	s.gate_safe=legal
	land.sync(s)
	if not legal:
		g.law.incident("escape",GATE,4)
		g.law.noise(GATE,15.,"metal")
		info("锁已开，快带师兄离开。",3.,2)
	else:info("文书验过，狱吏放行。",3.,1)
	sound("metal",GATE)
	g.pin="brother"
	log_it("开牢",str(legal))
func take_brother():
	if g.loaded() or p.ride or not s.cell_open:return
	s.brother="back"
	s.companion_hp=maxf(20.,s.companion_hp)
	n.brother.active=false
	p.load="brother"
	p.lock=""
	s.heal_time=5.
	g.pin="cart_help" if s.help_cart else "home"
	info("背人不能飞檐或出掌  ·  放下可暂避，点穴可止血。",4.2,1)
	log_it("背人")
func put_down():
	if p.load=="brother":
		s.brother="ground"
		n.brother.active=true
		n.brother.pos=p.pos if not p.swim else p.safe
		s.last_friend=n.brother.pos
		s.dropped=0.
		g.pin="brother"
		info("师兄  ·  你去吧，我在这等你。",3.1)
		log_it("放下师兄",n.brother.pos)
	elif p.load=="grain":
		s.grain="bank"
		n.porter.pos=p.safe
		n.porter.home=p.safe
		info("粮担交回脚夫。")
	p.load=""
func rescue():
	if p.load!="brother":return
	p.load=""
	n.brother.active=true
	n.brother.pos=at(26.7,30.3)
	n.brother.home=n.brother.pos
	n.brother.hp=n.brother.max_hp
	s.brother="safe"
	s.first_rescue=true
	g.pin=""
	s.help_cart=false
	n.cartman.active=false
	if s.scene==9:g.done("兄弟归来  ·  师兄已安置")
	else:g.goal("师兄脱险")
	info("师兄  ·  镖银里有渡工的血汗钱，别让他们白忙。",4.,1)
	g.trust(1,"师兄归队")
	log_it("救出",str(s.gate_safe))
func send_receipt():
	if s.wages==0 or s.letter or s.ending!="":return
	s.letter=true
	g.pin="brother" if s.brother=="safe" else "jail"
	log_it("渡工回执","十二户签名，托交陆衡")
	info("东渡船工  ·  他们都摁了手印，烦你交给陆衡。",4.,1)
func close_chapter():
	if s.brother!="safe" or not s.letter or not s.wages or s.ending!="":return
	s.letter=false
	s.ending="旧账见光" if s.wages==1 else "倾囊相济"
	var words="那张真账终于出了衙门。连谢六也敢走正门了。" if s.wages==1 else "你替十二户垫下这笔钱。往后的路，让我也走一段。"
	if s.evidence_used:
		s.ending="两面江湖"
		words="万三也知道了账底。我不问你卖了几文，只记得这十二个手印。"
	g.goal("三月渡钱  ·  "+s.ending)
	g.pin=""
	log_it("回执",s.ending)
	if s.scene==0:g.need_save=true
	g.life.open("渡钱旧案 · "+s.ending,words,[["兄弟一起护下一趟镖","joint"],["先在楼里养伤","close"]])
func recapture():
	if p.load=="brother":p.load=""
	n.brother.active=true
	n.brother.pos=at(139,-18)
	s.brother="cell"
	s.cell_open=false
	s.gate_safe=false
	s.companion_hp=55.
	land.sync(s)
	info("师兄被带回牢里，可探视或凭账册申诉。",4.2,2)
	g.pin="jail"
func rescue_step():
	if s.brother in ["back","ground"]:
		s.heal_time=maxf(0.,s.heal_time-STEP)
		if s.heal_time<=0.:s.companion_hp-=STEP*(.19 if s.brother=="ground" else .09)
		if s.companion_hp<=0.:recapture();return
		if s.brother=="back":
			s.last_friend=p.pos
			if s.companion_hp<22. and s.tick%420==0:info("师兄  ·  帮我点穴止血……",3.,2)
		else:
			s.dropped+=STEP
			if s.dropped>4. and not s.gate_safe:
				for id in ["gaoler","gaoler2","guard4"]:
					var a=n[id]
					if g.law.sees(a,n.brother.pos) and a.pos.distance_to(n.brother.pos)<2.05:
						recapture()
						return
			if s.tick%1050==0 and close_to(n.brother.pos,19.):info("师兄  ·  我还在这儿。")
func mount():
	if p.ride:dismount();return
	if g.loaded() or s.spooked>0.:return
	p.ride=true
	p.stealth=false
	p.mounted_speed=0.
	if s.trust<1 and not s.guild_pass:g.law.incident("horse",p.pos,1)
	p.pos=s.horse
	sound("hoof",p.pos)
	info("上马  ·  冲刺疾驰，交互下马。",2.8,1)
func dismount():
	p.ride=false
	s.horse=p.pos if not p.swim else p.safe
	p.vel*=.32
	var dest=p.pos+g.right_dir()*.98
	if land.fits(dest) and not land.is_river(dest):p.pos=dest
	p.mounted_speed=0.
	sound("hoof",p.pos)
func smash(who):
	if s.broken:return
	s.broken=true
	s.repair=s.time+125.
	var guilty=who=="hero" and (g.law.sees(n.vendor,p.pos,true) or close_to(n.vendor.pos,2.2))
	if guilty:
		s.debt=6
		s.cart.civilian=true
		s.vendor_saw=true
		g.law.incident("damage",at(40,36),1,"vendor")
		info("阿杏  ·  你掀了我的棚！赔六文，北院才给过。",4.,2)
	else:info("棚架倒了，那一步踩不到了。",3.)
	land.sync(s)
	fx("fruit",at(40,36,1.15))
	sound("crack",at(40,36))
	g.law.noise(at(40,36),12.,"hit")
	log_it("摊损",str(s.debt))
func repair(pay_money=true):
	if pay_money and not spend(s.debt,"修摊"):return
	s.debt=0
	s.broken=false
	s.fixed=true
	s.repair=0.
	s.help_owner=true
	land.sync(s)
	info("阿杏  ·  清了账，北院给你留门。",3.2,1)
	log_it("赔清")
func start_fire():
	s.fire=1
	s.fire_time=86.
	s.fire_pos=at(52,121)
	s.rope=true
	s.ladder=false
	n.sailor.active=true
	n.sailor.pos=s.fire_pos+UP*.18
	sound("alarm",s.fire_pos)
	info("船工  ·  船缆卡住了，放梯也成！",4.3,2)
func finish_fire(reason):
	if s.fire!=1:return
	s.fire=2
	s.life_saved+=1
	s.boat_rep+=1
	n.sailor.pos=at(47,119)
	if s.scene==14:g.done("柳汀救人  ·  "+reason)
	else:g.goal("柳汀救人")
	info("船工  ·  下回过河，算我请。",3.,1)
	log_it("火船",reason)
func begin_ford():
	s.flood=true
	s.ford=1
	s.ford_time=110.
	s.packet="bank"
	s.grain="bank"
	s.medicine=false
	n.porter.home=at(46,93.8)
	n.doctor.home=at(44.2,97)
	s.seat=""
	s.promise=""
	land.sync(s)
	info(("春汛" if s.season==0 else "涨水")+"封了南栈道。最后一班渡船只剩一个位置。",4.6,1)
func ferry_choice(who):
	if s.ford!=1 or s.seat!="":info("船已经离岸。");return
	if who in ["doctor","caravan"] and s.packet!="bank":return
	if who in ["porter","caravan"] and s.grain!="bank":return
	if who=="caravan" and s.trust<=0:return
	if s.passage.on:info("等这班船靠岸。");return
	s.seat=who
	g.cargo.embark(false,"doctor" if who=="caravan" else who)
	if who=="doctor":s.packet="sent"
	if who=="porter":s.grain="sent"
	if who=="caravan":
		s.grain="sent"
		s.packet="sent"
		g.trust(-1,"借镖车走高桥")
	s.ford_time=minf(s.ford_time,45.)
	info("船开了  ·  还有时间走白石桥补送。",3.5)
	log_it("让渡",who)
func take_packet():
	if s.packet!="bank":return
	s.packet="hero"
	s.medicine=true
	s.promise="medicine"
	g.pin="ferryman"
	info("小药包随身携带，可踏水送往东渡。",3.4,1)
func deliver_ford():
	if s.packet=="hero":
		s.packet="sent"
		s.medicine=false
		s.late=false
		g.pay(5,"送药")
	if p.load=="grain":
		p.load=""
		s.grain="sent"
		s.grain_late=false
		g.pay(7,"运粮")
	g.pin=""
	if s.ford==2 and not s.late and not s.grain_late:
		if s.scene==15:g.done("渡口补送")
		else:g.goal("渡口补送")
func end_ford():
	if s.ford!=1:return
	s.ford=2
	s.late=s.packet!="sent"
	s.grain_late=s.grain!="sent"
	if s.grain_late:s.supply=maxi(0,s.supply-1)
	if s.late:info("郎中绕行，次日药铺晚开。还可补送。",4.)
	if not s.late or not s.grain_late:
		s.boat_rep+=1
		if s.scene==15:g.done("春汛争渡  ·  "+("药粮皆到" if not s.late and not s.grain_late else "渡口有托"))
		else:g.goal("春汛争渡")
	log_it("末渡","药 "+s.packet+" / 粮 "+s.grain)
func begin_fraud():
	s.fraud=1
	s.fraud_clue=0
	s.wine_tab=4
	s.fraud_time=246.
	s.fraud_witness="face" if s.scene==16 else (["face","voice","none"][s.day%3])
	n.fake.active=true
	n.fake.pos=at(47.2,89.5)
	info("掌柜  ·  戴红巾的，夜里那四文酒钱还没结呢。",4.)
func end_fraud(path):
	if s.fraud!=1:return
	s.wine_tab=0
	s.fraud=2
	n.fake.active=false
	s.relation+=1
	if s.scene==16:g.done("冒名旧账  ·  "+path)
	else:g.goal("厘清冒名酒账")
	log_it("酒账",path)
	info("掌柜  ·  记清了，这回不再认错。",3.5,1)
func begin_snow():
	s.snow=1
	s.snow_time=218.
	n.blade.pos=land.tracks[-1]
	n.blade.hp=12.
	n.blade.active=true
	info("山亭无人，断杖旁有一串脚印。",4.,1)
func end_snow(method):
	if s.snow!=1:return
	s.snow=2
	s.snow_help=method!="自救"
	n.blade.pos=n.blade.home
	n.blade.hp=n.blade.max_hp
	if s.snow_help:
		s.relation+=2
		if s.scene==17:g.done("雪夜相援  ·  "+method)
		else:g.goal("雪夜相援")
	else:info("住持带人下山，叶青已经脱险。")
	log_it("山亭",method)
func in_cone(pos,dir,reach,cosine=.44):
	var v=pos-p.pos
	return flat(v).length()<=reach and absf(v.y)<2.5 and (v.length()<.88 or dir.dot(flat(v).normalized())>=cosine)
func melee(kind,dir,reach):
	var palm=kind in ["palm","heavy","mountain"]
	var sword=kind in ["blade","wave"]
	var power=kind in ["heavy","mountain"]
	var acted=(palm or sword) and smash_wood(p.pos,dir,reach,.29)
	if palm and touches(s.block.pos,kind,dir,reach,1.1):
		g.cargo.push_block(dir,7.75 if power else 5.68)
		acted=true
	if (palm or sword) and touches(at(40,36),kind,dir,reach,1.4,.5) and (power or kind=="wave" or close_to(at(40,36),2.3)):
		smash("hero")
		acted=true
	if (power or sword) and touches(s.horse,kind,dir,reach,1.1) and not p.ride:
		s.spooked=4.
		g.law.noise(s.horse,13.,"hit")
		acted=true
	if s.fire==1 and touches(s.fire_pos,kind,dir,reach,2.46):
		if sword and s.rope:
			s.rope=false
			sound("crack",s.fire_pos)
			info("缆绳断了  ·  面向河心撑篙。",3.,1)
		elif palm:
			if s.rope:info("先到岸边割缆。")
			elif dir.x>.23:
				s.fire_vel=5.7 if power else 3.55
				sound("splash",s.fire_pos)
		acted=true
	if sword and not s.backdoor and in_cone(LATCH,dir,reach):
		s.backdoor=true
		land.sync(s)
		sound("crack",LATCH)
		info("偏门开了。")
		acted=true
	return acted
func touches(pos,kind,dir,reach,extra,arc=.44):
	if kind=="mountain":return in_cone(pos,dir,reach,.707) and clear_to(pos,1.2,1.28)
	return in_cone(pos,dir,reach+extra,arc)
func visible_latch():
	# Test the near surface. The point at the centre of the closed door is inside its own solid.
	var q=LATCH+Vector3.BACK*(.29 if p.pos.z>LATCH.z else -.29)
	return absf(p.pos.z-LATCH.z)>.29 and land.clear(p.pos+UP*1.28,q)
func ranged(kind,dir,reach):
	if kind=="pull":
		if not s.key and in_cone(KEY-UP,dir,reach,.68) and land.clear(p.pos+UP*1.24,KEY):
			s.key=true
			info("梁上铁匙已到手  ·  靠近牢门开锁。",3.,1)
			sound("metal",KEY)
			return KEY
		var packet=n.doctor.pos+UP
		if s.packet=="bank" and in_cone(packet,dir,reach,.59) and land.clear(p.pos+UP,packet):
			take_packet()
			return packet
		return Vector3.INF
	if s.fire==1 and in_cone(s.fire_pos,dir,reach,.91) and land.clear(p.pos+UP*1.2,s.fire_pos+UP*1.3):
		s.ladder=true
		s.rope=false
		finish_fire("飞石放梯")
		return s.fire_pos+UP*2.
	if not s.backdoor and in_cone(LATCH,dir,reach,.71) and visible_latch():
		s.backdoor=true
		land.sync(s)
		info("窗栓落地，偏门已通。")
		return LATCH
	var best=INF
	var idx=-1
	for i in range(land.lanterns.size()):
		var light=land.lanterns[i]
		if light[1]=="" or light[1] in s.disabled_lamps or not in_cone(light[0]-UP,dir,reach,.947):continue
		if not land.clear(p.pos+UP*1.24,light[0]):continue
		var d=light[0].distance_to(p.pos)
		if d<best:best=d;idx=i
	if idx>=0:
		var light=land.lanterns[idx]
		s.disabled_lamps.append(light[1])
		info("灯灭了。有人来查动静。",2.2)
		fx("spark",light[0])
		if g.law.guard_sight():g.law.incident("damage",light[0]-UP,1,"lamp")
		return light[0]
	return Vector3.INF
func on_weather():
	if s.phase>=2 and s.rain>=.5 and s.fraud==0:begin_fraud()
	if s.climate==5 and s.snow==0 and not s.duel:begin_snow()
func next_day():
	if s.shop and s.stock>0:
		var sold=mini(s.stock,3 if not s.grain_late else 1)
		s.earnings+=sold*(6 if s.supply<3 else 4)
		s.stock-=sold
	if s.flood and s.ford!=1 and not s.medicine and p.load!="grain":begin_ford()
	if s.trust>0:info("镖局捎话  ·  下趟走"+("南栈道" if s.switch_route and not s.flood else "白石桥"))
	if s.repair>0 and s.debt==0:repair(false)
	s.gathered.clear()
	log_it("货价",str(s.supply))
func pass_time():
	if s.fire==1:fire_out()
	if s.ford==1:end_ford()
	if s.fraud==1:s.fraud_time=1.
	if s.snow==1:end_snow("自救")
	if s.next_day_flood:s.storm_total=0.
func fire_out():
	s.fire=3
	s.supply=maxi(0,s.supply-1)
	n.sailor.active=false
	info("船工被救起，烧掉一船货。近日进货要贵些。",3.5)
func step():
	if s.store_bolt>0.:
		s.store_bolt=maxf(0.,s.store_bolt-STEP)
		if s.store_bolt<=0.:land.sync(s);sound("wood",at(94,10))
	if p.ride:s.horse=p.pos
	elif s.spooked>0.:
		s.spooked-=STEP
		var v=s.horse+Vector3.FORWARD*STEP*4.2
		if land.fits(v,.42,2.) and not land.is_river(v):s.horse=v
		if s.tick%12==0:g.law.noise(s.horse,6.,"hit")
	if s.scene==1:return
	act_step()
	if s.raid_at>0. and s.time>=s.raid_at and s.brawl!=1 and g.calm() and close_to(at(28.,31.),8.):
		g.people.raid()
	if s.broken and s.debt==0 and s.time>s.repair:repair(false)
	if s.brawl==0 and close_to(at(40,36),12.) and s.time>124. and s.bag.status=="done" and not g.wanted():g.people.activate_brawl()
	if s.brawl==1 and s.act==0:
		var standing=0
		for i in range(4):
			var a=n["gang"+str(i)]
			if a.active and a.hp>0. and a.intent not in ["yield","rout"]:standing+=1
		if s.time>s.delay or not close_to(at(40,36),37.):
			g.people.close_brawl()
			log_it("果摊","青衣帮散去")
		elif standing==0 and s.quick_fight and s.wave==1:
			if s.wave_due==0.:
				s.wave_due=s.time+1.8
				info("后巷传来弓弦声  ·  援手将至。",1.8,2)
				sound("alarm",at(47,40))
			elif s.time>=s.wave_due:
				g.people.deploy_gang(2)
				info("青衣援军  ·  先断弓手，再破重甲。",2.8,2)
				log_it("街战","第二拨  ·  破甲夺弓")
		elif standing==0:
			var ambush=s.raid
			g.people.close_brawl(true)
			if ambush:
				s.feud=maxi(0,s.feud-1)
				if not s.market_harm:reputation(1,"护住醉月楼")
				g.goal("醉月楼退敌")
				return
			s.help_owner=true
			market_result(false)
			if s.scene==8:g.done("护下果摊" if not s.broken and s.debt==0 else "击退青衣帮")
			else:g.goal("击退青衣帮")
	if s.duel or s.spar:
		s.duel_t+=STEP
		var a=n.master if s.spar else n.blade
		if a.pos.distance_to(p.pos)>19. or s.duel_t>145.:end_duel(false)
	if s.battle==1:
		s.battle_time+=STEP
		if n.witness.pos.x>=171.7 and absf(n.witness.pos.z+20.)<=4.4 and p.pos.x>=171.5 and absf(p.pos.z+20.)<=4.4 and p.hp>0. and n.witness.hp>0.:battle_end(true)
		elif n.witness.hp<=0. or s.battle_time>230. or p.pos.x<122. or -p.pos.z>43. or -p.pos.z<1.:battle_end(false)
	if s.fire==0 and close_to(at(47,121),14.) and s.scene!=3:start_fire()
	if s.fire==1:
		n.sailor.pos=s.fire_pos+UP*.19
		s.fire_time-=STEP
		if s.fire_pos.x>54.55:finish_fire("断缆推舟")
		elif s.fire_time<=0.:fire_out()
	if s.ford==1:
		s.ford_time-=STEP
		if s.ford_time<=0. or (s.packet=="sent" and s.grain=="sent"):end_ford()
	if s.fraud==1:
		s.fraud_time-=STEP
		if s.fraud_time<=0.:
			s.fraud=3
			n.fake.active=false
			log_it("冒名客","离店，传言未证")
	if s.snow==1:
		s.snow_time-=STEP
		if s.snow_time<=0. or s.climate!=5:end_snow("自救")
	if close_to(at(85,143,14),7.):s.mountain=true
	if s.mountain and not s.arrived and close_to(FERRY,4.):
		s.arrived=true
		if s.scene==5:g.done("落霞赴渡  ·  抵达东渡")
		else:g.goal("落霞赴渡")
	if s.master_trial and s.stats.kick>s.teach_step:learn()
	if s.teaching and s.stats.kick>s.teach_step:
		s.teaching=false
		s.pupils+=1
		s.student_day=s.day
		g.goal("归燕授徒  ·  第 %d 位"%s.pupils)
	if s.mini=="fish":
		s.fish_timer-=STEP
		if s.fish_timer<=0. and s.bite==0.:
			s.bite=1.27
			sound("splash",p.pos)
			fx("splash",at(56,74,-.36))
			info("浮漂下沉  ·  快收线！",1.25,1)
		elif s.bite>0.:
			s.bite-=STEP
			if s.bite<=0.:s.mini="";s.bite=0.;info("鱼脱钩了。",1.75)
		if not close_to(at(54,74),3.5) or g.wanted():s.mini="";s.bite=0.
	rescue_step()
