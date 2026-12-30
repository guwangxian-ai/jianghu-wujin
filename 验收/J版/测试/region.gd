extends SceneTree
const Sim=preload("res://core/game.gd")
const Guide=preload("res://ui/guide.gd")
const Store=preload("res://core/record.gd")
var game=Sim.new()
var guide
var failed=0
var checks=0
func flash(msg):print(msg)
func check(ok,label):
	checks+=1
	if not ok:
		print("FAIL ",label)
		failed+=1
func _init():
	root.add_child(game)
	var g=game
	g.setup(0)
	guide=Guide.new(self)
	var store=Store.new("user://J-only/"+str(OS.get_process_id()))
	for i in range(32):
		var st=guide.SPOTS[i]
		check(guide.travel(i),"travel "+str(i))
		for tick in 14:g.step({})
		guide.mark(st[1])
		check(g.land.fits(g.p.pos,.235,1.62) and not g.p.swim and g.p.ground,"land "+str(i)+" "+str(g.p.pos))
		if i>=24:
			check(st[1] in g.s.sights and guide.dest.is_finite() and guide.label==st[0],st[1])
			print(st[0]," ",g.p.pos," ",guide.label)
			check(store.save(g),"save "+str(i))
			var d=store.load_game(0)
			check(d.size()>0,"read "+str(i))
			if not d.is_empty():
				g.restore(d)
				check(g.s.sights.size()==i-23 and g.p.pos.distance_to(d.p.pos)<.01,"progress "+str(i))
	var money=g.s.cash
	check(g.s.sights.size()==8 and g.s.achievements.has("走遍临川八景") and money==82,"reward")
	guide.travel(24)
	for i in 14:g.step({})
	check(g.s.cash==money,"duplicate")
	for case in [[-61,40,-PI*.5],[215,40,PI*.5],[-61,126,-PI*.5],[215,126,PI*.5],[26,-60,PI],[150,-60,PI],[26,185,0.],[150,185,0.],[150,358,0.]]:
		g.setup(0)
		var dir=Vector3(sin(case[2]),0.,-cos(case[2]))
		var goal=Vector3(case[0],g.land.Region.relief(case[0],case[1]),-case[1])
		g.p.pos=goal-dir*6.
		g.motion.sample_floor()
		for tick in 120:g.step({"axis":Vector2(0,1),"yaw":case[2],"run":true})
		print("gate ",goal," -> ",g.p.pos)
		check((g.p.pos-goal).dot(dir)>3.,"gate "+str(goal))
	for route in [[24,PI*.5,-105,0],[28,PI,0,237],[30,-PI*.5,278,0]]:
		g.setup(0)
		guide.travel(route[0])
		for tick in 1320:
			g.step({"axis":Vector2(0,1),"yaw":route[1],"run":true})
			if g.p.pos.y<.15:break
		print("slope ",route[0]," -> ",g.p.pos)
		check(g.p.pos.y<.15 and not g.p.swim,"slope "+str(route[0]))
	print("REGION ",checks," checks ",failed," failures")
	g.free()
	quit(1 if failed else 0)
