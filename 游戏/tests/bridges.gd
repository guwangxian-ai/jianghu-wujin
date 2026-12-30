extends "res://tests/branches.gd"
## Same physical start at t=29.117 s of trial 11. Two climates, five lines per route.
## Four-diamond pursuit is a fixture. Carrying uses the actual robbery inputs.
## The northern staircase is too high for a loaded jump. Detour with the SAME bag.
var started=0
var peak_heat=0
var load_mode=0
var leg=""
var hits=[]
var landings=[]
var surfaces=[]
var lost=false
var variation=0.
var water_at=-1
var started_at
var obstruction=[]
var hot_frames=0
var closest_guard=INF
var sidestep=false
var switch_at=0
var switch_point
var weather_type=0
var rejoin=[]
func _init():
	out=ProjectSettings.globalize_path("res://../验收")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.substr(6)
		if arg=="--trace":trace=true
		if arg.begins_with("--only="):
			for k in arg.substr(7).split(","):select.append(int(k))
	var t0=Time.get_ticks_msec()
	g=Sim.new()
	root.add_child(g)
	for i in range(10):
		sample_line(i)
		for j in range(9):
			if not select.is_empty() and not j in select:continue
			leg=["北廊","白石桥","南栈道"][j/3]
			load_mode=j%3
			run_one(j)
	if select.is_empty():
		var record={"build":g.BUILD,"seed":g.s.seed,"elapsed_ms":Time.get_ticks_msec()-t0,
			"results":rows,"failures":fails}
		var f=FileAccess.open(out+"/日志/三路过河.json",FileAccess.WRITE)
		if not f:
			fails+=1
		else:
			f.store_string(JSON.stringify(record,"\t"))
			f.close()
	print("BRIDGES ",rows.size()," trips, ",fails," failed")
	g.free()
	quit(0 if fails==0 else 1)
func coords(v):
	return [snappedf(v.x,.001),snappedf(-v.z,.001),snappedf(v.y,.001)]
func sample_line(i):
	variation=[-.28,-.14,.0,.14,.28][i%5]
	weather_type=0 if i<5 else 2
func label():
	if g.p.swim:return "河"
	if not g.p.ground:return "空中"
	if g.p.under<0:return g.p.surface
	var b=g.land.blocks[g.p.under]
	return b.key if b.key!="" else b.kind+str(b.id)
func step(cmd={}):
	var hp=g.p.hp
	super.step(cmd)
	if started<=0:return
	var t=g.s.tick-started
	peak_heat=maxi(peak_heat,g.s.heat)
	if hp>g.p.hp:hits.append([t,coords(pos()),g.p.hp])
	var pursuit=false
	for id in g.people.officers:
		var a=g.n[id]
		if a.active and a.intent=="pursue":
			pursuit=true
			closest_guard=minf(pos().distance_to(a.pos),closest_guard)
	if pursuit:hot_frames+=1
	if load_mode==1 and not g.bag_held() and not lost:
		lost=true
		if trace:print("LOST ",pos()," ",g.s.bag.status," ",g.s.bag.owner)
	if g.p.swim and water_at<0:water_at=t
	var what=label()
	if what!="空中" and (surfaces.is_empty() or surfaces[-1]!=what):
		surfaces.append(what)
		landings.append([t,coords(pos()),what])
func run_one(j):
	started=0
	attempts=[]
	notes=[]
	peak_heat=0
	hits=[]
	landings=[]
	surfaces=[]
	water_at=-1
	lost=false
	rejoin=[]
	obstruction=[]
	sidestep=false
	switch_at=0
	switch_point=null
	hot_frames=0
	closest_guard=200.
	if load_mode==1:
		if not robbery():
			fails+=1
			print("FAIL 未能解绳")
			return
	else:
		g.setup(11)
		walk(50.95,39.14)
		while g.s.tick<264:step()
		turn(52.,40.)
		if load_mode==2:
			var k=g.law.incident("resist",pos(),4,"guard2","crossing")
			g.law.confirm(k,"guard2",pos())
	g.sky.force(weather_type)
	started=g.s.tick
	started_at=coords(pos())
	if trace:print("Start ",j," ",pos()," ",g.s.cart.t," ",g.s.heat)
	var ok=false
	match leg:
		"北廊":ok=north()
		"白石桥":ok=straight()
		"南栈道":ok=south()
	var end=g.s.tick-started
	ok=ok and not lost and water_at<0 and pos().x>=67.3 and g.p.hp>0. and g.s.arrests==0
	if load_mode==1:ok=ok and g.bag_held() and g.s.bag.id==1
	elif load_mode==2:ok=ok and peak_heat>=4 and hot_frames>0
	if leg=="北廊" and load_mode!=1:
		var tiles={}
		for t in surfaces:
			if t.begins_with("bridge_roof"):tiles[t]=true
		ok=ok and tiles.size()==3 and pos().y>3.56
	elif leg=="南栈道":ok=ok and "lowbridge" in surfaces
	else:
		ok=ok and "stone40" in surfaces
		if leg=="北廊":ok=ok and switch_at>0 and switch_point[2]==0.
		if load_mode==2:ok=ok and sidestep
	var result={"index":j,"route":leg,"state":["空手","提袋","拦截"][load_mode],
		"weather":g.Routes.WEATHER[weather_type],"offset":variation,"start":started_at,"tick":started,
		"steps":end,"destination":coords(pos()),"landings":landings,"hit":hits,
		"hp":g.p.hp,"dropped":lost,"bag":g.s.bag.owner,"wet_at":water_at,"guard_distance":snappedf(closest_guard,.001) if hot_frames else null,
		"heat":peak_heat,"pursuit_steps":hot_frames,"roadblock":obstruction,"rerouted":switch_at,"second_jump":rejoin,"failure_point":switch_point,"pass":ok}
	rows.append(result)
	if not ok:fails+=1
	print("PASS " if ok else "FAIL ",leg," ",result.state," ",result.weather," ",variation," ",end," ",pos()," hp ",g.p.hp)
	if trace or not ok:print("  ",surfaces," hits ",hits.size()," heat ",peak_heat," lost ",lost," guard ",closest_guard," block ",obstruction)
func straight():
	if load_mode==2:
		if not walk(54.1,41.95+variation,.31):return false
		for i in range(25):step({"run":true,"axis":Vector2(0.,1.),"yaw":PI*.5})
		obstruction=[g.s.tick-started,coords(pos()),g.s.heat]
		sidestep=g.land.named.barrier1.on and pos().x<54.7 and pos().x>54.38
		if not sidestep:return false
	return walk(54.,39.89+variation,.51) and walk(68.,39.92+variation)
func south():
	return walk(46.3,38.5) and walk(46.37,32.7) and walk(52.55,31.) and walk(53.15,16.+variation) and walk(68.,16.+variation)
func place_to(u,v,w,limit=120,jump=true,sprint=false):
	var dest=Vector3(u,w,-v)
	for i in range(limit):
		var left=distance(dest)
		if left<.22 and g.p.ground and pos().y>=w-.15 and i>12:break
		var mag=1. if left>.16 else 0.
		step({"axis":Vector2(0,mag),"yaw":direction(dest),"jump":(i==0 and jump) or (g.p.hang and not g.held("jump")),"run":left>2.8 and sprint})
		if g.p.swim:break
	stop_for(11)
	if trace:print("AT ",dest," -> ",pos()," ",label()," ",g.p.ground," ",g.p.hang)
	return g.p.ground and pos().y>=w-.2 and distance(dest)<.72
func north():
	if not walk(38.89+variation,41.) or not walk(38.89+variation,60.,.22):return false
	if load_mode==1:
		if place_to(40.58,60.,1.13,52):return false
		if g.p.pos.y>=1.1 or not g.bag_held():return false
		switch_at=g.s.tick-started
		switch_point=coords(pos())
		if not walk(38.48,67.32) or not walk(53.49,67.12):return false
		if not walk(53.45,55.73) or not walk(54.27,54.) or not walk(54.25,42.):return false
		return straight()
	if not place_to(40.58,60.,1.13):return false
	if not place_to(42.,60.,2.26):return false
	if not place_to(43.54,60.,3.0):
		# A long step overshoots into the inner box. Keep playing from there.
		if not g.p.ground or pos().y<2.25 or pos().x<43.82:return false
		rejoin=[g.s.tick-started,coords(pos())]
		if not place_to(43.45,59.98,3.,110,true,false):return false
	if not place_to(43.62,55.97,3.0,100,false):return false
	if not walk(51.,56.,.36):return false
	if not place_to(54.55,58.,3.6,110,true,true):return false
	if not place_to(59.9,58.,3.6,110,true,true):return false
	if not place_to(65.3,58.,3.6,110,true,true):return false
	return place_to(69.62,58.,4.22,110,true,true)
