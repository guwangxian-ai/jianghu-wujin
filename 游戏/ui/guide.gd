extends RefCounted
## Shared destinations for the compass, the paper map, and the contextual hint strip.
const SPOTS=[
	["醉月楼","inn",28,29,0.],["西巷练功","training",7.6,19.35,1.57],["西镖局","guild",8,42,0.],
	["白石桥","bridge",47,41,1.55],["果摊","fruit",40,38.7,3.14],["北院","yard",48,68,3.14],
	["归燕武馆","school",20,60,0.],["南仓","store",94,9,0.],["东岗","watch",87,41,0.],
	["东码头","delivery",106,40,1.57],["马厩","stable",70,29,.18],["钓台","fish",53,74,1.57],
	["烟波渡","harbor",49.4,97.6,.41],["东渡","cross",75,95,-1.57],["柳汀","fire",48.1,121,1.57],
	["杏林药庐","witch",30,100,0.],["听竹谷","woods",106,116,1.57,.98],["落霞崖","pine",82.6,143,-1.57,14.],
	["栖云寺","temple",111,154,.28],["演武场","arena",128,20,1.57],["行宫","palace",151,53,0.],["县牢","jail",139,1,3.14],
	["燕行台 · 竞速","sky_start",7.2,90.93,PI*.5,4.7],["北廊 · 飞桥","bridge_roof",43.9,55.38,PI*.5]]+preload("res://world/j_region.gd").STOPS
const EXPANDED={
	"training":["西巷·起跑位",Vector3(7.6,.45,-19.35)],"latch":["行宫北门",Vector3(156,1.88,-99)],
	"work":["码头货箱",Vector3(107,.5,-42.8)],"book":["藏卷阁",Vector3(151,1.2,-90)],"key":["梁上铁匙",Vector3(145,2.7,9)],
	"cell":["牢门",Vector3(139,1.63,15)],"gate":["东出口",Vector3(175,1.6,-20)],"wall":["借力墙",Vector3(17,3,-19.68)],
	"roof":["对面屋顶",Vector3(19.,2.9,-16.14)],"river":["觅船",Vector3(51,0,-102)],"gang":["果贩",Vector3(42.7,1.1,-37.2)]}
var app
var g
var label=""
var dest=Vector3.INF
var current=""
var text=""
var title=""
func _init(host):app=host;g=app.game
func mark(key):
	dest=Vector3.INF
	label=""
	current=key
	if key=="":return
	if key=="guild_box":
		label="西镖局货箱"
		dest=g.cargo.GUILD_BOX+Vector3.UP*1.23
	elif key=="sky_gate":
		var i=clampi(g.s.run_pad,0,3)
		dest=g.course.TARGETS[i]
		label=["蹬壁","第一檐","第二檐","第三檐"][i]
	elif key in EXPANDED:
		label=EXPANDED[key][0];dest=EXPANDED[key][1]
	elif key=="bag":
		label="银袋"
		var b=g.s.bag
		if b.status!="done":dest=b.pos+Vector3.UP*.7
	elif key=="cart":
		label="镖车"
		if not g.s.cart.gone:dest=g.s.cart.pos+Vector3.UP*2.65
	elif key=="ferry":
		label="渡牌";dest=g.s.ferry.pos+Vector3.UP*2.09
	elif key=="cart_help":
		label="接应车夫";dest=g.s.cart_help+Vector3.UP*2.5
	elif key=="fireboat":label="被困的船";dest=g.s.fire_pos+Vector3.UP*2.4
	elif key in g.n:
		var a=g.n[key]
		label=a.title
		dest=a.pos+Vector3.UP*2.21
	elif key in g.land.places:
		if g.land.NAMES.has(key):label=g.land.NAMES[key][2]
		else:
			for a in SPOTS:
				if a[1]==key:label=a[0]
		dest=g.land.places[key]+Vector3.UP*2.36
		if key=="pine":dest.y+=14.
func tick():
	var s=g.s
	var p=g.p
	var a=g.Routes.LIST[s.scene]
	var marker=""
	text=a[2]
	title=a[0]
	var near_goal=0.
	match s.scene:
		0:
			title="临川 · 随心游历"
			if s.bag.status=="sealed":
				title="白石桥 · 镖铃"
				text="沿街去看镖车，或去西巷练轻功"
				if s.cart.t<0.:
					title="镖局整备  ·  %d 秒后启程"%ceili(-s.cart.t)
					text="穿过酒楼左转看镖车，右转去白石桥"
				else:text="护镖可推开空车，夺镖须在车尾解绳"
				marker="cart"
			elif s.bag.status!="done":
				title="镖银易手"
				text="追回送到"+g.cargo.receipt_label()+"，私卖去南仓"
				marker="bag"
			else:
				text="打开舆图选去处，去听竹谷会一会叶青"
			if s.brawl==1 and p.pos.distance_to(g.at(40,36))<18.:
				title="果摊解围"
				marker="gang0"
				text="避开果摊和路人，击退青衣帮" if s.brawl_engaged else "找头领说和、出手相助，或继续赶路"
			elif s.fire==1 and p.pos.distance_to(s.fire_pos)<27.:
				title="渡口失火"
				text="{interact} 割缆、撑篙，或 {pull} 投石放梯"
				marker="fireboat"
		1:
			marker="roof" if p.wall>=0 or s.stats.wall>0 else "wall"
			text="{run} + {f} 跑两步就按 {jump}，贴左墙等青色提示"
			var phase=g.motion.lesson_phase()
			if phase=="wait":text="保持 {run} + {f}，等进度条变青再按 {jump}"
			elif phase=="ready":text="现在按 {jump} 蹬离，向右侧青色檐沿落脚"
			elif p.hang:text="抓住了，按 {jump} 翻上屋檐"
			elif phase=="late" or (p.ground and (p.pos.x>13.45 or s.stats.wall>0)):
				text="错过了落点，按 {retry} 回起点，下次早点起跳"
			elif s.stats.kick>0 and not s.complete:text="保持方向，抓檐后按 {jump} 翻上"
		2:
			text="保持冲刺跳过屋脊，拐进巷子切断视线"
			if s.lost>=3.:text="守住盲区，搜索还有 %d 秒"%maxi(0,ceili(18.-s.lost))
		3:
			marker="ferry"
			text="向帆船冲刺起跳，触水前再点 {jump}，上船按住 {interact}"
			if p.swim:text="游向船尾，靠近时按 {jump} 登船"
		4:
			marker="blade"
			text="{interact} 与叶青交谈，可选切磋或挑战高手三式"
		5:
			marker="ferryman"
			text="桥下是深潭，向北有三棵松，背后有石阶"
		6:
			marker="gate"
			text="护住谢六向东突围，蓄力掌可冲散盾阵"
			if s.battle==3:marker="witness";text="在西门找到谢六，可重新列阵"
		7:
			marker="witness" if s.book else "book"
			text="静止按 {evade} 潜行，{pull} 飞石熄灯，或从西侧脚手架翻墙"
			if s.book:text="带账册去演武场西门，找谢六签押"
		8:
			marker="gang0" if g.n.gang0.hp>0. else "vendor"
			text="交谈或出掌解围，避开果摊与路人"
			if s.quick_fight and s.brawl==1:
				marker=""
				title="护摊之战   ·   青衣帮   %d / 2"%s.wave
				text="靠近连点 {attack}，红环将满按 {guard}，接 {attack} 反击"
				if s.wave==2:text="先破弓手，长按 {attack} 重击破甲，别打坏果摊"
				elif s.wave_due>0.:text="后巷援手将至。转身找弓手，先借棚架避箭"
				elif p.rage>=60.:text="{point} 接 {interact} 破围，积满 100 怒按 {rage} 放绝招"
			if s.brawl==2 and not s.complete:
				marker="vendor"
				text="青衣帮已散去。按 {retry} 重新挑战" if s.quick_fight else "找阿杏再探青衣帮，或按 {retry} 重试"
		9:
			if not s.cell_open:
				marker="cell" if s.key else "key"
				text="进门左侧木梁，朝铁匙按 {pull}。也可向狱吏申诉"
			else:
				marker="brother"
				text="背师兄出牢门，临时放下按 {toss}"
		10:
			marker="master"
			text="向左前方的魏九敬茶。两张桌可下棋或比点"
		11:
			marker="cart" if s.bag.status=="sealed" else "bag"
			text="推车解围，或贴着车尾按住 {interact} 夺袋"
			if s.bag.owner=="thief":text="掌风、点穴或破架可使劫匪掉袋"
		12:
			title="货车接袋  ·  车程 %.2f 秒"%s.cart.t
			text="面朝正南长按 {toss}，看到青色「松手」再放开"
			if s.bag.status in ["air","ground","truck"]:marker="bag";text="银袋已脱手。可从矮墙西头绕行追车"
			elif s.cart.t>34.26 and g.bag_held():text="已错过车窗，按 {retry} 可从抛袋前重试"
		13:
			title="湿瓦对照  ·  %d 秒  ·  湿度 %d%%"%[int(s.time),roundi(s.wet*100.)]
			text=g.roof_trial.hint()
		14:
			marker="fireboat"
			text="靠近按 {interact} 割缆，再朝河心按 {interact} 撑篙。{pull} 飞石可放吊梯"
			if not s.rope:text="船缆已断，面向河心再按 {interact} 撑篙"
		15:
			marker="doctor" if s.packet!="hero" and p.load!="grain" else "ferryman"
			text="问郎中或脚夫，争取把药和粮都送到东渡"
		16:
			marker="inn" if s.fraud_clue==0 else "clerk"
			text="找掌柜、值夜伙计核实，或去东渡打听口音"
		17:
			text="跟着雪地脚印往东南走，或求助住持"
	if s.scene==0 and s.brawl!=1 and not (s.fire==1 and p.pos.distance_to(s.fire_pos)<27.):
		var hint=regional_hint()
		if hint!=null:marker=hint
	if s.lead!="" and s.rest_until==0 and s.battle!=1 and not s.duel and not s.spar:
		for lead in threads():
			if lead[0]!=s.lead:continue
			title=lead[1]+" · "+lead[4]
			text=lead[2]
			marker=lead[3]
			break
	if s.scene!=0 and s.complete and s.lead=="":
		title="已达成  ·  "+a[0]
		text=g.roof_trial.hint() if s.scene==13 else "{map} 选下一站，{retry} 再试一遍"
		marker=""
		if s.quick_fight and s.get("combat_log",{}).get("最高连击",0)>0:
			title="街战告捷   ·   最高 %d 连击   ·   破架 %d 次"%[s.combat_log["最高连击"],s.combat_log.get("破架",0)]
			text="{retry} 再战     ·     {trials} 试试 04 竹林决战或 06 一人敌百"
	if s.duel or s.spar:
		title="高手三式" if s.duel_round>0 else "切磋  ·  点到为止"
		text="红环将满按 {guard}，立刻接 {attack} 反击。破架取胜"
		if s.duel_round==2:text="近身相持。按 {evade} 侧步，{point} 出奇招"
		if s.duel_round==3:text="避开重劈，趁收剑时蓄力。退远可收手"
		marker=""
	if s.battle==1:
		text="跟谢六到东门。打断「护」字敌招，重掌破盾或断旗"
	if (s.duel or s.spar or s.battle==1 or (s.brawl==1 and s.brawl_engaged)) and s.clash<=0.:
		if p.rage>=100. and not g.loaded() and p.wall<0 and not p.swim and not p.hang and not p.ride and p.down<=0.:
			text="按 {rage} 一键施展绝招   ·   地面、空中都能出手"
		elif p.wall>=0:text="沿墙按 {jump} 蹬离，跳开后按 {attack} 还击"
		elif not p.ground and not p.hang and not p.swim:
			text="空中点按 {attack} 续招   ·   {point} 追击   ·   {interact} 压落点"
	if g.bag_held() and s.scene!=12:
		title="手提镖银  ·  负重"
		marker="store" if s.cart.hero_first else g.cargo.receipt_marker()
		text="{toss} 轻放，按住瞄准再松手。"+g.cargo.receipt_label()+"交还，南仓私卖"
	if p.load=="brother":
		marker="cart_help" if s.help_cart else "home"
		text="背人只能短跳。{point} 止血，{toss} 临时放下"
	elif p.load=="grain" or s.medicine:
		marker="ferryman"
		text="交到东渡船工手上。封桥时可往北走高桥"
	if g.pin!="":marker=g.pin
	if s.rest_until>0:marker=regional_hint()
	if s.tour!=0:
		title="飞燕三叠   %.2f 秒   /   "%(s.run_t/60.)+g.course.best_label()
		marker="sky_gate" if s.tour<3 else ""
		if s.tour==1:text="按住 {run} + {f} 起步，{jump} 接墙，在青线尽头前再跳"
		elif s.tour==2:
			if s.run_pad==0:text="沿左墙跑到青线中段，再按 {jump} 蹬向第一檐"
			else:text="连跳，依次落上三座屋顶   ·   {retry} 重跑    {toss} 离开"
		elif s.tour==3:text="三檐尽过   ·   {retry} 再跑一次    {toss} 结束计时"
		else:text="未能过檐   ·   {retry} 回到起跑线    {toss} 放弃"
	elif s.scene==1 and s.complete:
		text="{interact} 试跑飞燕三叠，或按 {retry} 重新练习贴墙"
	mark(marker)
	if s.act>0:
		var target=g.story.act_target()
		if s.act!=21 and target.is_finite() and (s.act!=18 or p.pos.distance_to(target)>5.):
			dest=target+Vector3.UP*2.35
			label={18:"刀客",19:("白衣刀客" if s.scene==22 else "夜行人"),20:"东出口"}[s.act]
			current="act"
		else:mark("")
		if s.act==21:
			title="醉月楼    /    "+g.DRILLS[s.drill]+"    ·    "+g.H_NAMES[p.school_h]
			text="{attack} 连按六式    ·    迎刀按 {guard}，接 {attack} 反击"
			if s.drill in [2,6]:text="挡住后向侧面绕，或后前 + {attack} 削架势"
			if s.drill in [3,4]:text="首招失手后先等收势。{evade} 闪避再反击"
			if s.drill in [5,7]:text="侧向闪开来枪，前前 + {attack} 突入"
		elif s.act==18:
			title="酒楼拔剑    /    余 %d 人"%s.remaining
			text="{lock} 锁定    ·    {attack} 连按六式    ·    跳起按 {point} 或 {interact} 变招"
		elif s.act==19:
			title=("落日决剑" if s.scene==22 else "雨夜追杀")+"    /    %d 秒"%maxi(0,ceili(s.act_end-s.time))
			text="正对墙面，{run} + {f} 助跑，按 {jump} 直上屋顶"
			if p.pos.y>2.:text="转向东面，檐边起跳   ·   空中 {point} 追击，{interact} 压落点"
			if s.scene==22 and s.pursuit_street and p.pos.y>2.:text="冲下屋檐，往东过白石桥，截住白衣刀客"
			elif s.scene==22:text="迎刀按 {guard} 反击，跳起接 {point} 追剑   ·   满怒 {rage} 绝招"
			elif p.pos.distance_to(g.n.gang0.pos)<5.:text="截住夜行人   ·   {lock} 锁定，空中 {attack} 连击"
			elif s.beat>=1 and p.pos.y<2.:text="可走街面抄近路，或 {run} + {f} + {jump} 重回屋顶"
		else:
			title="一掌破阵    /    "+("谢六暂避" if s.witness_wait else ("阵线松动" if s.beat else "护送谢六"))
			text="{pull} 放技能开路    ·    靠近谢六按 {interact} 让他暂避或跟随"
			if p.pos.x>151.:text="别落下谢六，两人一起越过东门"
		if not p.ground and not p.hang and p.wall<0 and p.pos.y>1. and s.act in [18,20,21]:
			text="空中 {attack} 连击    ·    {point} 追身    ·    {interact} 压落点"
		if s.act!=21 and p.rage>=100. and p.h_id not in [13,14,15,16]:
			if s.act==18 or (s.act==19 and p.pos.distance_to(g.n.gang0.pos)<8.) or (s.act==20 and p.pos.x<=151.):
				text="{rage}  "+g.Fight.FORMS.NAMES[p.school_h][13]+"    ·    跑动或空中也能直接施展"
	elif s.act_fail:
		title="本场失利    ·    "+a[0]
		var lesson={18:"贴近掌柜，把桌子推到两人之间",19:"沿巷口抄近路，或从墙下重新直上",20:"靠近谢六，先按 {interact} 让他暂避",21:"等红环将满再招架，接一记反击"}.get(s.scene,"再试一次")
		if s.scene==21 and s.time>=s.act_end:lesson="交手超时，挡住后试试绕侧出招"
		elif s.scene in [18,21] and not s.h_trace.is_empty():
			var last=s.h_trace[-1]
			if last.result=="受创":
				lesson="最后一击没挡住，刀将到时再招架"
				for i in range(s.h_trace.size()-2,-1,-1):
					var entry=s.h_trace[i]
					if last.tick-entry.tick>30:break
					if entry.result=="受创":continue
					lesson={"被挡":"上一招被挡，换到侧面再出手","挥空":"上一招挥空，等他进身再攻","被反制":"上一招被反制，先停手诱他出刀","碰壁":"上一招撞墙，换到开阔处再攻"}.get(entry.result,lesson)
					break
		text=lesson+"    ·    {retry} 重试    ·    {trials} 换场"
	elif s.scene>=18 and s.complete:
		text="手动 %d 连    ·    真连 %d    ·    破架 %d    ·    {retry} 重试    ·    {trials} 换场"%[s.combat_log.get("手动连击",0),s.combat_log.get("最长真连",0),s.combat_log.get("破架",0)]
	if p.get("h_hint","")!="" and s.clash<=0. and not s.act_fail and not s.complete:text=p.h_hint
	if current!="" and dest.is_finite():near_goal=p.pos.distance_to(dest)
	if near_goal<3.6 and g.pin!="" and current not in ["bag","cart","ferry"]:
		g.pin=""
	text=app.keys_in(text.replace("；","，"))
func travel(i):
	if g.s.medicine or g.s.get("ferry_job",false) or g.s.brother=="ground":
		app.flash("这趟有托付。请先交货、递牌或安置伤者。")
		return false
	if not g.calm() or g.s.mini!="" or g.s.rest_until>0:
		app.flash("未脱身、战斗中或负重时不能搭车。")
		return false
	if g.s.scene==1:
		app.flash("练功巷与外界分开。请从菜单进入自由江湖。")
		return false
	var a=SPOTS[i]
	var dest=g.at(a[2],a[3],a[5] if a.size()>5 else 0.)
	var h=g.land.ground(dest,dest.y+.5)
	dest.y=h[0]
	if not g.land.fits(dest,.239,1.63) or h[1]=="water":
		var ok=g.land.nav_point(dest)
		dest=Vector3(ok.x,0,ok.y)
		dest.y=g.land.ground(dest,h[0]+.5)[0]
	g.course.leave()
	g.p.pos=dest
	g.p.yaw=a[4]
	g.p.pitch=.49 if a[1]=="pine" else .22
	g.p.vel=Vector3.ZERO
	g.p.face=g.forward()
	g.p.ride=false
	g.p.push=Vector3.ZERO
	g.p.station=""
	g.p.lock=""
	g.p.wall=-1
	g.p.hang=false
	g.p.wall_count=0
	g.p.turn=0.
	g.motion.sample_floor()
	g.pin=""
	g.record("驿行",a[0])
	g.notify("抵达  ·  "+a[0],2.,1)
	return true

# Every entry is recomputed from the save. Following a lead changes navigation only.
func threads():
	var s=g.s
	var p=g.p
	var list=[]
	var b=s.bag
	var desc="%s  ·  第 %d 趟，%s。移开空车或靠近车尾。"%[s.cart.route,s.journey,"东往西" if s.cart.rev else "西往东"]
	var id="cart"
	var caption="路上"
	if b.status=="done":
		desc="上回%s。下一趟约 %d 秒后整备。"%[s.deals.get(s.journey,{}).get("title","已歇镖"),maxi(0,ceili(s.next_cart-s.time))]
		id="dispatcher"
		caption="收讫"
	elif g.bag_held():
		desc="交回"+g.cargo.receipt_label()+"，或绕到南仓，避开官差私卖。"
		id="store" if s.cart.hero_first else g.cargo.receipt_marker()
		caption="取舍"
	elif b.status!="sealed":
		desc="银袋已经离车。循着响动追回，或看看谁会接手。"
		id="bag"
		caption="易手"
	elif s.cart.t<0.:caption="待发"
	list.append(["silver","白石桥镖案",desc,id,caption])
	desc="行宫藏卷阁里有渡工真账。潜入取出，或去找师兄。"
	id="book"
	caption="寻账"
	if s.ending!="":
		desc=s.ending+"。"+("陆衡约在第 %d 趟帮你护镖。"%s.aid_trip if s.aid_trip else "陆衡愿再护一趟镖，醉月楼等你。")
		id="brother"
		caption="旧案已结"
	elif s.letter:
		desc="将东渡的回执交给陆衡。"+("他在醉月楼里等你。" if s.brother=="safe" else "先去救师兄。")
		id="brother" if s.brother=="safe" else "jail"
		caption="捎信"
	elif s.wages:
		desc="渡钱已经补齐，船帮复班。到东渡取渡工的回执。"
		id="ferryman"
		caption="发薪"
	elif s.proof:
		desc="谢六已签押。可交到东岗讨薪，或向狱吏申诉。"
		id="archivist"
		caption="有据"
	elif s.book:
		desc="找谢六验账，或去南仓卖消息。他认得这本账。"
		id="witness"
		caption="核实"
	list.append(["wage","三月渡钱",desc,id,caption])
	desc="信物、镖局保书或签押账册均能申诉。铁匙在东梁。"
	id="gaoler"
	caption="探监"
	if s.brother=="safe":
		desc="陆衡跟着这趟镖，正在守车尾。" if s.aid_trip==s.journey else "师兄已在醉月楼安顿。可听他说当年的渡工旧案。"
		id="brother"
		caption="安顿"
	elif p.load=="brother":
		desc="沿路避开耳目，随时可放下师兄或点穴止血。"
		id="cart_help" if s.help_cart else "home"
		caption="护送"
	elif s.cell_open:
		desc="牢门开了。靠近陆衡背起他，送去醉月楼或接应车。"
		id="brother"
		caption="接人"
	elif s.trust>0 and not s.help_cart:
		desc="镖局肯作保了。先请秦镖头调车，再去县牢接人。"
		id="dispatcher"
		caption="接应"
	list.append(["rescue","狱中故人",desc,id,caption])
	desc="醉月楼的魏九愿意传授折燕。请他喝茶或当面切磋。"
	id="master"
	caption="访师"
	if s.master_trial or s.teaching:
		desc="西巷贴墙起跳，再按一次跳跃蹬离，给师门看一招。"
		id="training"
		caption="试身手"
	elif s.mastered or s.token or s.trust>0:
		desc="归燕武馆可挂牌收徒。学过折燕，蹬墙借力更省轻功。"
		id="student"
		caption="授徒" if s.school else "开馆"
	list.append(["school","归燕一脉",desc,id,caption])
	desc="去听竹谷找叶青。比剑能取信物，旧交也有说服的余地。"
	id="blade"
	caption="切磋"
	if s.snow==1:
		desc="山亭失约，循雪地脚印寻人，或找住持借援。"
		id="temple"
		caption="风雪"
	elif s.token:
		desc="信物可在县牢出示。也可重访听竹谷，再比一场。"
		caption="有信"
	list.append(["duel","竹影来书",desc,id,caption])
	desc="去柳汀看看。岸边有刀可割缆绳，近岸有吊梯。"
	id="fire"
	caption="渡头"
	if s.fire==1:
		desc="飞石放梯，或先断缆再撑篙。火势还剩 %d 秒。"%ceili(s.fire_time)
		id="fireboat"
		caption="失火"
	elif s.ford==1 or s.late or s.grain_late:
		desc="药包轻，粮担沉。问西渡郎中和脚夫，送到东渡。"
		id="ferryman" if s.medicine or p.load=="grain" else "harbor"
		caption="补送" if s.ford==2 else ("春汛" if s.season==0 else "涨水")
	elif s.fire>1:
		desc="追帆船取渡牌，到东渡找船工谋一份差事。"
		id="porter" if s.get("ferry_job",false) else "ferryman"
		caption="船帮"
	list.append(["river","两岸生计",desc,id,caption])
	desc="东码头商行能租铺，货价随镖案变化。门口有搬箱短工。"
	id="smith"
	caption="开铺"
	if s.shop:
		desc="铺里还有 %d 件货，%d 文待收。每日清晨结账。"%[s.stock,s.earnings]
		caption="经营"
	if s.debt>0:
		desc="欠阿杏 %d 文。给她赔钱，或到东码头搬箱抵债。"%s.debt
		id="vendor"
		caption="欠账"
	elif s.warrant>0:
		desc="旧案还在。问东岗案牍谁认出了你，再决定要不要销案。"
		id="archivist"
		caption="旧案"
	elif s.fraud==1:
		desc="有人冒名赊酒。先找值夜伙计，再问东渡船工。"
		id="clerk" if s.fraud_clue==0 else ("ferryman" if s.fraud_clue==1 else "inn")
		caption="冒名"
	list.append(["town","市井往来",desc,id,caption])
	desc="陪谢六过盾阵，一起抵达东出口。阵线可破，掌旗者可制。"
	id="witness"
	caption="护证"
	if s.battle==1:id="gate";caption="突围"
	elif s.witness_ok:caption="守约";desc="护证成功。谢六愿意为你辨认真账。"
	list.append(["army","演武场之约",desc,id,caption])
	return list
func regional_hint():
	var s=g.s
	var p=g.p
	if s.rest_until>0:
		title="醉月楼 · 镖案还在继续"
		text="正在歇脚，移动或起跳可提前起身"
		return ""
	if s.battle==1:
		title="护证出阵"
		text="保持谢六在身边，一起到东门。用蓄力掌破盾"
		return "gate"
	if s.duel or s.spar:
		title="请教武艺"
		text="对手出手前的一瞬按 {guard} 招架，打空架势可取胜"
		return "master" if s.spar else "blade"
	if s.fraud==1 and p.pos.distance_to(g.at(28,32))<12.:
		title="红巾冒名"
		text="听听伙计怎么说。去东渡也能查出口音"
		return "clerk" if not s.fraud_clue else ("ferryman" if s.fraud_clue==1 else "inn")
	if s.snow==1 and p.pos.distance_to(g.at(111,154))<33.:
		title="雪夜失约"
		text="脚印向东南去了，向住持借援也能救人"
		return ""
	if s.ford==1 and p.pos.distance_to(g.at(59,96))<27.:
		title="春汛争渡" if s.season==0 else "涨水争渡"
		text="一班船两个行人。药能踏水送，粮担要走桥"
		return "doctor"
	if s.mini=="fish":
		title="临河垂钓"
		text="浮漂下沉再按 {interact} 收线"
		return ""
	if s.master_trial or s.teaching:
		title="归燕 · 一招见真章"
		text="沿墙冲刺起跳，接墙后再跳，或试一次精准招架" if s.master_trial else "给弟子示范一次蹬墙"
		return "training"
	if p.pos.distance_to(g.course.START)<4.:
		title="燕行台 · 飞燕三叠"
		text="{interact} 开始，向东贴墙蹬离，接连落上三处青色屋檐"
		return ""
	if p.pos.distance_to(g.at(15,19))<7.63:
		title="西巷 · 试身法"
		text="{run} 助跑贴墙，{jump} 起跳，沿墙再跳蹬向对面"
		return "roof" if p.wall>=0 else ""
	if p.pos.x>125. and -p.pos.z>50. and -p.pos.z<107. and not s.book:
		title="行宫 · 账册"
		text="停步按 {evade} 潜行，{pull} 飞石熄灯，藏卷阁在北侧"
		return "book"
	if p.pos.x>123. and p.pos.z> -3.5 and s.brother!="safe":
		title="县牢 · 陆衡"
		text="向狱吏申诉，或朝东梁按 {pull} 取钥匙"
		return "brother" if s.cell_open else ("cell" if s.key else "key")
	if p.pos.distance_to(g.at(114,116))<13.:
		title="听竹谷 · 叶青"
		text="切磋或以人情换信物。踩上竹台立刻跳可借力"
		return "blade"
	if p.pos.distance_to(g.at(82,143,14))<12.:
		title="落霞崖"
		text="从木板向西冲跳入潭，或转身沿石阶下山"
		return "ferryman"
	if p.pos.distance_to(g.at(150,20))<25.:
		title="演武场"
		text="找西门谢六约战，从六人前阵到百人旗阵"
		return "witness"
	if p.pos.distance_to(g.at(54,74))<8.:
		title="钓台"
		text="到钓竿旁按 {interact} 抛竿。渔家收鱼，酒楼做汤"
		return "fish"
	if p.pos.distance_to(g.at(20,63))<8.:
		title="归燕武馆"
		text="拜师、取信物或护镖后找林生，可以开馆收徒"
		return "student"
	if p.pos.distance_to(g.at(58,103))<17.:
		title="烟波渡"
		text="冲刺入水，触水前按 {jump} 连踏，登船可取渡牌"
		return "ferry" if not s.ferry_pass else "ferryman"
	if p.pos.distance_to(g.at(28,32))<7. and s.time>18.:
		title="醉月楼"
		text="魏九在左，沈娘在右。{book} 查近事，可另选一条线索"
		return ""
	if p.pos.distance_to(g.at(55,40))>48.:
		title=g.land.district(p.pos)+"  ·  江湖风闻"
		text="{book} 翻看风闻，{map} 选驿站。远处的镖案依然在继续"
		return ""
	return null
