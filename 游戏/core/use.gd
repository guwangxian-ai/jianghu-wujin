extends "res://core/system.gd"
## Only one verb wins. Priority, distance, facing, and an unobstructed hand/eye line decide it.
var picked={}
var cost=INF
var consumed=false
const TITLES={"master":"请茶 · 学艺","inn":"问掌柜","clerk":"问伙计","vendor":"和阿杏说话","receiver":"谈南仓买卖",
	"office":"查案卷","guild":"问镖头","witness":"与谢六交谈","duelist":"与叶青交谈","abbot":"请教住持","healer":"喝茶疗伤",
	"ferryman":"问船工","carrier":"问脚夫","doctor":"问郎中","fisher":"找渔家","apprentice":"看诊","trader":"商行买卖",
	"student":"武馆收徒","fake":"对质","brawler":"劝退青衣帮","patient":"背起师兄","friend":"问候"}
func offer(id,title,v,duration=.0,range_ok=2.35,priority=0,clear=true,eye=1.0):
	var delta=v-p.pos
	var ds=delta.length()
	if ds>range_ok or absf(delta.y)>1.98:return
	var angle=g.forward().dot(flat(delta).normalized())
	var value=ds+1.26*(1.-angle)-priority*3.
	if p.use_id==id and p.use>0.:value-=2.9
	if value>=cost:return
	if clear and not clear_to(v,1.2,eye):return
	cost=value
	picked={"id":id,"text":title,"pos":v,"hold":float(duration),"version":s.bag.v}
func prompt():
	picked={}
	cost=INF
	if p.stun>0. or p.down>0. or p.wall>=0 or p.hang or p.hp<=0. or s.clash>0. or (s.quick_fight and s.brawl==1):return {}
	if s.act>0:return g.story.encounter_offer()
	if g.roof_trial:
		var wait_label=g.roof_trial.offer()
		if wait_label!="":offer("roof_wait",wait_label,p.pos,0.,2.,5,false)
	if g.course.can_offer() and g.course.ready():offer("sky_run","试跑 · 飞燕三叠",p.pos,0.,2.,5,false)
	if s.scene==1 or s.tour!=0:return picked
	if p.ride:return {"id":"horse","text":"下马","pos":p.pos,"hold":.0,"version":s.bag.v}
	if s.mini=="fish":return {"id":"reel","text":"收线" if s.bite>0 else "收竿","pos":at(55,74),"hold":.0,"version":s.bag.v}
	if p.load=="brother":
		if s.help_cart:offer("rescue","交给接应车夫",s.cart_help,.6,3.,6)
		offer("rescue","安置师兄",at(28,29),.6,4.,6)
		return picked
	if p.load=="grain" or s.medicine:offer("deliver_ford","向船工交货",n.ferryman.pos,.6,2.9,5)
	if p.load=="grain":return picked
	var b=s.bag
	var in_store=absf(p.pos.x-94.)<2.8 and -p.pos.z>10.56 and -p.pos.z<13.2
	if in_store and s.store_bolt<=0. and (g.forward().z>.5 or (g.bag_held() and g.law.guard_sight())):
		offer("bolt","闩门断视线",at(94,10.3),0.,2.93,8,false)
	elif s.store_bolt>0. and absf(p.pos.z+10.)<1.6 and (not g.bag_held() or p.pos.z> -10.):
		offer("bolt","拔闩开门",at(94,10),0.,2.42,5,false)
	if g.bag_held():
		if p.pos.z<=-10.39:offer("sell","南仓交银  ·  24 文",g.cargo.FENCE,.6,2.55,5)
		offer("legal","交回"+g.cargo.receipt_label()+"货箱",g.cargo.receipt_point(),.6,2.32,5,true,1.23)
		for id in ["esc1","esc2"]:
			var a=n[id]
			if ready_person(a):offer(id,"交还镖师",a.pos,.6,2.32,4)
		return picked
	if s.fire==1 and s.fire_vel<.01 and p.ground and g.forward().x>.5:
		var anchor=at(48.1,121.,.1)
		if p.pos.distance_to(s.fire_pos)<5. and land.clear(p.pos+UP,s.fire_pos+UP):
			offer("cut_rope" if s.rope else "pole","岸刀割缆" if s.rope else "对河心撑篙",anchor,0.,2.1,8,false)
	if not s.backdoor and p.pos.distance_to(g.story.LATCH)<2.7 and g.story.visible_latch():
		offer("latch","卸掉偏门门栓",g.story.LATCH,0.,2.7,6,false)
	if b.status=="sealed" and g.cargo.can_untie(p.pos):
		offer("untie","车尾解绳  ·  取走银袋",g.cargo.tail()+UP*.45,1.2,2.15,6,false)
	elif b.status in ["ground","truck"] and (b.status!="truck" or s.truck.speed<.01 or p.station=="truck"):
		if dist(p.pos,b.pos)<=1.51 and land.clear(p.pos+UP*1.1,b.pos):
			offer("take","拾起银袋",b.pos,0.,2.17,6,false)
	if s.bag.status!="done":
		offer("push","推开空车",s.block.pos,.28,2.32,2)
	if p.station=="ferry" and not s.ferry_pass:offer("pass","拿回渡牌",s.ferry.pos,.28,4.2,4,false)
	if s.spooked>0.:offer("calm","安抚惊马",s.horse,.42,2.5,2)
	else:offer("horse","借马" if s.trust>0 or s.guild_pass else "骑走坐骑",s.horse,.26,2.2,1)
	if not s.ledger_taken:offer("book","取渡工账册",g.story.ARCHIVE,.6,2.36,4)
	if not s.cell_open:offer("cell","打开牢门" if s.key else "查看牢锁",at(139,-14.32),.37,2.1,3)
	if s.brother=="cell" and not s.cell_open:
		offer("parley","向狱吏申诉",n.gaoler.pos,.0,2.55,1)
	if s.debt>0:offer("yard","北院落锁  ·  欠六文",at(48,65.75),0.,2.4,1,false)
	offer("fish","抛竿钓鱼",at(54.6,74,.11),0.,2.25,2)
	if not s.inn_ruin.has(1):offer("board","棋局  ·  先连三子",at(30,33.42),0.,1.75,1)
	if not s.inn_ruin.has(0):offer("dice","骰局  ·  比点",at(25.,32.63),0.,1.73,1)
	offer("coat","更换行头",at(23.1,30.33),.36,1.8,2)
	offer("work","搬箱挣三文",at(107,42.8),1.7,2.1,1)
	if not s.backdoor and s.back_street:offer("secret","南仓暗号  ·  开偏门",at(156,100),.48,2.7,4)
	if s.battle in [0,3]:offer("field","护证人过阵",at(130,20),.0,3.4,1)
	if s.scene==4 and not s.duel and s.snow!=1:offer("npc_blade","再战叶青  ·  高手三式" if s.ring else "与叶青交谈",n.blade.pos,.0,5.6,3)
	if s.scene==17 and s.snow==1:offer("npc_abbot","请山门相助",n.abbot.pos,.0,5.,1)
	for i in range(g.story.HERBS.size()):
		if not i in s.gathered:offer("herb"+str(i),"采山草",g.story.HERBS[i],.4,2.05,1)
	for a in n.values():
		if not a.active or a.down>0. or not TITLES.has(a.role) or a.pos.distance_squared_to(p.pos)>8.5:continue
		if a.role=="patient" and not s.cell_open and s.brother=="cell":continue
		if a.role=="brawler" and (a.id!="gang0" or a.attacking or p.combat>0. or s.brawl!=1 or a.intent in ["rout","yield"]):continue
		if a.id=="witness" and s.battle in [0,1,3] and not s.book:continue
		if a.id=="master" and s.spar or a.id=="blade" and s.duel:continue
		var label=TITLES[a.role]
		if a.id=="brother" and s.brother=="safe":label="与师兄谈工钱"
		if a.id=="blade" and s.snow==1:label="救助叶青"
		if a.id=="vendor" and s.debt>0:label="赔偿果摊"
		if a.id=="witness" and s.book:label="请谢六作证"
		var prio=1 if a.id in ["master","blade","witness","vendor","inn","gang0"] else 0
		if a.id=="fisher" and (s.fish>0 or p.hp<100.):prio=2
		if s.fraud==1 and a.id=="clerk":prio=2
		if a.id=="brother":prio=1 if s.brother=="safe" else 3
		offer("npc_"+a.id,label,a.pos,.38 if a.id=="brother" and s.brother!="safe" else 0.,2.51,prio)
	return picked
func tool():
	if g.loaded() or p.ride or p.aim>0 or s.act!=0 or s.clash>0 or p.stun>0 or p.down>0 or p.hp<=0 or p.evade>0 or p.atk!="" or p.charging or p.block or p.wall>=0 or p.hang:return
	var q=g.story.ranged("pull",g.forward(),9.5)
	if q==Vector3.INF:q=g.story.ranged("stone",g.forward(),20.)
	if q==Vector3.INF:
		info("对准灯绳、门栓、铁匙或吊梯",1.4)
		return
	sound("metal",q)
	fx("spark",q)
	p.throw=.23
	log_it("取物",str(q))
func step():
	if g.hit("pull"):
		tool()
		return
	if not g.held("interact") or g.hit("interact"):consumed=false
	if p.load!="" and g.hit("toss"):g.story.put_down();return
	if consumed or p.aim>.05 or p.atk!="" or p.stun>0. or p.hit>0. or p.down>0. or p.charging or p.evade>0. or g.focus.is_empty() or not (g.held("interact") or g.hit("interact")):
		p.use=0.
		p.use_id=""
		return
	var id=g.focus.id
	if p.use_id!=id:p.use=0.;p.use_id=id
	if g.focus.hold<=0. and not g.hit("interact"):return
	p.use+=STEP
	if p.use+.00001<g.focus.hold:return
	var ver=g.focus.version
	p.use=0.
	p.use_id=""
	consumed=true
	act(id,ver)
func act(id,ver):
	log_it("交互",id)
	if id.begins_with("enc_"):
		g.story.encounter_use(id)
		return
	match id:
		"cut_rope":
			s.rope=false
			sound("crack",s.fire_pos)
			info("缆绳已断，面向河心撑篙。")
		"pole":
			if not s.rope and g.forward().x>.5:
				s.fire_vel=4.6
				sound("splash",s.fire_pos)
		"latch":
			s.backdoor=true
			land.sync(s)
			sound("crack",g.story.LATCH)
		"sky_run":g.course.start()
		"roof_wait":g.roof_trial.wait_next()
		"untie","take":g.cargo.ask("hero",ver,id=="untie")
		"legal","sell","esc1","esc2":g.cargo.submit(id,"hero",ver)
		"push":
			var d=Vector3.FORWARD if s.block.pos.z<=-40. else Vector3.BACK
			if s.block.pos.z<=-42.5:d=Vector3.LEFT
			g.cargo.push_block(d,6.2)
		"bolt":
			if s.store_bolt>0.:s.store_bolt=0.
			else:
				s.store_bolt=7.5
				for a in n.values():
					if a.active and absf(a.pos.x-94.)<1.94 and absf(a.pos.z+10.)<.41:
						a.pos.z=-9.53 if a.pos.z> -10.22 else -10.48
						a.path=PackedVector2Array()
				info("门已闩住。趁追兵破门之前交割。",2.5,1)
			sound("wood",p.pos)
			land.sync(s)
		"horse":g.story.mount()
		"calm":s.spooked=0.;info("马儿平静下来了。")
		"coat":
			p.wear=not p.wear
			info("换上伙计衣裳。熟人仍认得你。" if p.wear else "重新系上红巾。")
		"rescue":g.story.rescue()
		"deliver_ford":g.story.deliver_ford()
		"book":g.story.view_book()
		"cell":
			if s.key:g.story.open_cell(false)
			else:g.life.talk("gaoler")
		"parley":g.life.talk("gaoler")
		"pass":
			s.ferry_pass=true
			s.boat_rep+=1
			if s.scene==3:g.done("踏波追舟  ·  渡牌到手")
			else:g.goal("横渡取牌")
		"secret":s.backdoor=true;land.sync(s);info("听见两短一长，暗门开了。")
		"fish":
			s.mini="fish"
			s.fish_timer=g.rng.randf_range(2.05,4.45)
			s.bite=0.
			info("看浮漂。它沉下去再收线。",2.25)
		"reel":
			s.mini=""
			if s.bite>0.:
				s.fish+=1
				s.bite=0.
				info("收获一尾鱼  ·  现有 %d 尾"%s.fish,2.5,1)
				g.goal("临川垂钓")
			else:info("起早了，钩上只有水草。",1.8)
		"board":g.life.start_board()
		"dice":g.life.dice_menu()
		"work":
			if s.debt>0:
				s.debt=maxi(0,s.debt-3)
				if s.debt<=0:g.story.repair(false)
				else:info("以工抵债，尚欠三文。")
			else:g.pay(3,"码头帮工")
		"yard":info("找果摊阿杏赔钱，或去东码头搬箱抵债。")
		"field":g.life.field_menu()
		_:
			if id.begins_with("npc_"):
				var key=id.trim_prefix("npc_")
				if key=="brother" and s.brother!="safe":g.story.take_brother()
				elif key=="blade" and s.snow==1:g.story.end_snow("亲自相救")
				else:g.life.talk(key)
			elif id.begins_with("herb"):
				s.gathered.append(int(id.right(1)))
				s.herbs+=1
				info("采得山草，药庐可换钱。",2.,1)
