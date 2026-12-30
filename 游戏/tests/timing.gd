extends SceneTree
## Count default-input successes, not estimated player success rates.
## Intervals are in 1/60 s simulation steps. Record the time shown BEFORE the release step.
const Game=preload("res://core/game.gd")
var g
var out
var errors=[]
var throws=[]
var jumps=[]
func _init():
	out=ProjectSettings.globalize_path("res://../验收")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.substr(6)
	var started=Time.get_ticks_msec()
	g=Game.new()
	root.add_child(g)
	wall()
	throw_bag()
	var data={"build":g.BUILD,"seed":g.s.seed,"elapsed_ms":Time.get_ticks_msec()-started,
		"wall":jumps,"bag":throws,"errors":errors}
	var f=FileAccess.open(out+"/日志/操作时机.json",FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data,"\t"))
		f.close()
	else:errors.append("结果写入失败")
	print("TIMING ",jumps.size()," jumps, ",throws.size()," throws, errors ",errors.size()," ",errors.slice(0,3))
	g.free()
	quit(1 if errors else 0)
func wall():
	g.setup(1)
	for first in [6,12,18,24,25,30,36,42,48,54]:
		var good=[]
		for gap in [10,14,18,22,26,30,34,38,42,46,50,54,58,62,66,70,74,78,82]:
			g.retry()
			var start=-1
			var kick=-1
			var landed=-1
			var ready=false
			for j in range(213):
				if j==first+gap:ready=g.motion.lesson_phase()=="ready"
				g.step({"run":true,"axis":Vector2(0.,1.),"jump":j==first or j==first+gap})
				if start<0 and g.p.wall>=0:start=j
				if kick<0 and g.s.stats.kick>0:kick=j
				if g.s.complete:
					landed=j
					break
			if landed>=0:good.append(gap)
			if first==25 and gap==46 and landed<0:errors.append("标准蹬墙失效")
			if ready and landed<0:errors.append(["蹬离时机与落点不符",first,gap])
			if first in [12,18,24,25] and gap in [42,46,50,54,58] and not ready:errors.append(["有效窗口过短",first,gap])
			jumps.append([first,gap,start,kick,landed,ready])
		print("WALL ",first," ",good)
func throw_bag():
	g.setup(12)
	for offset in [5.72,-5.72,0.,-5.5,5.5,-2.75,2.75]:
		var good=[]
		var green=0
		var misses=[]
		var yaw=PI+deg_to_rad(offset)
		for count in range(146,267):
			g.retry()
			for frame in range(count):g.step({"toss":true,"yaw":yaw})
			var before=g.s.cart.t
			var aid=g.cargo.throw_lesson()
			var shown=aid.go
			var estimate=g.cargo.projection()
			var predicted=estimate.contact=="truck"
			var cue=aid.aligned and aid.still and aid.place and aid.charged and absf(aid.remaining)<.39
			if cue!=shown:errors.append(["提示区内存在无效时机",offset,before])
			if shown:green+=1
			g.step({"yaw":yaw})
			var actual=g.s.cart.t
			for i in range(68):
				if g.s.bag.status!="air":break
				g.step({"yaw":yaw})
			var on=g.s.bag.status=="truck" and g.s.complete
			if on!=predicted:errors.append(["首落点不符",offset,before,estimate.contact,g.s.bag.status])
			if on:good.append(snappedf(before,.001))
			if shown and not on:
				errors.append([offset,before,g.s.bag.status])
				misses.append(snappedf(before,.001))
			throws.append([offset,count,snappedf(before,.0001),snappedf(actual,.0001),shown,on,g.s.bag.status,snappedf(aid.center,.0001),predicted])
		if green<46:errors.append(["松手提示时间过短",offset,green])
		print("TOSS ",offset," ",good.size()," ",[good.front(),good.back()] if good.size() else []," green ",green," missed ",misses)
