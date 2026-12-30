extends SceneTree
# No input polling, editor state, network access or player saves. Actual file
# checks use an isolated directory. Quantities are measured at 60 Hz.
const Sim=preload("res://core/game.gd")
const Store=preload("res://core/record.gd")
var g=Sim.new()
var disk
var failed=0
var checks=0

func confirm(test,label):
	checks+=1
	if not test:
		failed+=1
		print("FAIL ",label)

func _init():
	disk=Store.new("user://test-I/"+str(OS.get_process_id())+"/")
	for school in range(3):
		for scene in range(22):
			g.setup(scene,271207,school)
			confirm(disk.valid(g.snapshot()),"valid scene "+str(scene)+" school "+str(school))
		for mode in ["guard","run","air","attack","still"]:one_button(school,mode)
		for move in [17,18,19,20]:skill(school,move)
		for tempo in [12,18,23]:chain(school,tempo)
		print("I · ",g.H_NAMES[school]," total checks ",checks," failures ",failed)
	meter()
	boundaries()
	limits()
	print("COMBAT_I checks=",checks," failures=",failed)
	g.free()
	quit(1 if failed else 0)

func one_button(school,mode):
	g.setup(18,271207,school,true)
	var p=g.p
	var start=0
	var pulses=0
	var final=0
	var previous=-1
	var costs=0
	var label=str(school)+" "+mode
	var archived=false
	if mode=="air":
		g.step({"jump":true})
		for i in range(9):g.step({})
		confirm(not p.ground,label+" airborne")
	if mode=="attack":
		g.step({"attack":true})
		g.step({})
		confirm(p.h_id==1,label+" normal attack")
	var cmd={"rage":true}
	if mode=="run":cmd.merge({"axis":Vector2.UP*-1,"run":true,"f":true})
	if mode=="guard":cmd.guard=true
	for frame in range(225):
		var before=p.rage
		g.step(cmd if frame==0 else {})
		if p.rage<before:
			costs+=1
			confirm(before-p.rage==100. and p.h_id==14 and p.i_paid,label+" only pay on release")
		if p.h_start!=previous and p.h_id>0:
			previous=p.h_start
			if p.h_id==13:start+=1
			if p.h_id==14:pulses+=1
			if p.h_id in [15,16]:final+=1
		if frame==0:confirm(p.h_id==13 and p.rage==100.,label+" V starts windup with 100")
		if not archived and g.s.i_waves.size()>0 and mode=="run":
			archived=true
			confirm(disk.save(g),label+" save moving ult "+disk.error)
			var data=disk.load_game(1)
			confirm(not data.is_empty(),label+" read moving ult")
			if data:
				var replay=Sim.new()
				replay.setup(18)
				replay.restore(data)
				for j in range(160):replay.step({})
				confirm(replay.p.rage==0. and replay.s.combat_log.get("绝招收势",0)==1,label+" resume without paying twice")
				replay.free()
		if p.atk=="":break
	confirm(costs==1 and start==1 and final==1 and pulses==[9,2,7][school] and p.atk=="",label+" complete all stages")
	confirm(g.s.combat_log.get("绝招收势",0)==1,label+" finisher")
	confirm(g.s.combat_log.get("绝招命中段",0)>=1,label+" real contact")
	if mode=="run":confirm(archived,label+" flying fronts exist")

func skill(school,move):
	g.setup(18,271207,school)
	var p=g.p
	if move>=19:
		g.step({"jump":true})
		for i in range(9):g.step({})
	var cmd={"point":true} if move%2 else {"interact":true}
	g.step(cmd)
	var label=g.H_NAMES[school]+" "+Sim.Fight.FORMS.NAMES[school][move]
	confirm(p.h_id==move,label+" chooses correct move")
	confirm((p.i_q==120 if move%2 else p.i_e==180),label+" cooldown")
	var seq=g.s.stats.attack
	var width=0
	for i in range(47):
		g.step(cmd if i==14 else {})
		width=maxi(width,g.s.i_waves.size())
	confirm(seq==g.s.stats.attack,label+" no recast during cooldown")
	confirm(g.s.combat_log.get("发劲",0)>=1,label+" skill front")
	confirm(g.s.combat_log.get("命中",0)+g.s.combat_log.get("挡劲",0)+g.s.combat_log.get("被挡",0)>0,label+" body or guard")
	if move==20 and school==0:confirm(width>=8,label+" sword rain")
	print(label," waves=",g.s.combat_log.get("发劲",0)," hits=",g.s.combat_log.get("命中",0)," fury=",p.rage)

func chain(school,tempo):
	g.setup(18,271207,school)
	var moves=[]
	var takes=[]
	var prior=-1
	var stamps=[]
	var high=0.
	for frame in range(185):
		var down=frame<tempo*6 and frame%tempo<4
		g.step({"attack":down})
		high=maxf(high,g.p.pos.y)
		if g.p.h_id>0 and prior!=g.p.h_start:
			prior=g.p.h_start
			moves.append(g.p.h_id)
			stamps.append(frame)
			takes.append(g.p.rage)
	print("six ",school," tempo=",tempo," frames=",stamps," moves=",moves," high=%.2f"%high," fury=",takes," -> ",g.p.rage)
	var label=str(school)+" "+str(tempo)
	confirm(moves==[1,4,7,8,5,9],label+" six consecutive strokes")
	confirm(high>.75 and g.s.combat_log.get("凌空追击",0)>0,label+" jump in chain")
	if tempo==18:
		confirm(g.s.combat_log.get("六式贯通",0)>0 and g.p.rage>=100.,label+" six landed recharges V")

func meter():
	g.setup(0)
	g.fight.gain(199)
	g.fight.gain(38)
	confirm(g.p.rage==200.,"capacity")
	for i in range(1800):g.step({})
	confirm(g.p.rage==200.,"30 seconds idle")
	confirm(disk.save(g) and disk.load_game(0).p.rage==200.,"double store in save")
	for i in range(2):
		g.step({"rage":true})
		for j in range(184):g.step({})
		confirm(g.p.rage==100.-i*100.,"two stored casts "+str(i))
	g.setup(18)
	g.fight.gain(93)
	g.step({"rage":true,"guard":true,"axis":Vector2.RIGHT})
	confirm(g.p.rage==93. and g.p.h_id==0,"no accidental spend")
	g.retry()
	confirm(g.p.rage==93.,"retry retains unspent fury")
	g.setup(21)
	g.fight.gain(120)
	g.step({"rage":true})
	confirm(g.p.rage==0. and g.p.atk=="","practice rule")

func boundaries():
	g.setup(18)
	g.step({"attack":true})
	for i in range(21):g.step({"attack":true})
	g.step({})
	confirm(g.p.h_id==11,"charged release")
	g.setup(18)
	for i in range(140):g.step({"f":true,"axis":Vector2(0,1),"attack":i%17<4 and i<100})
	confirm(g.s.combat_log.get("凌空追击",0)>0,"held forward still chains")
	g.setup(18)
	g.p.stun=.16
	g.step({"pull":true})
	for i in range(13):g.step({})
	confirm(g.p.h_id==18,"buffer skill under stun")
	g.setup(20)
	g.step({"interact":true})
	confirm(g.s.witness_wait and g.p.i_e==0,"escort before E skill")
	g.step({"pull":true})
	confirm(g.p.h_id==18,"R remains available beside escort")
	g.setup(18)
	g.step({"point":true,"jump":true})
	confirm(g.p.h_id==19 and not g.p.ground,"same frame jump attack")
	g.setup(18)
	for t in range(60):
		g.step({"attack": t%16<4})
	var snap=g.snapshot()
	confirm(disk.valid(snap),"mid-chain valid")
	snap.p.rage=201.
	confirm(not disk.valid(snap),"invalid rage rejected")

func limits():
	g.setup(18)
	g.step({"pull":true})
	for i in range(80):g.step({})
	var ids={}
	for row in g.s.h_trace:
		if row.result=="气劲":
			confirm(not ids.has(row.id),"fan only strikes each foe once")
			ids[row.id]=true
	confirm(ids.size()>0 and g.s.i_waves.size()==0,"fan contact and cleanup")
	# Real inn wall. The man behind it is inside nominal range.
	g.setup(18)
	g.p.pos=Vector3(32.,0.,-34.85)
	g.p.yaw=PI*.5
	g.n.gang0.pos=Vector3(35.,0.,-34.85)
	var hp=g.n.gang0.hp
	g.step({"pull":true})
	for i in range(28):g.step({})
	confirm(g.n.gang0.hp==hp,"wave blocked by real wall")

