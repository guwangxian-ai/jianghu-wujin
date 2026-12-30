extends SceneTree
const Sim=preload("res://core/game.gd")
func _init():
	var g=Sim.new()
	root.add_child(g)
	var failed=0
	for school in 3:
		g.setup(22,271207,school,true)
		var enemy=g.n.gang0
		for i in 130:
			var hp=enemy.hp
			var r=g.p.rage
			g.step({"yaw":g.p.yaw,"rage":i==0})
			if enemy.hp!=hp or g.p.rage<r:
				print(school," t=",g.s.tick," move=",g.p.h_move," hp=",enemy.hp," rage=",g.p.rage)
		print("END ",g.s.combat_log)
		if enemy.hp>=enemy.max_hp or g.p.rage>=100.:failed+=1
	g.free()
	print("STRIKE failures=",failed)
	quit(failed)
