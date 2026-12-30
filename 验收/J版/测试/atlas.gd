extends SceneTree
func _init():
	var plan=preload("res://world/land.gd").new()
	var kinds={}
	var props={}
	var village=0
	for b in plan.blocks:
		kinds[b.kind]=kinds.get(b.kind,0)+1
		if b.kind=="house" and b.key.begins_with("j_"):village+=1
	for a in plan.decorations:props[a[0]]=props.get(a[0],0)+1
	print("terrain ",plan.WEST," ",plan.EAST," ",plan.SOUTH," ",plan.NORTH)
	print("collision ",plan.blocks.size()," blocks ",kinds)
	print("new housing blocks ",village," markers=",plan.signs.size()," lights=",plan.lanterns.size())
	print("dressing ",props)
	quit()
