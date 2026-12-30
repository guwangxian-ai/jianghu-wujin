extends "res://core/system.gd"
func open(title,line,actions,kind="talk"):
	g.dialog={"title":title,"body":line,"actions":actions,"kind":kind}
	g.reset_input()
func close():
	g.dialog={}
	g.reset_input()
func dice_menu():
	open("骰盅","各掷两颗，点数大者胜。平手不计。只用临川铜钱。",[["练一局","roll0"],["押两文","roll2"]])
func field_menu():
	open("演武场 · 谢六","你走到哪，我就跟到哪。东口的人拦得紧，别落下我。",[["六人前阵","field6"],["十二人夹击","field12"],["二十四人旗阵","field24"],["百人围阵","field100"]])
func start_board():
	s.board=[0,0,0,0,0,0,0,0,0]
	open("三子棋","你执红，先把一条直线占满就算赢。",[],"board")

func table_winner(board):
	for row in [[0,1,2],[3,4,5],[6,7,8],[0,3,6],[1,4,7],[2,5,8],[0,4,8],[2,4,6]]:
		var a=board[row[0]]
		if a!=0 and a==board[row[1]] and a==board[row[2]]:return a
	return 0 if 0 in board else 3
func play_square(cell):
	if s.board.size()!=9 or cell<0 or cell>8 or s.board[cell]!=0:return
	s.board[cell]=1
	var result=table_winner(s.board)
	if result==0:
		var chosen=-1
		for who in [2,1]:
			for i in range(9):
				if s.board[i]!=0:continue
				s.board[i]=who
				var check=table_winner(s.board)
				s.board[i]=0
				if check==who:chosen=i;break
			if chosen>=0:break
		if chosen<0:
			var opts=[]
			for i in [4,0,2,6,8,1,3,5,7]:
				if s.board[i]==0:opts.append(i)
			chosen=opts[0] if s.board[4]==0 else opts[g.rng.randi_range(0,opts.size()-1)]
		s.board[chosen]=2
		result=table_winner(s.board)
	sound("wood")
	if result!=0:
		var answer=["","你赢了。掌柜愿替你引荐。","伙计赢了，笑着又摆了一局。","和棋。两人相视一笑。"][result]
		if result==1 and not "棋逢对手" in s.achievements:s.relation+=1;g.goal("棋逢对手")
		open("三子棋",answer,[["再来一局","board"]],"board_done")
func roll(stake):
	if stake>s.cash:info("不足两文，可选无赌注切磋。");return
	s.dice=[]
	for i in range(4):s.dice.append(g.rng.randi_range(1,6))
	var own=s.dice[0]+s.dice[1]
	var theirs=s.dice[2]+s.dice[3]
	var won=signi(own-theirs)
	if stake!=0 and won!=0:g.pay(won*stake,"比点")
	if won>0 and not "骰盅初胜" in s.achievements:s.relation+=1;g.goal("骰盅初胜")
	var msg="你掷出 %d、%d，对面是 %d、%d。"%s.dice
	msg+=("你赢，老师傅请你上桌。" if won==1 else ("平局，不分输赢。" if won==0 else "这回输了一手。"))
	open("骰盅",msg,[["再掷一次","roll"+str(stake)],["换个玩法","dice"]],"dice")
	sound("wood")
func talk(id):
	var a=n[id]
	face(a,p.pos)
	var line=""
	var choices=[]
	var route="南栈道" if s.switch_route and not s.flood else "白石桥"
	var last="还没见到第一张收据。" if s.deals.is_empty() else "上趟的结果是「"+s.deals.values()[-1].title+"」。"
	match id:
		"inn":
			line="你赔过果摊，后院和楼上都给你留着。" if s.fixed else "喝茶歇脚尽管坐。身后两张桌，一张下棋，一张掷骰。"
			if s.fraud==1:
				line=("你上回肯赔账，我信你一回。去问问小石。" if s.fixed or s.relation>=2 else "我只认得那条红巾。你若有话，可找值夜伙计核实。")
				choices.append(["垫付四文酒钱","pay_fraud"])
				if s.fraud_clue==2:choices.append(["请伙计辨认正脸","clear_fraud"])
				if s.fixed or s.snow_help:choices.append(["以旧日人情作保","sponsor"])
			if not s.inn_ruin.is_empty() and s.scene!=18:
				line="桌凳和碗盏都砸碎了。赔了钱，我叫伙计换一套。"
				choices.append(["赔酒楼桌案  ·  %d 文"%(3*s.inn_ruin.size()),"restore_inn"])
			if s.raid_at>0.:
				line+=" 青衣帮要来寻仇。我出面说和，还能省得动刀。"
				choices.append(["请掌柜说和  ·  "+("凭声望" if s.renown>=2 else "五文"),"inn_peace"])
			choices.append(["打听下一趟镖","tip"])
			choices.append(["歇到"+g.Routes.PHASE[(s.phase+1)%4]+"  ·  查看影响","rest_warn"])
			choices.append(["鱼换饭  ·  恢复气血","meal"])
			choices.append(["换上伙计衣裳" if not p.wear else "换回红巾","coat"])
		"clerk":
			if s.fraud==1:
				if s.fraud_witness=="face":
					line="他抬头时我看清了，右眉一颗痣，跟你完全两样。我愿当面说清。"
					s.fraud_clue=2
					choices.append(["请他当面作证","clear_fraud"])
				elif s.fraud_witness=="voice":
					line="我在帘后听见了，带南埠口音。东渡的船工该知道这号人。"
					s.fraud_clue=1
					choices.append(["记下东渡","mark_ferryman"])
				else:line="那夜我不在店里，听说有人往渡头去了。"
			else:line="掌柜收了账，见过的人才认得你。若想少露面，去西墙边换衣裳。"
			choices.append(["问师傅在哪","mark_master"])
		"master":
			line=("你学会折燕了。去了竹谷，别只盯着剑尖。" if s.mastered else "上墙之后再蹬一次，或者在刀落前准确架住。我看的是这一口气。")
			if s.fraud==1:line+=" 夜里只看衣裳认人，最容易冤枉好人。"
			if s.day_tea!=s.day:choices.append(["敬茶听往事  ·  一文","tea"])
			if not s.mastered:choices.append(["拜师学折燕","learn_trial"])
			choices.append(["请师傅指点一场","spar"])
			choices.append(["听渡工的旧案","old_case"])
		"vendor":
			line="棚子修好，北院门就开。手头紧可以去码头做工抵债。" if s.debt else ("这一带有我照应。上房从摊西的木箱走。" if s.help_owner else "认准青色檐沿。白石桥过不去，南栈道也能走。")
			if s.debt>0:choices.append(["赔清 %d 文"%s.debt,"repair"])
			elif s.renown>=1 and s.honor_tea!=s.day:
				line="街坊都念着你的好。尝个鲜果，明天再来还有。"
				choices.append(["接下街坊的鲜果  ·  恢复三十气血","honor_fruit"])
			elif s.renown<0:line="这街上出了事，街坊都看得见。别再让人受伤。"
			if s.feud>0:line+=" 青衣帮记仇，再来会带硬手。"
			if s.brawl!=1:choices.append(["看看青衣帮的来路","brawl"])
			choices.append(["标记北院","mark_yard"])
		"gang0":
			line="旁人想护摊，得先把欠的钱垫上。你在镖局说得上话，我也给面子。"
			if s.feud>0:line="又是你！上回那笔账还没清。给个台阶，我们就散。"
			choices.append(["拿三文解围","peace"])
			if s.trust>0 or s.school:choices.append(["报上师门或镖局名号","rep_peace"])
			elif s.renown>=2:choices.append(["以江湖声望劝退","rep_peace"])
			if not s.brawl_engaged:choices.append(["我替她接招  ·  应战","defend_stall"])
		"dispatcher":
			if s.trust<0:
				line="镖局认出过你的脸。去追回一趟失银，或替我们补货再说。"
				choices.append(["补八文货损","guild_repair"])
			else:
				line=last+" 下趟走"+route+"。拿到贼人抢先夺的银，交还镖师或送到收货箱都成。"
				choices.append(["问车期","tip"])
				if s.trust>=1 and s.brother!="safe":choices.append(["请镖局调车接应师兄","helper"])
				if s.trust>=1:choices.append(["领镖局腰牌  ·  借马","pass"])
				choices.append(["追问工钱去向","old_case"])
		"contact":
			line="带货进这道门，甩开官差再交银。后门的关节，总得做过一次买卖才好说。"
			if s.back_street:
				line="你拿来的货够分量。到行宫北面，用两短一长的暗号叫门。"
				choices.append(["记下行宫偏门","mark_latch"])
			if s.book and not s.evidence_used:choices.append(["转卖账册消息  ·  十文","sell_info"])
			if s.underworld>0 and s.wages==0:choices.append(["替渡工补发工钱  ·  十二文","wages_pay"])
		"archivist":
			line="要翻案，找出证据，再请谢六签押。疑似持袋的人交回银子，镖局自会澄清。"
			choices.append(["查阅证词与旧案","cases"])
			if s.proof and s.wages==0:choices.append(["交出真账  ·  为渡工讨薪","wages"])
			if s.warrant>0:choices.append(["按案销账  ·  %d 文"%(s.warrant*5),"settle"])
			if s.office>0 or s.proof or s.trust>0:choices.append(["调一名捕快暂守西桥口","order"])
			choices.append(["比对证词","compare"])
		"witness":
			line="账本上的数目我记得。官差追得紧，出了阵我再与你细说。"
			if s.book and not s.proof:choices.append(["比对账册，请谢六签押","proof"])
			if s.proof:line="已经签押。回东岗讨薪，或拿去县牢换人。"
			choices.append(["陪谢六再过一次演武场","field"])
		"gaoler":
			line="出示有签押的账册、镖局保书或叶青的信物，我便开门。牢门铁匙挂在东侧木梁。"
			if s.proof:choices.append(["出示签押账册","legal_cell"])
			if s.trust>0 or s.guild_pass:choices.append(["请镖局作保","legal_cell"])
			if s.token:choices.append(["交出叶青信物","legal_token"])
			if not s.key:choices.append(["看向梁上的铁匙","mark_key"])
		"brother":
			line="那笔银子是渡工的工钱。可找行宫藏卷阁的原账，或者先凑十二文救急。"
			choices.append(["追查行宫原账","mark_book"])
			if s.wages==0:choices.append(["垫付十二文给渡工","wages_pay"])
			elif s.letter:
				line="这是船工们摁的手印？三个月了，终于有人把这张纸送了回来。"
				choices.push_front(["把渡工回执交给陆衡","receipt_end"])
			elif s.ending!="":
				line="过江听见船班密了，心就安了。你想帮镖局押一趟，我跟着。"
				choices=[]
				if s.aid_trip>0:
					line="我已应下第 %d 趟镖，路上照应一下车尾。"%s.aid_trip
					choices.append(["让师兄先回酒楼","joint_cancel"])
				else:choices.append(["约师兄同护下一趟镖","joint"])
			else:
				line="船工领了钱，东渡应该留着一张回执。替我跑一趟吧。"
				choices.push_front(["记下东渡","mark_ferryman"])
		"blade":
			line=("雪里多亏你伸手。信物给你，切磋另算。" if s.snow_help else "要信物，得先让我看看你的剑。若能说明渡钱的下落，免战也可。")
			if s.ring:line="上次只试了手。三式连比，我可不会让招。"
			choices.append(["请出剑  ·  点到为止","duel"])
			choices.append(["高手三式  ·  试锋、回燕、断竹","duel_three"])
			if s.snow_help or s.relation>=2 or s.paper or s.book:choices.append(["以交情或旧案证据相劝","token"])
		"abbot":
			line="栖云寺外可沿石阶登崖。断桥下是深潭，北面三株松能借脚。"
			if s.snow==1:
				line="雪越下越大。地上还有脚印，你去寻人，我可以叫上几位弟子。"
				choices.append(["请山门出手","help_snow"])
			choices.append(["标记落霞崖","mark_pine"])
		"rescuer":
			line="走山道的喝口茶，摔了跌了缓一缓。"
			choices.append(["饮茶疗伤  ·  一文","cure"])
		"ferryman":
			line=("渡工领到钱了，往后多开一班。今日顺风。" if s.wages else "欠薪不清，船也跑不快。风一起，先看帆再落水。")
			if s.wages and not s.letter and s.ending=="":choices.append(["取渡工回执，捎给师兄","receipt"])
			if s.flood:line+=" 水痕刚没过南栈道，白石桥仍通。"
			if s.fraud==1 and s.fraud_clue<2:
				choices.append(["打听红巾客","ask_fake"])
			choices.append(["替船帮摆渡  ·  去西渡交牌","ferry_job"])
			choices.append(["坐船去西渡  ·  "+("一文" if s.boat_rep<1 else "免船钱"),"ferry_west"])
		"porter","doctor":
			line="西渡往北的船上有块渡牌。踏水要在触水前再跳，留意轻功。"
			if s.ford in [1,2]:
				line=("低桥让水淹了。" if s.flood else "南栈道恢复通行了。")+"粮担沉，药包轻。东渡船工等着交收。"
				if s.grain=="sent" and s.packet=="sent":line="药和粮都到了东渡。辛苦你跑这一趟。"
				if s.ford==1 and s.seat=="":
					if s.packet=="bank":choices.append(["让郎中先走","ford_doctor"])
					if s.grain=="bank":choices.append(["让脚夫先走","ford_porter"])
					if s.packet=="bank" and s.grain=="bank" and s.trust>0:choices.append(["借镖车送粮，药随船走","ford_caravan"])
				if s.packet=="bank":choices.append(["替郎中带药","packet"])
				if s.grain=="bank":choices.append(["挑粮担过桥","grain"])
			if s.ferry_pass and s.get("ferry_job",false):choices.append(["交渡牌领工钱","ferry_end"])
			if s.ford!=1:choices.append(["坐船去东渡  ·  "+("一文" if s.boat_rep<1 else "免船钱"),"ferry_east"])
		"fisher":
			line="水高先走白石桥，秋水浅了可从钓台北面过。鱼能抵饭，我也收。"
			if s.fish>0:choices.append(["卖一尾鱼  ·  三文","sell_fish"])
			choices.append(["请渔家包扎  ·  一文","cure"])
		"son":
			line="山草长在竹谷北侧和山道边上。"
			if s.late and s.phase==0:line="郎中绕了路，今日午后才看诊。可去东渡找渔家。"
			else:choices.append(["药膏疗伤  ·  一文","cure"])
			if s.herbs>0:choices.append(["卖一把山草  ·  四文","sell_herb"])
		"smith":
			line="码头存货 %d 批。镖车丢货，进价跟着涨。摊上有货每日能卖，换日来收账。"%s.supply
			if not s.shop:choices.append(["租一间铺面  ·  十五文","shop"])
			else:
				line+=" 你的货 %d 件，待收 %d 文。"%[s.stock,s.earnings]
				choices.append(["进货一件  ·  %d 文"%price(),"restock"])
				if s.earnings>0:choices.append(["收铺面货款","collect"])
			choices.append(["补一日短工  ·  去门外搬箱","mark_work"])
		"student":
			line="会折燕、拿到信物，或护成一趟镖，就能在归燕馆立门。"
			if not s.school and (s.mastered or s.token or s.trust>0):choices.append(["挂牌开馆  ·  十文","school"])
			if s.school:
				line="馆里已有 %d 名弟子。每日可教一人，他们会去镖车边帮忙。"%s.pupils
				if s.student_day!=s.day and s.pupils<3:choices.append(["收徒授艺  ·  在巷内示范蹬墙","teach"])
				if s.pupils>0:choices.append(["请弟子接应师兄","helper"])
		"fake":
			line="别声张，那夜四文确是我欠的。我去找掌柜。"
			choices.append(["让他认账","find_fake"])
		_:
			line="渡工的工钱还有着落吗？"
			choices.append(["打听旧案","old_case"])
	open(a.title,line,choices)
func price():return 2 if s.supply>=3 else 4
func choose(code):
	close()
	if code=="close":return
	if code.begins_with("mark_"):
		g.pin=code.trim_prefix("mark_")
		info("已在舆图标记去处。",1.8)
		return
	if code.begins_with("field") and code.length()>5:
		g.people.start_field(int(code.substr(5)))
		return
	match code:
		"tip":
			var route="南栈道" if s.switch_route and not s.flood else "白石桥"
			var when="等下趟镖铃" if s.bag.status=="done" else ("约 %d 秒后动身"%ceili(-s.cart.t) if s.cart.t<0 else "已出发")
			open("镖局口信","%s，近来走%s。西桥口有辆不该在那儿的空推车。"%[when,route],[["记下镖车","mark_cart"]])
		"old_case":open("压在镖银里的工钱","师兄押的银子里，有三个月渡钱。谢六能辨真账。你可以先救师兄，也可以查行宫的账，或把消息卖给南仓。",[["去藏卷阁","mark_book"],["先去县牢","mark_jail"],["去南仓","mark_store"]])
		"rest_warn":
			if not g.sky.can_rest():info("手上还有牵挂。先安置货物、同伴，摆脱追逐。");return
			var costs=[]
			if s.bag.status!="done":costs.append("镖案会继续，按移动键可起身")
			if s.ford==1:costs.append("末班船离岸")
			if s.snow==1:costs.append("山门救人")
			if s.fire==1:costs.append("错过救船")
			if s.fraud==1:costs.append("冒名客离店")
			open("客房 · "+g.Routes.PHASE[(s.phase+1)%4],"歇脚可以回满气血和内力。"+("、".join(costs)+"。" if costs.size()>0 else "眼下无事。"),[["歇到下一时段","rest"]])
		"rest":g.sky.rest()
		"tea":
			if s.day_tea==s.day:return
			if spend(1,"敬茶"):
				s.day_tea=s.day
				s.relation+=1
				if s.scene==10:g.done("结识魏九  ·  一盏茶的交情")
				open("魏九","当年有个小子在白石桥夺了镖，又说是替人追回来的。目击者记得清清楚楚。你若肯学，我教你檐上借力。",[["拜师","learn_trial"],["再问旧案","old_case"]])
		"learn_trial":
			s.master_trial=true
			s.teach_step=s.stats.kick
			g.pin="training"
			info("师门小试  ·  做一次蹬墙，或精准招架一次。",4.,1)
		"guild_repair":
			if spend(8,"补货"):g.trust(1,"补货")
		"meal":
			if s.fish>0:s.fish-=1;p.hp=100.;info("鱼汤下肚，气血回满。")
			else:info("钓台在白石桥北边，钓一尾鱼再来。");g.pin="fish"
		"coat":g.use.act("coat",s.bag.v)
		"pay_fraud":
			if spend(4,"酒钱"):g.story.end_fraud("代付")
		"clear_fraud":g.story.end_fraud("伙计认脸")
		"sponsor":g.story.end_fraud("旧交作保")
		"find_fake":g.story.end_fraud("当面对质")
		"ask_fake":
			s.fraud_clue=maxi(1,s.fraud_clue)
			g.pin="fake"
			info("船工认出了口音  ·  西渡南边找另一个红巾人。",4.)
		"repair":g.story.repair()
		"restore_inn":
			if s.inn_ruin.is_empty() or s.scene==18:return
			if spend(3*s.inn_ruin.size(),"赔酒楼桌案"):
				s.inn_ruin.clear()
				for incident in s.cases.values():
					if incident.kind=="damage" and incident.victim=="inn" and not incident.known:incident.paid=true
				land.sync(s)
				g.story.reputation(1,"赔了掌柜的桌案")
				sound("wood",n.inn.pos)
		"inn_peace":
			if s.raid_at<=0. or (s.renown<2 and not spend(5,"摆酒说和")):return
			s.raid_at=0.
			s.feud=maxi(0,s.feud-1)
			s.last_raid=s.day
			log_it("说和","沈娘平息两家恩怨")
			g.goal("醉月楼说和")
		"honor_fruit":
			if s.renown<1 or s.debt>0 or s.honor_tea==s.day:return
			if p.hp>=100.:info("气血充盈，等受伤时再来取。");return
			s.honor_tea=s.day
			p.hp=minf(100.,p.hp+30.)
			info("阿杏递来鲜果  ·  气血恢复",2.2,1)
			log_it("街坊","阿杏赠果")
		"brawl":g.people.activate_brawl()
		"defend_stall":g.people.join_brawl()
		"peace","rep_peace":
			if s.brawl!=1 or s.quick_fight:return
			if code=="peace" and not spend(3,"解围"):return
			g.people.close_brawl()
			g.story.market_result(true)
			s.help_owner=true
			if s.scene==8:g.done("不伤一人  ·  解围")
			else:g.goal("果摊解围")
		"helper":
			s.help_cart=true
			n.cartman.active=true
			g.pin="jail"
			info("车夫在县牢北门外等你。",3.,1)
		"pass":s.guild_pass=true;g.goal("受镖局腰牌")
		"sell_info":
			if not s.book or s.evidence_used:return
			s.evidence_used=true
			s.underworld+=1
			s.back_street=true
			g.pay(10,"南仓消息")
			g.trust(-1,"泄露账册")
		"wages","wages_pay":
			if s.wages!=0 or (code=="wages" and not s.proof):return
			if code=="wages_pay" and not spend(12,"垫渡钱"):return
			s.wages=1 if code=="wages" else 2
			s.boat_rep+=2
			if code=="wages":s.office+=1;g.pay(8,"查账酬劳")
			g.goal("三月渡钱  ·  工钱落袋")
			info("渡工复班，北行船提速。",4.,1)
		"receipt":g.story.send_receipt()
		"receipt_end":g.story.close_chapter()
		"joint":
			if s.ending=="" or s.brother!="safe" or s.aid_trip>0:return
			s.aid_trip=s.journey if s.cart.t<0. and s.bag.status=="sealed" else s.journey+1
			g.pin="cart" if s.aid_trip==s.journey else "dispatcher"
			log_it("同行","陆衡应约第 %d 趟"%s.aid_trip)
			info("陆衡  ·  第 %d 趟镖我来守车尾，你去看前头。"%s.aid_trip,4.,1)
		"joint_cancel":
			s.aid_trip=0
			info("陆衡  ·  那我回醉月楼等你。")
		"cases":
			var text="已确认 %d 案，口述 %d 次。"%[s.charges.size(),s.reports.size()]
			for key in s.charges.keys().slice(-3):
				var a=s.cases[key]
				text+=" "+g.law.LABELS.get(a.kind,a.kind)+"，证人"+n[a.origin].title+"。"
			open("东岗卷宗",text,[["比对遗失货物","compare"]])
		"compare":
			var clue="这趟是谁先从车尾夺的银袋？"
			if not s.cart.stolen:clue="本趟尚无失镖证据。你要指认谁？"
			open("案牍 · 比对证词",clue,[["蒙面劫匪","accuse"],["镖师段七","false_case"],["证据不足，先去看车","mark_cart"]])
		"accuse":
			if s.cart.thief_first and not s.get("verified"+str(s.journey),false):
				s["verified"+str(s.journey)]=true
				s.office+=1
				g.pay(3,"核实线索")
				info("比对相符，东岗准你调人守口。")
			elif not s.cart.thief_first:s.office-=1;info("查无实据，东岗降低了对你的信任。")
		"false_case":s.office-=1;g.trust(-1,"误指镖师");info("人证对不上，镖局不满。")
		"order":s.patrol_order=s.time+80.;info("一名巡捕改守西桥口。")
		"settle":
			if spend(s.warrant*5,"销账"):g.law.settle()
		"field":field_menu()
		"proof":g.story.prove()
		"legal_cell":g.story.open_cell(true)
		"legal_token":s.token=false;g.story.open_cell(true)
		"duel":g.story.start_duel()
		"duel_three":g.story.start_duel(false,true)
		"spar":g.story.start_duel(true)
		"token":
			s.token=true
			if s.scene==4:g.done("不战取信")
			else:g.goal("叶青托付信物")
		"help_snow":g.story.end_snow("借援")
		"cure":
			if spend(1,"疗伤"):p.hp=100.
		"ferry_job":
			s.ferry_job=true
			s.ferry_pass=true
			g.pin="porter"
			info("渡牌交给西渡脚夫可领报酬。")
		"ferry_end":
			if not s.get("ferry_job",false) or not s.ferry_pass:return
			s.ferry_job=false;s.ferry_pass=false;s.boat_rep+=1;g.pay(3,"摆渡")
		"ferry_west","ferry_east":
			if not g.calm():info("先甩开追兵、卸下重物。");return
			if s.passage.on:info("等船靠岸再走。");return
			if s.boat_rep<1 and not spend(1,"船钱"):return
			g.cargo.embark(code=="ferry_west")
		"ford_doctor","ford_porter","ford_caravan":g.story.ferry_choice(code.trim_prefix("ford_"))
		"packet":g.story.take_packet()
		"grain":
			if g.loaded() or s.grain!="bank":return
			s.grain="hero"
			p.load="grain"
			g.pin="ferryman"
			info("挑起粮担  ·  向北走高桥或向南走白石桥。")
		"sell_fish":
			if s.fish>0:s.fish-=1;g.pay(3,"鱼获")
		"sell_herb":
			if s.herbs>0:s.herbs-=1;g.pay(4,"山草")
		"shop":
			if spend(15,"租铺"):s.shop=true;s.stock=1;g.goal("临川开铺")
		"restock":
			if s.supply==0:info("码头断货，护送一趟镖再来。")
			elif spend(price(),"进货"):s.stock+=1;s.supply-=1
		"collect":g.pay(s.earnings,"铺面货款");s.earnings=0
		"school":
			if spend(10,"挂牌"):s.school=true;g.goal("归燕馆开门")
		"teach":
			s.teaching=true
			s.teach_step=s.stats.kick
			g.pin="training"
			info("去西巷示范一次蹬墙。",3.,1)
		"dice":dice_menu()
		"roll0","roll2":roll(int(code.right(1)))
		"board":start_board()
