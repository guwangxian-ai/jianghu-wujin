extends RefCounted
const MOUSE=100000000
const KEYS={
	"f":[KEY_W,"向前"],"b":[KEY_S,"向后"],"left":[KEY_A,"向左"],"right":[KEY_D,"向右"],
	"jump":[KEY_SPACE,"跳跃 / 蹬墙 / 翻檐"],"run":[KEY_SHIFT,"冲刺 / 沿墙跑"],"evade":[KEY_C,"侧闪 / 潜行 / 松手"],
	"backview":[KEY_ALT,"回望"],"interact":[KEY_E,"交互 / 武技"],"toss":[KEY_G,"轻放 / 瞄准抛袋"],
	"attack":[MOUSE+1,"出招 / 蓄力"],"guard":[MOUSE+2,"格挡 / 取消瞄准"],"lock":[MOUSE+3,"锁定对手"],
	"point":[KEY_Q,"本派奇招 / 止血"],"pull":[KEY_R,"武技 / 投石打机关"],"listen":[KEY_F,"听声辨位"],
	"rage":[KEY_V,"满怒释放绝招"],"arts":[KEY_K,"武学与招谱"],
	"angle":[KEY_F4,"切换练功机位"],
	"map":[KEY_M,"舆图与驿行"],"book":[KEY_J,"江湖簿"],"help":[KEY_F1,"操作图解"],"trials":[KEY_TAB,"场景选择"],
	"save":[KEY_F5,"保存当前进度"],"load":[KEY_F9,"载入当前进度"],"retry":[KEY_T,"试玩重试"],
	"debug":[KEY_F3,"切换调试"],"toggle":[KEY_H,"收起 / 恢复界面"],"full":[KEY_F11,"窗口 / 全屏"] }
var bindings={}
var down={}
var taps=[]
var ups=[]
var events=[]
var seq=0
func axis():
	return Vector2(float(down.has("right"))-float(down.has("left")),float(down.has("f"))-float(down.has("b"))).limit_length(1.)
func edge(action,pressed):
	seq+=1
	events.append([action,pressed,axis(),seq])
	if events.size()>128:events.pop_front()
func discard():
	taps=[]
	ups=[]
	events=[]
func _init():reset()
func reset():
	bindings={}
	for action in KEYS:bindings[action]=KEYS[action][0]
	clear()
func assign(action,code):
	if not action in bindings or code==0 or code==KEY_ESCAPE:return
	var prior=bindings.find_key(code)
	if prior!=null:bindings[prior]=bindings[action]
	bindings[action]=code
	clear()
func restore(map):
	for action in map:
		if action in KEYS and typeof(map[action])==TYPE_INT:assign(action,map[action])
func name_for(key):
	var k=bindings.get(key,0)
	if k>=MOUSE:return {1:"左键",2:"右键",3:"中键",4:"滚轮上",5:"滚轮下"}.get(k-MOUSE,"鼠标"+str(k-MOUSE))
	match k:
		KEY_SPACE:return "空格"
		KEY_ALT:return "Alt"
		KEY_SHIFT:return "Shift"
		KEY_TAB:return "Tab"
		KEY_CTRL:return "Ctrl"
		_:return OS.get_keycode_string(k)
func clear():
	down={}
	discard()
func code(e):
	if e is InputEventKey:return e.physical_keycode if e.physical_keycode!=0 else e.keycode
	if e is InputEventMouseButton:return MOUSE+e.button_index
	return 0
func feed(e):
	var k=code(e)
	if k==0:return ""
	var action=bindings.find_key(k)
	if action==null:return ""
	if e.pressed:
		if down.has(action):return ""
		taps.append(action)
		down[action]=true
		edge(action,true)
		if e is InputEventMouseButton and e.button_index in [4,5]:
			down.erase(action)
			ups.append(action)
			edge(action,false)
		return action
	if not down.has(action):return ""
	down.erase(action)
	ups.append(action)
	edge(action,false)
	return ""
func poll(yaw,pitch):
	var inputs=down.duplicate()
	inputs["axis"]=axis()
	inputs.yaw=yaw
	inputs.pitch=pitch
	inputs.tap=taps
	inputs.up=ups
	inputs.events=events
	discard()
	return inputs
