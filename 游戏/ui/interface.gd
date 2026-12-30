extends "res://ui/hud.gd"
const CATEGORIES=[
	["身法山水",[1,2,3,4,5,6]],
	["城中风波",[7,8,9,10,11,12]],
	["天时奇遇",[13,14,15,16,17,0]],
	["江湖交锋",[18,19,20,21,22]]
]
const SETS=[
	["audio","音效","客栈、脚步、镖铃与雨声"],["subs","环境字幕","保留战斗和交付提示"],["nav","目标方位","控制菱标和舆图指引"],
	["hint","动作引导","屏幕下方的场景提示"],["shake","战斗震动","关闭后命中和受击都不震动"],["fov","动态视野","冲刺与出招时改变视野"],
	["sprint","切换冲刺","点按奔跑，再按恢复"],["assist","练习辅助","延长敌方预警、自动翻檐、减伤"],
	["detail","远景细节","灯光、雨丝和远处人物"],["scale","文字大小","切换标准或大号文字"],
	["look","转向灵敏度","低 / 标准 / 灵敏 / 快速"],["invert","反转纵轴","改变鼠标上下方向"],
	["reduce_flash","减弱闪光","减少命中时的亮度变化"],["clean_fx","纯动作","隐藏打击光效，保留人物动作"],
	["trail","个人轨迹","燕行台展示最快一趟的落脚路径"],["contact_audio","受击音","单独控制兵刃接触与受击反馈"]]
var preview={}
var bg_gradient
var selected_area=-1
var current_hover=""
func load_previews():
	bg_gradient=GradientTexture2D.new()
	var gradient=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.,.21,.33,.48,.65,1.])
	gradient.colors=PackedColorArray([alpha(DEEP,.982),alpha(DEEP,.92),alpha(DEEP,.76),alpha(DEEP,.29),alpha(DEEP,.024),alpha(DEEP,.0)])
	bg_gradient.gradient=gradient
	bg_gradient.fill_from=V(0.,0.)
	bg_gradient.fill_to=V(1.,0.)
	bg_gradient.width=512
	bg_gradient.height=2
	for i in range(g.Routes.LIST.size()):
		var path="res://ui/previews/%02d.jpg"%i
		if FileAccess.file_exists(path):
			var raw=FileAccess.get_file_as_bytes(path)
			var img=Image.new()
			if img.load_jpg_from_buffer(raw)==OK:preview[i]=ImageTexture.create_from_image(img)
func _draw():
	if not app:return
	origin=(size-V(W,H))*.5
	draw_set_transform(origin)
	sz=g.config.scale
	cursor=get_local_mouse_position()-origin
	buttons=[]
	match app.page:
		"title":title_page()
		"play":draw_hud()
		"pause":pause_page()
		"trials":trials_page()
		"options":options_page()
		"keys":keys_page()
		"arts","choose":arts_page()
		"help":help_page()
		"dialog":dialog_page()
		"book":book_page()
		"map":map_page()
		"confirm":confirm_page()
		"load":load_page()
		"weather":weather_page()
	if app.status_time>0.:
		var w=width(app.status,19)+59.
		var x=800.-w*.5
		panel(x,37.,w,45.,Color("192633fa"),GOLD,6.)
		txt(app.status,800,67.,19,CREAM,1)
	draw_set_transform(Vector2.ZERO)
func title_page():
	if bg_gradient:draw_texture_rect(bg_gradient,Rect2(-origin,size),false)
	if origin.x>0.:rect(-origin.x,-origin.y,origin.x,H+origin.y*2.,alpha(DEEP,.52))
	var x=95.
	txt("临 川 全 境     /     江 湖 卷   七",x+4,109,18,GOLD)
	txt("江湖无禁",x-7,227,94,PALE,0,true,2)
	seal(x+412,151,"山河")
	rule(x+2,269,432)
	txt("踏瓦过千家，仗剑游八景。",x+2,318,26,CREAM,0,true)
	fit_text(app.keys_in("{attack} 连按六式    ·    满怒按 {rage} 施展绝招"),x+3,356,19,PALE,426)
	var saved=app.record.exists()
	button("continue" if saved else "new","继续江湖" if saved else "自由江湖",x,388,410,61,true,"Enter")
	button("scene:22","落日决剑",x,460,410,50,false,"屋脊交锋    5")
	button("scene:21","醉月楼单挑",x,520,410,50,false,"无怒练习    4")
	button("trials","场景试玩",x,580,410,50,false,"%d / 22    %s"%[app.passed.size(),app.keyname("trials")])
	button("help","身法与操作",x,640,410,50,false,app.keyname("help"))
	button("options","设置",x,700,199,50)
	button("quit","退出",x+211,700,199,50)
	if saved:button("load","读档与新游历",x,760,410,49)
	else:txt(app.keys_in("{rage}   直入街斗      /      本机独立存档"),x+4,790,17,MUTE)
	txt(g.BUILD,x+4,852,15,MUTE)
	panel(958,80,562,744,Color("0d1923e9"),alpha(GOLD,.52),10.)
	txt("江湖三战",993,144,38,PALE,0,true)
	txt("数字键选场    /    自选主修",1480,141,17,CREAM,2)
	rule(994,166,485)
	for j in range(3):
		var y0=190+j*183.
		var hot=item("scene:"+str(18+j),R(988,y0,500,162))
		panel(988,y0,500,162,Color("364754") if hot else Color("1a2935"),CREAM if hot else alpha(GOLD,.38),5.)
		if 18+j in preview:draw_texture_rect_region(preview[18+j],R(991,y0+3,259,156),R(16,0,448,270))
		panel(1002,y0+13,36,36,Color("9b3427"),CREAM,4.)
		txt(str(j+1),1020,y0+39,23,PALE,1,true)
		txt(g.Routes.LIST[18+j][0],1271,y0+52,30,CREAM if hot else PALE,0,true)
		txt(["十二刀客封楼","飞檐截下夜行人","护送谢六突围"][j],1272,y0+90,18,PALE)
		txt(["挑飞追斩","凌空交锋","掌震千军"][j],1272,y0+132,18,GOLD)
		if app.passed.has(18+j):diamond(V(1462,y0+28),6.,JADE)
	fit_text(app.keys_in("选派时按 F 满怒开局    /    {arts} 看招谱    /    {retry} 重试"),1238,785,18,PALE,485,1)
const DRILL_TEXT=[
	"读他的肩，等刀到再招架。输赢都可以立刻再来。",
	"点按试探，命中后再向前追击。试试故意停手。",
	"等刀背挡住第一击，再侧移出手，或后前攻破架。",
	"挥空会露出空当。等对手迈进来再还击。",
	"对面会迎刃反制。停手看清他何时抢到先机。",
	"盾手封路，枪兵拦截。先换位，别站在枪尖前。",
	"后前攻破架，后后攻挑起。对比盾内和盾外。",
	"诱他刺空，侧身避开。前前攻抢在收枪前切入。"]
const I_TACTICS=[
	["剑","流光","横斩起势，腾空洒下剑雨。","凌波微步   /   空中方向 + {evade}","连出九剑，交错剑气斩向前方。"],
	["掌","破阵","蓄劲破盾，长驱直入。","梯云纵   /   空中再按 {jump}","双掌催动龙形气劲，冲开盾阵。"],
	["腿","逐风","侧身旋扫，追空劈落。","水上漂   /   冲刺连续踏水","旋踢卷起近敌，凌空劈落。"]]
func arts_page():
	page_bg()
	var choosing=app.page=="choose"
	var scene=app.pending_scene if choosing else g.s.scene
	var school=app.choose_school if choosing else app.sub
	var data=I_TACTICS[school]
	var study=not choosing and g.at_school()
	var names=IForms.NAMES[school]
	var tint=I_HUES[school]
	var desc="现修  "+g.H_NAMES[g.p.school_h]+"      /      "+("此处可改修" if study else "只读招谱")
	if choosing:
		desc="本场只用一套武学。方向键选派，回车开战。" if scene>0 else "此后可在醉月楼或归燕武馆改修。"
		if scene==22:desc="屋顶已锁定白衣刀客。击落他后追过白石桥，别让他逃脱。"
	header("选择主修" if choosing else "武学招谱",g.Routes.LIST[scene][1],desc)
	for i in range(3):
		var x=88.+i*483
		var a=I_TACTICS[i]
		var hot=item("browse:"+str(i),R(x,193,458,141))
		var on=i==school
		panel(x,193,458,141,Color("2a3e4a") if on else Color("172632"),I_HUES[i] if on or hot else LINE,9.)
		if on:rect(x,207,4,113,tint)
		txt("0"+str(i+1)+"    /    "+a[1],x+25,224,17,I_HUES[i] if on else MUTE)
		txt(g.H_NAMES[i],x+23,272,35,CREAM if on else PALE,0,true)
		txt(a[2],x+25,310,18,PALE)
		txt(a[0],x+373,295,93,alpha(I_HUES[i],.26 if on else .1),1,true)
		if on:diamond(V(x+427,220),6,tint)
	panel(88,354,768,364,alpha(BLACK,.83),LINE,8.)
	txt("连 环 六 式",118,396,25,CREAM,0,true)
	fit_text(app.keys_in("连续点按 {attack}     ·     第三式挑起，继续追击"),825,395,18,PALE,490,2)
	for j in range(IForms.SERIES.size()):
		var x=169.+j*119
		if j<5:
			stroke(V(x+6,423),V(x+113,423),alpha(tint,.47),1.8)
			stroke(V(x+113,423),V(x+104,418),tint,1.8)
		diamond(V(x,423),6.,tint if j>=3 else GOLD)
		txt(names[IForms.SERIES[j]],x,458,20,tint if j>=3 else CREAM,1,true)
	rule(118,479,708)
	var labels=["前攻","后攻","左 / 右攻","前前攻","后前攻","后后攻","空中攻","空中后攻","精防接攻","蓄力 0.3 秒"]
	for j in range(labels.size()):
		var x=119.+floorf(j/5.)*363
		var y=519.+(j%5)*42.
		txt(labels[j],x,y,18,MUTE)
		txt(names[j+2],x+170,y,21,PALE,0,true)
	panel(877,354,633,364,alpha(BLACK,.83),LINE,8.)
	txt("变 招",903,396,25,CREAM,0,true)
	fit_text(app.keys_in(data[3]),1480,395,18,tint,425,2)
	txt("地面",1149,433,18,MUTE)
	txt("空中",1325,433,18,MUTE)
	for j in range(2):
		var y=464.+j*43.
		var secondary="{interact} / {pull}" if scene in [18,19,20,21,22] else "{interact}"
		var hotkey=app.keys_in("{point}" if j==0 else secondary)
		fit_text(hotkey,905,y+6,20,tint,124)
		txt("%d 秒"%(2+j),1110,y+6,17,MUTE,2)
		txt(names[17+j],1149,y+6,21,PALE,0,true)
		txt(names[19+j],1325,y+6,21,PALE,0,true)
	rule(905,537,575)
	if scene==21:
		var drill=app.choose_drill if choosing else g.s.drill
		txt("试 招    /    "+g.DRILLS[drill],903,580,22,CREAM,0,true)
		fit_text(DRILL_TEXT[drill],904,618,18,PALE,568)
		if choosing:button("drill:"+str(drill+1),"切换对手动作",904,643,571,50,false,"D    %d / 8"%(drill+1))
		else:txt(app.keys_in("不积怒    /    {angle} 切换练习机位"),905,677,19,tint)
	else:
		var w=ability_key("rage",905,575,GOLD)
		txt(names[13],923+w,584,26,CREAM,0,true)
		txt("100 怒一次    /    最多两次",1480,582,18,GOLD,2)
		txt(data[4],905,628,20,PALE)
		fit_text(app.keys_in("跑动、腾空、连招中都能按 {rage} 一键施展。"),905,673,19,tint,569)
	if choosing:
		if scene in [18,19,20,22]:
			var msg="满怒演练   /   100 怒" if app.choose_full else ("正常开局   /   %d 怒"%{18:0,19:30,20:60,22:70}[scene])
			button("full_anger",msg,88,747,479,61,app.choose_full,"F   切换")
		else:txt("单挑与拆招训练不积怒，专练攻防。" if scene==21 else g.Routes.LIST[scene][0],91,786,21,PALE)
		button("enter","开战" if scene>0 else "启程",1050,747,460,61,true,"Enter")
	elif study and school!=g.p.school_h:
		button("commit","改修"+g.H_NAMES[school],1050,747,460,61,true)
	else:button("back","返回",1050,747,460,61,false,"Esc")
	var hint="{interact} 优先交互，有提示时用 {pull} 出招" if scene in [18,19,20,21,22] else "{interact} 优先交互"
	tip_bar(app.keys_in("1 / 2 / 3  选派     {lock} 锁定     {guard} 精防     {evade} 闪避     "+hint))

func trials_page():
	page_bg()
	header("场景试玩","临 川    /    试 招","已达成 %d / 22    ·    试玩单独保存，保留自由江湖。"%app.passed.size())
	var section=app.sub
	for i in range(CATEGORIES.size()):
		var x=88+i*233.
		var hot=item("category:"+str(i),R(x,191,221,46))
		var on=section==i
		if on or hot:panel(x,191,221,46,Color("2c3d48"),GOLD if on else LINE,4.)
		txt(CATEGORIES[i][0],x+110,222,21,CREAM if on else PALE,1)
	txt("←  →    换页     /     "+str(section+1)+"   共 4 页",1508,220,17,MUTE,2)
	var entries=CATEGORIES[section][1]
	for idx in range(entries.size()):
		var i=entries[idx]
		var a=g.Routes.LIST[i]
		var x=88.+(idx%3)*481.
		var y=263.+floorf(idx/3.)*272.
		var hot=item("scene:"+str(i),R(x,y,459,252))
		var fill=Color("314653") if hot else Color("202f3b")
		panel(x,y,459,252,fill,GOLD if hot else LINE,7.)
		if i in preview:
			draw_texture_rect_region(preview[i],R(x+2,y+2,455,154),R(0,39,480,162))
		else:
			rect(x+2,y+2,455,154,Color("364852"))
			txt(a[0],x+220,y+90,35,PALE,1,true)
		rect(x+2,y+2,68,39,alpha(DEEP,.87))
		txt("%02d"%i,x+36,y+29,21,CREAM,1)
		if app.passed.has(i):
			panel(x+350,y+11,94,32,Color("122933ee"),JADE,5.)
			txt("已达成",x+397,y+33,16,JADE,1)
		txt(a[0],x+19,y+195,25,CREAM if hot else PALE,0,true)
		txt(a[1],x+19,y+231,17,MUTE)
		if hot:txt("进入  →",x+429,y+217,18,GOLD,2)
	tip_bar("直接选择一处起点。试玩中按 "+app.keyname("retry")+" 可重来，按 "+app.keyname("trials")+" 随时换场。")
func pause_page():
	dim(.58)
	panel(49,46,534,803,alpha(DEEP,.957),alpha(GOLD,.6),13.)
	txt("暂停",91,125,52,PALE,0,true)
	tag(255,96,"第 %d 日  ·  %s"%( [g.s.day,g.sky.clock_string()] ))
	txt(g.Routes.LIST[g.s.scene][0]+"    /    "+g.land.district(g.p.pos),93,174,22,CREAM)
	rule(91,202,442)
	button("back","继续游玩",90,229,450,58,true,"Esc")
	button("trials","场景试玩",90,301,450,53,false,app.keyname("trials"))
	button("map","舆图",90,368,215,53,false,app.keyname("map"))
	button("book","江湖簿",325,368,215,53,false,app.keyname("book"))
	button("save","保存",90,434,215,53,false,app.keyname("save"))
	button("load","读取进度",325,434,215,53,false,app.keyname("load"))
	button("help","操作",90,500,215,53,false,app.keyname("help"))
	button("options","设置",325,500,215,53)
	if g.s.scene>0:
		button("retry","重试本场",90,566,215,53,false,app.keyname("retry"))
		button("weather","天候试验",325,566,215,53)
	else:button("weather","天候与时辰",90,566,450,53,false,"查看预报")
	button("title","返回标题",90,632,215,53)
	button("quit","保存并退出",325,632,215,53)
	button("arts","武学招谱",90,701,450,48,false,app.keyname("arts"))
	txt("暂停期间，镖车、追兵和天气都停在原处。",92,786,18,MUTE)
	txt("自由江湖与试玩分别存档。",92,819,17,FOG)
func options_page():
	page_bg()
	header("游玩设置","选 项    /    体 验","点击切换，修改自动保存在本机。")
	for i in range(SETS.size()):
		var a=SETS[i]
		var val=g.config[a[0]]
		var x=88.+(i%2)*728.
		var y=185.+floorf(i/2.)*68.
		var hot=item("opt:"+a[0],R(x,y,696,63))
		panel(x,y,696,63,BLUE if hot else alpha(BLUE,.48),GOLD if hot else LINE,6.)
		txt(a[1],x+23,y+28,21,PALE)
		txt(a[2],x+23,y+51,16,MUTE)
		var value="开启" if val else "关闭"
		if a[0]=="scale":value="标准" if val==1. else "大号"
		if a[0]=="look":value="× %.2f"%val
		txt(value,x+662,y+46,20,JADE if val else FOG,2)
	button("keys","按键映射",88,743,341,57,true)
	button("full","切换全屏",448,743,299,57,false,app.keyname("full"))
	button("export","导出本地测试记录",766,743,378,57)
	button("defaults","恢复默认设置",1165,743,347,57)
	tip_bar("练习辅助仅改变招架预警、翻檐和受伤数值。天气、视线与证据规则保持一致。")
func keys_page():
	page_bg()
	header("按键映射","选 项    /    键 鼠","选中动作，再按新键。已有占用时交换两个动作。")
	var pitch=minf(57.,floorf(576./ceilf(app.keys.KEYS.size()/3.)))
	var i=0
	for key in app.keys.KEYS:
		var x=88+(i%3)*481
		var y=194+int(i/3.)*pitch
		var hover=item("bind:"+key,R(x,y,461,pitch-6))
		var binding=app.binding==key
		panel(x,y,461,pitch-6,BLUE if hover else alpha(BLUE,.41),GOLD if hover or binding else LINE,4.)
		txt(app.keys.KEYS[key][1],x+19,y+pitch*.5+4,18,PALE)
		txt("按下新键" if binding else app.keyname(key),x+439,y+pitch*.5+4,19,CREAM if not binding else JADE,2)
		i+=1
	button("default_keys","恢复默认按键",1171,778,341,54)
	tip_bar("Esc 用于暂停、返回和取消改键。菜单也支持鼠标、方向键与回车。")
func help_page():
	page_bg()
	header("身法与操作","行 走 江 湖    /    手 记","当前按键  ·  方向键可微调视角")
	var data=[
		["身法",["{f}{left}{b}{right} 移动，鼠标转向，{backview} 回望","{run} 冲刺 + {jump}，正对直上，斜贴横跑","梯云纵再跳，凌波微步空中变向","空中 {attack} 追击，后 + {attack} 下劈","临水按 {jump} 点水，腿法冲刺可连踏七次","交战中 {evade} 闪避，平时静止潜行"]],
		["交手",["{attack} 连按六式，长按 0.3 秒蓄力","方向加 {attack} 变招，{arts} 查看招谱","{lock} 锁定，红环将满按 {guard} 接刀反击","{point} 或 {interact} 放技能，腾空变为空中招","江湖三战中也可用 {pull} 放第二招","命中、闪避、招架和破架都能攒怒"]],
		["江湖",["{interact} 交谈或取物。车尾长按 1.2 秒解绳","{toss} 轻放，按住瞄准抛袋，{guard} 取消","提袋禁跑墙，背人时按 {point} 止血","{listen} 听声辨位。对准吊梯按 {pull} 掷石","镖师追银，捕快追人。断开视线后绕路","{map} 舆图   ·   {book} 江湖簿   ·   {trials} 换场"]]]
	for i in range(3):
		var x=88+i*482
		panel(x,195,458,352,alpha(BLUE,.65),LINE,9.)
		txt("0"+str(i+1),x+27,244,18,GOLD)
		txt(data[i][0],x+66,245,30,PALE,0,true)
		rule(x+28,266,398)
		for j in range(data[i][1].size()):
			var line=app.keys_in(data[i][1][j])
			fit_text(line,x+28,306+j*42,18*sz,PALE,406)
	panel(88,569,1422,148,Color("321f21"),Color("b47254"),10.)
	seal(113,612,"怒气")
	txt("攒 怒",174,612,20,CREAM)
	txt("绝 招",174,654,20,CREAM)
	txt("试 招",174,693,20,CREAM)
	fit_text(app.keys_in("每积满 100 怒可放一次绝招，最多存到 200。脱战保留怒气，{point} 和 {interact} 技能不耗怒。"),274,612,19*sz,PALE,1197)
	fit_text(app.keys_in("按 {rage} 一键施展。跑动、跳起、连招中都能放，整套绝招自动完成。"),274,654,19*sz,CREAM,1197)
	fit_text(app.keys_in("江湖三战选派时按 F 满怒开局。醉月楼单挑不积怒，按 {angle} 切换练功视角。"),274,693,18*sz,PALE,1197)
	button("keys","自定义按键",88,741,342,59,true)
	button("trials","选择试玩场景",448,741,365,59)
	tip_bar(app.keys_in("{save} 保存    ·    {load} 读档    ·    {retry} 试玩重试    ·    {toggle} 收起界面    ·    Esc 暂停"))
func dialog_page():
	if g.dialog.is_empty():return
	var d=g.dialog
	dim(.42)
	var is_board=d.kind in ["board","board_done"]
	var choices=d.actions
	var ht=maxf(357.,252.+choices.size()*60.)
	if is_board:ht=641.
	if d.kind=="dice":ht=474.
	var y=H*.5-ht*.5
	var x=371.
	var w=858.
	panel(x,y,w,ht,alpha(DEEP,.976),alpha(GOLD,.84),14.)
	txt(d.title,x+46,y+66,34,CREAM,0,true)
	txt("%d 文"%g.s.cash,x+w-46,y+62,20,PALE,2)
	rule(x+46,y+92,w-92)
	wrapped(d.body,x+46,y+135,21*sz,PALE,w-94,1.47)
	var start=y+194.
	if is_board:
		start=y+495.
		for i in range(9):
			var cx=V(702+(i%3)*98.,y+238+floorf(i/3.)*98.)
			var player=g.s.board[i]
			var hot=item("cell:"+str(i),Rect2(cx-V(45,45),V(90,90)),player==0 and d.kind=="board")
			panel(cx.x-45,cx.y-45,90,90,Color("c4ad82") if hot else PAPER,Color("c4ae8a"),3.)
			if player!=0:
				circle(cx,29.,RED if player==1 else BLUE)
				circle(cx,24.,CREAM,1.)
				txt("侠" if player==1 else "隐",cx.x,cx.y+9,26,PALE,1,true)
			else:txt(str(i+1),cx.x,cx.y+6,16,Color("ad9379"),1)
	if d.kind=="dice":
		for i in range(4):
			var xx=x+146.+i*154.
			panel(xx,y+194,84,84,PAPER,GOLD,8.)
			var data=[[],[[1,1]],[[0,0],[2,2]],[[0,0],[1,1],[2,2]],[[0,0],[0,2],[2,0],[2,2]],[[0,0],[0,2],[1,1],[2,0],[2,2]],[[0,0],[0,1],[0,2],[2,0],[2,1],[2,2]]]
			for pt in data[g.s.dice[i]]:circle(V(xx+20+pt[0]*22,y+214+pt[1]*22),6.7,RED if i<2 else BLUE)
		start=y+300.
	for i in range(choices.size()):
		button("answer:"+choices[i][1],choices[i][0],x+47,start+i*59,w-94,50,false,str(i+1))
	button("back","离开",x+w-218,y+ht-61.,170,43.,false,"Esc")
# The city is enlarged between the two gates. Water, walls, markers and player
# always use the same monotonic projection. Distances use unsqueezed metres.
func atlas_xy(x:float,n:float)->Vector2:
	var px=240.+x*2.1
	var py=617.-n*1.75
	if x<0.:px=remap(x,g.land.WEST,0.,103.,240.)
	elif x>160.:px=remap(x,160.,g.land.EAST,576.,714.)
	if n<0.:py=remap(n,g.land.SOUTH,0.,746.,617.)
	elif n>172.:py=remap(n,172.,g.land.NORTH,316.,209.)
	return Vector2(px,py)
func atlas_station(j:int)->Vector2:
	var a=guide.SPOTS[j]
	var pt=atlas_xy(a[2],a[3])
	# Separate the two pairs of adjacent buildings to leave a full click target.
	match a[1]:
		"bridge":pt+=V(7,-1)
		"fruit":pt+=V(-2,1)
		"yard":pt+=V(-6,1)
		"fish":pt+=V(6,-4)
		"bridge_roof":pt+=V(1,1)
	return pt
func atlas_land():
	panel(87,191,644,621,Color("e5d7b8"),GOLD,7.)
	border(96,200,626,603,Color("b99e72"))
	var brown=Color("9c835a")
	var soft=Color("77816e")
	# Ink ridgelines, in the high ranges on the northern and lateral edges.
	for a in [[118.,288.,6,25.],[121.,357.,4,29.],[248.,254.,7,30.],[412.,260.,3,25.],[570.,270.,4,27.],[602.,384.,4,31.],[605.,626.,4,23.],[107.,622.,4,23.]]:
		for i in range(a[2]):
			var q=V(a[0]+i*22.,a[1]+sin(i*8.)*11.)
			var h=a[3]*(1.+.32*cos(i*11.+2.))
			var peak=q+V(11.,-h)
			poly([q-V(3,0),peak,q+V(28.,0)],alpha(soft,.19))
			poly([q-V(3,0),peak,q+V(13.,0)],alpha(soft,.21))
			stroke(peak,q+V(24.,-4.),alpha(soft,.52))
	for road in [[-214.,40.,269.,40.],[26.,-108.,26.,260.],[150.,-85.,150.,357.],[0.,126.,369.,126.]]:
		var start=atlas_xy(road[0],road[1])
		var end=atlas_xy(road[2],road[3])
		stroke(start,end,alpha(brown,.26),5.5)
		stroke(start,end,Color("f8e8c8"),3.5)
	for a in g.land.RECTS:
		var pt=atlas_xy(a.position.x,a.end.y)
		var extent=atlas_xy(a.end.x,a.position.y)-pt
		rect(pt.x,pt.y,extent.x+.4,extent.y+.5,Color("7fa5a0"))
	for b in g.land.blocks:
		if not b.on or b.kind in ["roof","post","hidden"] or b.w<.5 and b.d<.5:continue
		var pt=atlas_xy(b.x1,-b.z1)
		var extent=atlas_xy(b.x2,-b.z2)-pt
		var color=Color("a49173") if b.kind in ["house","gate","parapet","wall"] else Color("b9a67f")
		if b.kind=="wood":color=Color("dab476")
		rect(pt.x,pt.y,maxf(.85,extent.x),maxf(.85,extent.y),color)
	var compass_center=V(685.,253.)
	txt("北",685.,229.,17,INK,1,true)
	circle(compass_center,16.,alpha(brown,.77),1.1)
	poly([compass_center+V(0.,-20.),compass_center+V(-7.,7.),compass_center,compass_center+V(7.,7.)],Color("a43c2d"))
	poly([compass_center+V(-6.,7.),compass_center+V(0.,2.),compass_center+V(6.,7.),compass_center+V(0.,17.)],BLUE)
func map_page():
	page_bg()
	var p=g.p
	var entries=guide.SPOTS
	var index=clampi(app.sub,0,entries.size()-1)
	var sights=g.s.get("sights",[])
	header("临川舆图","驿 行    /    地 标","方向键或点选驿站。脱战、卸下负重后，可搭车前往。")
	atlas_land()
	var player=atlas_xy(p.pos.x,-p.pos.z)
	var mouse_over=-1
	# Preserve the input order used by main.gd: back, all map hits, two-column list, actions.
	for j in range(entries.size()):
		var pt=atlas_station(j)
		var area=Rect2(pt-V(11,11),V(22,22))
		if j>=24:
			var w=width(entries[j][0],16,true)+12.
			area=area.merge(R(clampf(pt.x,145.,678.)-w*.5,pt.y+15.,w,24.))
		if item("spot:"+str(j),area):mouse_over=j
	for j in range(entries.size()):
		var x=759.+(j%2)*383.
		var y=191.+floorf(j/2.)*30.5 if j<24 else 596.+floorf((j-24)/2.)*31.
		var a=entries[j]
		var seen=a[1] in sights
		if item("spot:"+str(j),R(x,y,369.,30.)):mouse_over=j
		if j==index or mouse_over==j:panel(x,y,369.,30.,Color("304957"),GOLD if j==index else LINE,4.)
		elif j%4 in [0,1]:rect(x,y,369.,30.,alpha(PALE,.035))
		txt("%02d"%(j+1),x+12,y+21,15,GOLD if not seen else JADE)
		txt(a[0],x+52,y+22,18,CREAM if j==index else PALE)
		if seen:txt("已至",x+250,y+21,14,JADE,2)
		var metres=roundi(Vector2(p.pos.x,-p.pos.z).distance_to(V(a[2],a[3])))
		txt("%d 米"%metres,x+355,y+21,16,MUTE,2)
	for j in range(entries.size()):
		var q=atlas_station(j)
		var a=entries[j]
		var seen=a[1] in sights
		var focus=j==index or mouse_over==j
		var tint=Color("ad3729") if focus else (Color("28605c") if seen else BLUE)
		if j>=24:
			var x=clampf(q.x,145.,678.)
			var y=q.y+18.
			var w=width(a[0],16,true)+12.
			panel(x-w*.5,y-3.,w,24.,tint if focus else Color("f1e4c8f0"),tint,3.)
			txt(a[0],x,y+15.,16,PALE if focus else tint,1,true)
		if j==index:circle(q,14.,Color("a03c28"),1.8)
		circle(q,11.7 if focus else 10.8,Color("faf0d6"))
		circle(q,10.7 if focus else 9.6,tint)
		txt(str(j+1),q.x,q.y+4.3,13 if focus else 12,PALE,1)
	# An arrowhead on a ring indicates the player's bearing without covering a station number.
	var front=V(sin(p.yaw),-cos(p.yaw))
	var side=V(-front.y,front.x)
	circle(player,15.8,Color("14524c"),1.9)
	var point=player+front*15.8
	poly([point+front*8.,point+side*5.,point-side*5.],Color("14524c"))
	circle(point,2.8,JADE)
	rect(97,757,624,45,Color("283e42"))
	circle(V(122,779),10.6,Color("ad3729"))
	txt(str(index+1),122,783,13,PALE,1)
	txt(entries[index][0],145,786,20,CREAM,0,true)
	circle(V(488,779),8.,JADE,1.6)
	poly([V(488,765),V(483,773),V(493,773)],JADE)
	txt("所在",503,785,16,PALE)
	txt("城内放大绘制",700,785,16,PALE,2)
	txt("八景寻踪",769,585,20,CREAM,0,true)
	txt("%d  /  8"%sights.size(),873,584,17,GOLD)
	for i in range(8):diamond(V(949+i*17,578),4.5,JADE if i<sights.size() else TRANSPARENT,JADE if i<sights.size() else FOG,1.)
	stroke(V(1092,578),V(1505,578),alpha(GOLD,.45))
	rule(762,735,743)
	button("pin","标记"+entries[index][0],759,750,369,59)
	button("travel","搭车前往",1142,750,369,59,true,"Enter")
	tip_bar("驿行保留当前任务和江湖因果。第 23 站燕行台，可计时挑战三连檐。")
func book_page():
	page_bg()
	if app.sub==2:
		docket_page()
		return
	if app.sub==1:
		rumor_page()
		return
	header("江湖簿","行 囊    /    旧 账","第 %d 日   ·   %s   ·   %s   ·   %s"%[g.s.day,g.sky.clock_string(),g.Routes.PHASE[g.s.phase],g.Routes.WEATHER[g.s.climate]])
	button("sheet","江湖风闻",1060,72,267,57,true,"→")
	var s=g.s
	panel(87,203,642,585,alpha(BLUE,.55),LINE)
	txt("身上与人情",115,257,29,CREAM,0,true)
	var facts=[["盘缠",str(s.cash)+" 文"],["镖局信任","%+d"%s.trust],["果摊债",str(s.debt)+" 文"],["官府旧案","%d 件"%s.charges.size()],
		["人情",str(s.relation)],["渡工声望",str(s.boat_rep)],["渔获 / 山草","%d / %d"%[s.fish,s.herbs]],["武馆弟子",str(s.pupils)],
		["铺面待收",str(s.earnings)+" 文"],["镖路","南栈道" if s.switch_route and not s.flood else "白石桥"],
		["江湖声望","%+d"%s.get("renown",0)],["青衣帮积怨","%d / 3"%s.get("feud",0)]]
	for i in range(facts.size()):
		var x=115+(i%2)*312
		var y=302+floorf(i/2.)*39
		txt(facts[i][0],x,y,18,MUTE)
		txt(facts[i][1],x+264,y,19,PALE,2)
	rule(116,532,578)
	txt("随身物",115,577,23,CREAM)
	var items=[]
	for a in [["book","账册"],["proof","谢六签押"],["key","铁匙"],["token","叶青信物"],["medicine","药包"],["guild_pass","腰牌"],["ferry_pass","渡牌"],["letter","渡工回执"],["mastered","折燕"],["shop","铺契"]]:
		if s[a[0]]:items.append(a[1])
	wrapped("  ·  ".join(items) if items.size() else "一剑，一条红巾。",116,617,18,PALE,570)
	txt("已留名  %d"%s.achievements.size(),116,696,21,CREAM)
	if s.run_best>0:txt("燕行台  ·  "+g.course.best_label(),685,696,17,JADE,2)
	wrapped("  /  ".join(s.achievements.slice(-3)) if s.achievements.size() else "侠名从行动中来。",116,736,17,MUTE,574,1.36)
	txt("近事",778,247,30,CREAM,0,true)
	var entries=g.journal
	var count=mini(11,entries.size())
	for j in range(count):
		var e=entries[entries.size()-1-j]
		var y=302.+44.*j
		txt("%02d:%02d"%[floori(e[0]/3600.),floori(e[0]/60.)%60],781,y,16,FOG)
		txt(e[1],875,y,18,GOLD)
		txt(e[2],991,y,17,PALE,0,false,0,505.)
	tip_bar("方向键 ← → 翻页。查看风闻或镖案收据，去东岗能查案、调人和销账。")
func rumor_page():
	header("江湖风闻","行 囊    /    去 处","点击跟随一条线索，再点一次取消。")
	button("sheet","镖案与收据",1060,72,267,57,false,"→")
	var entries=guide.threads()
	for i in range(entries.size()):
		var a=entries[i]
		var x=88+(i%2)*726.
		var y=195+floorf(i/2.)*146.
		var hot=item("track:"+a[0],R(x,y,698.,131.))
		var active=g.s.lead==a[0]
		var ink=Color("304a51") if active else (Color("304557") if hot else Color("1f303e"))
		panel(x,y,698,131,ink,GOLD if hot else (JADE if active else LINE),8.)
		diamond(V(x+27,y+37),9.,GOLD if active else BLACK,CREAM,1.65)
		txt(a[1],x+51,y+47,25,CREAM,0,true)
		tag(x+258,y+20,a[4],JADE if active else GOLD)
		txt("追踪中  ✓" if active else ("追踪  →" if hot else "追踪"),x+667,y+45,18,JADE if active else (CREAM if hot else MUTE),2)
		wrapped(a[2],x+26,y+87,18*sz,PALE,646,1.39)
	if g.pin!="" or g.s.lead!="":button("unpin","清除全部标记",1225,787,281,43)
	tip_bar("可随时改道。追踪只会标出方位，不会替你接差事或更改人情。")
func confirm_page():
	dim(.74)
	panel(387,257,826,385,alpha(DEEP,.98),GOLD)
	txt(app.confirm_title,432,333,36,CREAM,0,true)
	rule(432,362,730)
	wrapped(app.confirm_body,432,420,23,PALE,726)
	button("yes","确认",431,525,352,65,true)
	button("back","返回",810,525,354,65)
func load_page():
	page_bg()
	header("江湖进度","存 档    /    本 机","自由江湖与试玩分开记录，每份进度保留上一次备份。")
	for i in range(2):
		var x=89+i*721
		panel(x,216,697,395,alpha(BLUE,.62),LINE)
		txt("自由江湖" if i==0 else "场景试玩",x+34,284,35,CREAM,0,true)
		var meta=app.slots[i] if app.slots.size()>i else {}
		txt(meta.get("scene","尚无进度"),x+35,353,24,PALE)
		txt(meta.get("date",""),x+35,401,18,MUTE)
		txt(meta.get("info",""),x+35,439,18,MUTE)
		button("loadslot:"+str(i),"继续",x+34,500,279,61,true,"",not meta.is_empty())
		button("backup:"+str(i),"读上次备份",x+333,500,296,61,false,"",FileAccess.file_exists(app.record.folder+app.record.SLOTS[i]+".backup"))
	button("new","新开一局自由江湖",90,694,420,65)
	tip_bar("在试玩中重试会回到原始起点，不会覆盖自由江湖。")
func weather_page():
	page_bg()
	var s=g.s
	header("天候与时辰","临 川    /    天 象","当前 %s · %s   %s"%[g.Routes.SEASON[s.season],g.Routes.WEATHER[s.climate],g.sky.clock_string()])
	txt("瓦面湿度 %d%%    ·    %s    ·    %s"%[roundi(s.wet*100.),"湿滑" if s.slip else "抓地良好","低桥封闭" if s.flood else ("浅滩露出" if s.lowwater else "两岸畅通")],92,252,27,PALE)
	txt("预计 %d 秒后转%s。雨中露天听距缩短，檐下不变。"%[maxi(0,ceili(s.change-s.time)),g.Routes.WEATHER[s.next_climate]],92,309,22,MUTE)
	if s.scene==0:
		var river="明晨水位还看今夜雨量。每天清晨六点换日。"
		if s.next_day_flood:river="水痕已过线。明晨南栈道封闭，去白石桥或渡口过河。"
		elif s.lowwater:river="钓台北面露出浅滩，可以步行过河。雨水过线后，次日会淹没。"
		elif s.flood:river="若水痕不再过线，明晨南栈道恢复通行。"
		txt(river,92,364,22,GOLD)
		txt("自由江湖按时辰变天。可在客栈歇脚，或从场景试玩直接进入一场雨。",91,454,24,PALE)
		button("scene:13","试玩骤雨湿瓦",91,544,355,60,true)
	else:
		txt("仅影响本次试玩。已完成的指认和留下的痕迹会保留。",92,398,21,GOLD)
		for i in range(7):button("weather:"+str(i),g.Routes.WEATHER[i],93+i*203,453,183,62,i==s.climate)
		for i in range(4):button("phase:"+str(i),g.Routes.PHASE[i],93+i*355,546,330,62,i==s.phase)
		button("flood","切换丰枯水位",93,647,395,61)
	tip_bar("雨停后瓦面仍要晾干。白石桥始终保留一条步行通路。")
func action_at(pos):
	var pt=pos-origin
	for i in range(buttons.size()-1,-1,-1):
		if buttons[i][1].has_point(pt):return buttons[i][0]
	return ""
func chosen():
	if buttons.is_empty():return ""
	return buttons[clampi(app.selection,0,buttons.size()-1)][0]

func docket_page():
	header("镖案与收据","临 川    /    案 卷","第 %d 趟    ·    %s    ·    %s"%[g.s.journey,g.s.cart.route,"东往西" if g.s.cart.rev else "西往东"])
	button("sheet","身上与近事",1060,72,267,57,true,"→")
	var s=g.s
	var c=s.cart
	var b=s.bag
	var desc={"sealed":"镖银封在车尾","hand":"有人携银离车","truck":"银袋落在货车车厢","ground":"银袋落地","float":"漂回岸边","air":"抛出途中","done":"本趟已有收据"}.get(b.status,"在途")
	if b.status=="hand":desc=("你" if b.owner=="hero" else g.n[b.owner].title)+"提着银袋"
	if b.status=="sealed" and c.t<0.:desc="镖局整备中"
	var agent="以失物为先，找最后见到银袋的地方。"
	if b.status=="sealed":agent="一人在前开路，一人在后看守车尾。"
	if c.returned and b.status!="done":agent="银袋已贴封签，送到"+g.cargo.receipt_label()+"再结算。"
	if b.status=="done":agent=s.deals.get(b.id,{}).get("title","本场不出镖")+"。"
	var known="没人向官府指认你。"
	if s.heat>0:
		known="官差追人，丢袋不能销案。离开视线约 %d 秒可脱身。"%maxi(0,ceili(18.-s.lost))
	elif s.warrant>0:known="眼下无人追来。旧案仍在，认出你就会再追。"
	elif not s.pending.is_empty():known="有人在查证。听到声响不能认定是谁。"
	elif s.arrests>0:known="收押案已处置。旧案不会重复扣钱。"
	var reason="走白石桥。近三趟失镖两次，之后会改南路。"
	if s.switch_route:reason="近来失镖频繁，改走南栈道。连护两趟可复原。"
	if s.flood:reason="栈道被洪水淹了。未上桥的车改走白石桥。"
	if s.aid_trip>0:reason="陆衡答应守第 %d 趟的车尾。"%s.aid_trip
	var lines=[["镖银",desc,CREAM],["镖师",agent,PALE],["官差",known,ALERT if s.heat>0 else PALE],["下趟",reason,JADE]]
	panel(88,194,1423,198,alpha(BLUE,.61),LINE)
	for i in range(lines.size()):
		var y=235.+i*43.
		txt(lines[i][0],116,y,19,GOLD)
		txt(lines[i][1],219,y,20*sz,lines[i][2])
	if s.scene==0:button("track:silver","追踪镖案" if s.lead!="silver" else "取消追踪",1240,219,237,54)
	var ids=s.deals.keys()
	txt("近六趟",92,453,28,CREAM,0,true)
	txt("收据 %d 份    ·    镖局信任 %+d    ·    %d 文"%[ids.size(),s.trust,s.cash],1506,450,19,MUTE,2)
	rule(91,472,1414)
	var columns=[110,258,457,682,968,1150,1348]
	var titles=["趟次","镖路","先取走的人","最后去向","同行","到账","信任"]
	for i in range(titles.size()):txt(titles[i],columns[i],510,18,GOLD)
	if ids.is_empty():
		txt("第一趟尚未结算，银钱和人情都要等到交货才算。",801,648,24,MUTE,1,true)
	for j in range(mini(6,ids.size())):
		var id=ids[ids.size()-1-j]
		var row=s.deals[id]
		var first={"hero":"你","thief":"蒙面客","cart":"随车抵达"}.get(row.get("first",""),"未记")
		var items=[str(id),row.get("route","—"),first,row.title,"陆衡" if row.get("together",false) else "—","%+d 文"%row.amount,"%+d"%row.get("trust",0)]
		for k in range(items.size()):
			var color=JADE if k==5 and row.amount>0 else (ALERT if k==6 and row.get("trust",0)<0 else PALE)
			txt(items[k],columns[k],557+j*46,19*sz,color)
		if j<5:rect(95,574+j*46,1408,1.,alpha(LINE,.52))
	tip_bar("方向键 ← → 翻页。镖师盯货，官差查人。确有证人的误认，可请镖师澄清。")
