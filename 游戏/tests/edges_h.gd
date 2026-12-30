extends SceneTree
## Isolated geometry, decision and witness tests. Use normal simulation functions.
const Game=preload("res://core/game.gd")
const Sweep=preload("res://core/h_sweep.gd")
const Store=preload("res://core/record.gd")
var g=Game.new()
var fail=0
var rows=[]
var out=""
func _init():
	for text in OS.get_cmdline_user_args():
		if text.begins_with("--out="):out=text.substr(6)
	root.add_child(g)
	weapon_lines()
	decision()
	eye()
	during_flight()
	if out!="":
		var f=FileAccess.open(out+"/日志/H边界.json",FileAccess.WRITE)
		f.store_string(JSON.stringify(rows,"\t"))
		f.close()
	print("EDGE_H ",rows.size()," errors ",fail)
	g.free()
	quit(1 if fail>0 else 0)
func check(ok,label,data):
	rows.append([label,ok,data])
	if not ok:fail+=1
	print("PASS " if ok else "FAIL ",label," ",str(data).left(170))
func weapon_lines():
	var start=[Vector3(-1.,1.2,1.6),Vector3(-1.,1.2,-.1)]
	var finish=[Vector3(1.,1.2,1.6),Vector3(1.,1.2,-.1)]
	var arc=Sweep.sample(start,finish)
	var hit=-1
	for i in range(arc.size()):
		if Sweep.body(arc[i],Vector3.ZERO,.1):
			hit=i
			break
	check(hit>0 and not Sweep.body(start,Vector3.ZERO,.1) and not Sweep.body(finish,Vector3.ZERO,.1),"高速横过胸口，首尾两步均未相交",[hit,arc.size()])
	var guard=[Vector3(-.45,1.26,.35),Vector3(.45,1.26,.35)]
	check(Sweep.edge_cross(arc[hit],guard,.16)!=null and Sweep.edge_cross(start,guard,.16)==null,"交刃先于穿身",arc[hit])
	for zone in [["head",1.78],["leg",.26],["chest",1.22]]:
		var line=[Vector3(.0,zone[1],.85),Vector3(.0,zone[1],-.4)]
		var part=Sweep.body(line,Vector3.ZERO,.08)
		check(part and part[0]==zone[0],"分区 "+zone[0],part)
	var a={"face":Vector3.BACK,"pos":Vector3.ZERO}
	for x in [.55,.60]:
		var q=Sweep.shield(a,[Vector3(x,1.,.8),Vector3(x,1.,.1)])
		check((q!=null)==(x<.57),"盾缘 "+str(x),q)
func decision():
	for style in ["captain",""]:
		var wait=9 if style=="captain" else 14
		var outcomes=[]
		var seen=0
		for attack in [false,true]:
			g.setup(21)
			var a=g.n.gang0
			a.pos=g.p.pos+g.forward()*3.52
			a.home=a.pos
			a.face=-g.forward()
			a.style=style
			var actions=[]
			for i in range(wait):
				g.step({"attack":i==0 and attack})
				actions.append([a.get("h_posture",""),a.attack,a.guard,a.attacking,a.h_commit])
			if attack:seen=a.get("h_observe",0)-a.get("h_perceived",0)
			outcomes.append(actions)
		check(outcomes[0]==outcomes[1] and seen==wait,"改最后一次输入，观察期内决策相同 "+str(wait),[seen,outcomes])
	g.setup(20)
	for a in g.n.values():a.active=false
	var archer=g.n.troop0
	var wall=g.n.troop1
	archer.active=true
	archer.weapon="bow"
	archer.pos=Vector3(151,0.,-20)
	wall.active=true
	wall.pos=Vector3(149.,0.,-19.4)
	wall.weapon="shield"
	wall.guard=true
	var target=Vector3(146.,0.,-20.)
	var concealed=g.people.tactics.clean_shot(archer,target)
	wall.pos.z=-18.
	check(not concealed and g.people.tactics.clean_shot(archer,target),"同伴盾牌挡住箭路，移开盾后恢复射线",concealed)
func eye():
	g.setup()
	var actor=g.n.gang0
	actor.active=true
	actor.intent="yield"
	actor.pos=g.p.pos+Vector3.FORWARD
	var cop=g.n.guard2
	cop.active=true
	cop.pos=g.p.pos+Vector3.BACK*1.45
	cop.face=Vector3.FORWARD
	g.fight.hit_npc(actor,5.,2.,Vector3.FORWARD)
	for i in range(25):g.law.observe(1./60.)
	check(g.s.warrant>0 and g.s.cases.size()==1,"自由江湖再伤降者，目击后立案一次",[g.s.warrant,g.s.cases.keys()])
	g.law.settle()
	var settled=g.snapshot()
	var record=Store.new(out+"/运行测试/证词-"+str(OS.get_process_id()) if out!="" else "user://edge/")
	var before=[g.s.renown,g.s.cash,g.s.cases.size()]
	if record.valid(settled):
		g.restore(settled)
		for i in range(30):g.law.observe(1./60.)
		check(g.s.heat==0 and g.s.warrant==0 and before==[g.s.renown,g.s.cash,g.s.cases.size()],"结清后读档不重复指认或扣款",before)
	else:check(false,"结清存档",before)
func during_flight():
	for mode in [1,2]:
		g.setup(21)
		var a=g.n.gang0
		a.style=""
		a.weapon="sword"
		a.beats=0
		a.target="hero"
		a.pos=g.p.pos-g.forward()*1.28
		a.beats=mode
		g.people.tactics.begin_attack(a)
		check(a.wind>=.45 and (a.h_feint==(mode==2)),"背后重劈与假劈提前警示 "+str(mode),[a.attack,a.wind,a.h_feint])

