extends SceneTree
## Synthetic starting positions. Walk and swim with the real courier logic.
## Each run saves and reloads while an escort is above a gap or in the river.
const Sim=preload("res://core/game.gd")
const Records=preload("res://core/record.gd")
var rows=[]
var errors=[]
var out=""
var g
var rec
func _init():
	out=ProjectSettings.globalize_path("res://../验收")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.substr(6)
	g=Sim.new()
	root.add_child(g)
	rec=Records.new(out+"/运行测试/转运")
	for west in [false,true]:
		for site in [["西廊",54.45,58],["中廊",59.9,58],["东廊",65.35,58],["河心",60.,117.]]:
			trial(site,west)
	var f=FileAccess.open(out+"/日志/转运续档.json",FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"results":rows,"errors":errors,"build":g.BUILD},"\t"))
		f.close()
	else:errors.append("写入失败")
	print("CARRIERS ",rows.size()," trips, ",errors.size()," failed")
	g.free()
	quit(0 if errors.is_empty() else 1)
func trial(site,west):
	g.setup(0)
	if west:g.cargo.begin()
	var key="esc1" if not west else "esc2"
	var id=g.s.journey
	var a=g.n[key]
	var start=g.at(site[1],site[2])
	start.y=g.land.ground(start,8.)[0]
	a.pos=start
	g.p.pos=g.at(29,32)
	g.n.thief.active=false
	g.s.cart.original=false
	g.s.cart.stolen=true
	g.s.cart.hero_first=true
	g.s.cart.returned=true
	g.cargo.switch_to("hand",key,g.cargo.carry_point(a))
	var peak=0.
	var in_air=0
	var water=0
	var bad=0
	var lost=0
	var saved=0
	var glitch=""
	var leaps=0
	var initial=g.s.bag.v
	var saved_pos=Vector3.INF
	for j in range(4800):
		var from=a.pos
		g.step({})
		peak=maxf(peak,Vector2(a.pos.x-from.x,a.pos.z-from.z).length())
		if a.leap>0.:
			in_air+=1
			if a.leap>.669:leaps+=1
		if a.has("swimming"):water+=1
		if absf(a.pos.z+58.)<4. and a.pos.x>52. and a.pos.x<68. and not g.land.fits(a.pos+Vector3.UP*.09,.20,1.39):
			bad+=1
			if glitch=="":glitch=str(a.pos)
		if saved==0 and (in_air>=12 or water>=70):
			saved_pos=a.pos
			if not rec.save(g):break
			var state=rec.load_game()
			if state.is_empty():break
			g.restore(state)
			a=g.n[key]
			if a.pos!=saved_pos or g.s.bag.owner!=key or g.s.bag.v!=initial:break
			saved=g.s.tick
		if g.s.deals.has(id):break
		if g.s.bag.owner!=key or g.s.bag.v!=initial:lost+=1
	var deal=g.s.deals.get(id,{})
	var ok=saved>0 and peak<.135 and bad==0 and lost==0 and g.s.bag.status=="done" and deal.get("who","")==key and deal.get("amount",1)==0 and g.s.cash==20 and deal.get("rev",0)==west
	if site[0]=="河心":ok=ok and water>100
	else:ok=ok and leaps>=1
	var r={"site":site[0],"west":west,"who":key,"tick":g.s.tick,"saved_at":saved,"point":str(saved_pos),"arrival":str(a.pos),"peak_step":peak,
		"leaps":leaps,"air":in_air,"swim":water,"lost":lost,"body_intersections":bad,"first_overlap":glitch,"receipt":deal,"pass":ok}
	if not ok:errors.append([site[0],west])
	rows.append(r)
	print("PASS " if ok else "FAIL ",site[0]," ",g.cargo.receipt_label()," ",g.s.tick," ",saved," ",leaps," ",water," peak ",snappedf(peak,.001)," body ",bad," ",glitch," ",a.pos)
