extends "res://tests/playthrough.gd"
## One ordinary outdoor save in free roam. Fork only through controls.
## The second cart is left to its crew. Follow the route chosen for the third.
const Store=preload("res://core/record.gd")
const LEGS=["无伤护镖","失镖追回","南仓私卖","自劫自还，抵了货损","劫匪交货，南仓收银"]
const PAY=[12,16,24,0,0]
const FIRST=["cart","thief","hero","hero","thief"]
var before={}
var peak_heat=0
var moved=0
var summary=[]
func step(input={}):
	super.step(input)
	if input.get("axis",Vector2.ZERO)!=Vector2.ZERO:moved+=1
	peak_heat=maxi(peak_heat,g.s.heat)
func _init():
	out=ProjectSettings.globalize_path("res://../验收")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.substr(6)
		if arg=="--trace":trace=true
		if arg.begins_with("--only="):
			for k in arg.substr(7).split(","):select.append(int(k))
	g=Sim.new()
	root.add_child(g)
	var common=Store.new(out+"/运行测试/桥头分岔")
	g.setup(0)
	walk(27.82,40.25)
	walk(45.6,40.)
	for i in range(2250):
		if g.s.cart.t>=21.:break
		step()
	before={"tick":g.s.tick,"t":g.s.cart.t,"loc":str(pos()),"cash":g.s.cash,"bag_version":g.s.bag.v,"moving":moved,"route":g.s.cart.route,"people":g.n.size()}
	var ok=g.s.cart.t>=21. and g.s.scene==0 and not g.s.cart.rev and g.s.deals.is_empty() and g.s.bag.status=="sealed" and g.s.cash==20 and distance(at(45.6,40))<.8
	if not ok or not common.save(g):
		print("FAIL fork start ",before)
		g.free()
		quit(1)
		return
	print("FORK START ",before)
	var initial=common.load_game()
	if initial.is_empty():
		print("FAIL cannot reload the bridge approach")
		g.free()
		quit(1)
		return
	for branch_id in range(1,8):
		if not select.is_empty() and not branch_id in select:continue
		var j=[0,0,1,2,3,4,2,3][branch_id]
		attempts=[];notes=[];peak_heat=0;moved=0
		var checkpoint=common.load_game()
		var same=not checkpoint.is_empty()
		for k in ["s","p","people","rng"]:
			if not same or checkpoint[k]!=initial[k]:same=false;break
		if not same:
			print("FAIL fork save was changed")
			fails+=1
			break
		g.restore(checkpoint)
		var line={"id":branch_id,"leave":branch_id>=6,"title":LEGS[j],"tick":g.s.tick,"start":str(pos()),"same":same,"scene":g.s.scene,"pass":false}
		var status=play_leg(j)
		if status:status=check_branch(j,line)
		line.actions=attempts
		line.peak_heat=peak_heat
		line.moving=moved
		line.arrests=g.s.arrests
		line["pass"]=bool(status)
		summary.append(line)
		if not status:fails+=1
		print("PASS " if status else "FAIL ",branch_id," ",LEGS[j]," ",attempts," ",line.get("cash",-1)," ",line.get("trust",0)," ",line.get("third",""),"  ",g.s.tick)
		if trace or not status:
			print("  ",g.s.bag.status," ",g.s.bag.owner," ",pos()," ",g.focus.get("id","")," ",g.s.deals," ",g.journal.slice(-6))
	if select.is_empty():
		var f=FileAccess.open(out+"/日志/同档分岔.json",FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify({"build":g.BUILD,"seed":g.s.seed,"common":before,"results":summary,"failures":fails},"\t"))
			f.close()
		else:fails+=1
	print("FORKS ",summary.size()-fails," / ",summary.size())
	g.free()
	quit(0 if fails==0 else 1)
func await_cart(t):
	for i in range(1350):
		if g.s.cart.t>=t:break
		step()
func pass_to_escort():
	for i in range(380):
		if not g.bag_held():return false
		var target=g.n.esc1.pos if distance(g.n.esc1.pos)<distance(g.n.esc2.pos) else g.n.esc2.pos
		var action=g.use.prompt().get("id","")
		if action in ["esc1","esc2"]:
			use(action)
			return g.s.cart.hero_handoff
		step({"axis":Vector2(0,1) if distance(target)>1.22 else Vector2.ZERO,"yaw":direction(target),"run":true})
	return false
func play_leg(j):
	if j==0:
		await_cart(24.74)
		walk(54.1,40.48)
		turn(54.84,40)
		return use("push")
	if j==1:
		walk(46.87,38.47)
		walk(46.72,33.35)
		turn(46.4,38.5)
		for i in range(1000):
			if g.s.bag.owner=="thief":break
			step()
		if g.s.bag.owner!="thief":return false
		for k in range(333):
			if g.s.bag.status!="hand":break
			var v=g.n.thief.pos
			step({"point":distance(v)<2.19 and k%3==0,"yaw":direction(v)})
		for i in range(90):
			if g.s.bag.status!="air":break
			step()
		var pt=g.s.bag.pos
		if g.s.bag.status!="ground":return false
		if distance(pt)>1.45:walk(pt.x,-pt.z,1.,true,75)
		return use("take") and pass_to_escort()
	if j in [2,3]:
		walk(50.95,39.14)
		await_cart(27.85)
		turn(52.,40.)
		if not use("untie",84) or not g.bag_held():return false
		if j==3:return pass_to_escort()
		for v in [[46.3,38.5],[46.37,32.7],[52.55,31.],[53.15,16.],[84.,16.],[88.,8.68],[94.,8.61],[94.,11.63]]:
			walk(v[0],v[1])
		turn(94.,12.)
		if g.use.prompt().get("id","")=="bolt":use("bolt")
		return use("sell")
	return true
func check_branch(j,line):
	for i in range(7500):
		if g.s.deals.has(1):break
		step()
	var s=g.s
	if s.deals.size()!=1 or not s.deals.has(1):return false
	var receipt=s.deals[1].duplicate(true)
	line.first=receipt
	line.cash=s.cash
	line.trust=s.trust
	line.supply=s.supply
	line.contact=s.back_street
	line.recent=s.recent.duplicate()
	line.warrant=s.warrant
	line.events=g.journal.slice(-10)
	line.hp_at_receipt=g.p.hp
	line.escape_path=[]
	if receipt.title!=LEGS[j] or receipt.amount!=PAY[j] or receipt.first!=FIRST[j] or s.trust!=receipt.trust or s.bag.status!="done":return false
	if s.cash!=20+PAY[j] or s.back_street!=(j==2):return false
	var branch=Store.new(out+"/运行测试/分岔"+str(line.id))
	if not branch.save(g):return false
	var data=branch.load_game()
	if data.is_empty():return false
	g.restore(data)
	note(["收据",pos(),g.p.hp,g.p.down,g.p.stun,g.p.energy,g.n.guard2.pos])
	if g.s.deals!=s.deals or g.s.recent!=s.recent or g.s.cash!=s.cash or g.s.trust!=s.trust or g.s.back_street!=s.back_street:return false
	# In these two alternatives the player moves out of sight after the same first receipt.
	if line.leave:
		if j==2:
			if not walk(92.55,10.45,.16,false):return false
			for wait in range(470):
				if g.s.store_bolt<=.15:break
				step()
		var path=[[112.,-25.]] if j==2 else [[46.,38.],[46.23,26.1],[26.,25.5],[21.,22.],[5.,23.],[0.,-10.],[14.,-10.],[14.,-20.],[52.,-18.],[84.,-18.],[118.,-24.],[118.,-14.]]
		for v in path:
			var reached=walk(v[0],v[1])
			if not reached:return false
			line.escape_path.append([g.s.tick,v,str(pos()),g.s.heat,g.s.lost,g.p.hp,reached])
			note(["追兵",g.s.heat,g.s.lost,g.p.hp,pos(),g.n.guard2.pos,g.n.guard2.intent])
	for i in range(18100):
		if g.s.journey>=3 or not g.dialog.is_empty():break
		step()
	s=g.s
	line.third=s.cart.route
	line.third_tick=s.tick
	line.third_rev=s.cart.rev
	line.day=s.day
	line.balance=s.cash
	line.later_events=g.journal.slice(-30)
	line.later_warrant=s.warrant
	line.escapes=s.escape_count
	line.heat=s.heat
	line.hp=g.p.hp
	note(["后续",s.cash,s.arrests,s.warrant,s.escape_count,s.heat,g.p.hp,g.journal.slice(-22)])
	line.after=s.recent.duplicate()
	line.second=s.deals.get(2,{})
	if s.journey!=3 or s.deals.size()!=2 or s.deals[1]!=receipt or not s.deals[2].rev or s.deals[2].amount!=0:return false
	if s.cart.rev or s.bag.id!=3 or s.bag.status!="sealed" or s.trust!=line.trust:return false
	var caught=line.id in [3,4]
	if s.cash!=line.cash-(5 if caught else 0) or s.arrests!=int(caught):return false
	if line.leave and (s.escape_count!=1 or line.escape_path.is_empty()):return false
	if line.id in [2,5] and g.p.hp!=100.:return false
	for e in line.later_events:
		if e[1]=="救起":return false
	if s.warrant!=int(line.leave) or s.heat!=0:return false
	return s.recent.size()==2 and s.cart.south==(s.recent.count(true)==2) and s.scene==0
