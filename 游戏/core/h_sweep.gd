extends RefCounted
## Current and previous endpoints come from the very same joints used by the stage.
## Subdivide large angular changes to keep the chord error under the narrowest capsule.
const Pose=preload("res://view/h_pose.gd")
const UP=Vector3.UP
const BODY=[["chest",.95,1.39,.32],["head",1.47,1.63,.205],["hip",.64,.92,.285],["leg",.11,.6,.225]]

static func sample(earlier,current):
	var steps=clampi(ceili(maxf(current[0].distance_to(earlier[0]),current[1].distance_to(earlier[1]))/.14),1,16)
	var result=[]
	for i in range(1,steps+1):
		var t=float(i)/steps
		result.append([earlier[0].lerp(current[0],t),earlier[1].lerp(current[1],t)])
	return result

static func body(line,feet,radius):
	var hit=[]
	var best=INF
	var best_depth=-INF
	for zone in BODY:
		var pts=Geometry3D.get_closest_points_between_segments(line[0],line[1],feet+UP*zone[1],feet+UP*zone[2])
		var reach=zone[3]+radius
		var gap=pts[0].distance_squared_to(pts[1])
		if gap>reach*reach:continue
		var t=pts[0].distance_squared_to(line[0])
		# A horizontal blade can intersect the neck and upper chest at the same
		# point. Prefer the deeper contact so table order never masks head recoil.
		var depth=reach*reach-gap
		if t<best or (t==best and depth>best_depth):
			best=t
			best_depth=depth
			hit=[zone[0],pts[0]]
	return hit

static func edge_cross(left,right,tolerance):
	var pts=Geometry3D.get_closest_points_between_segments(left[0],left[1],right[0],right[1])
	if pts[0].distance_squared_to(pts[1])>tolerance*tolerance:return null
	return (pts[0]+pts[1])*.5

static func shield(a,line):
	var side=a.face.cross(UP)
	var center=a.pos+a.face*.38+UP*(.94+a.get("launch",.0))
	var start=line[0]-center
	var step=line[1]-line[0]
	var approach=step.dot(a.face)
	var t=0. if absf(approach)<.001 else clampf(-start.dot(a.face)/approach,0.,1.)
	var q=start+step*t
	if absf(q.dot(a.face))>.16 or absf(q.dot(side))>.57 or absf(q.y)>.8:return null
	return center+q

static func vs_enemy(a,hero,lines,attacking):
	var feet=a.pos+UP*a.get("launch",.0)
	var radius=[.102,.165,.134][hero.school_h]
	var front=a.face.dot((hero.pos-feet).slide(UP).normalized())>=.5
	var guard=a.guard and a.disarm<=0. and front
	var clash=attacking and a.attack not in ["arrow","fist","bash"] and a.disarm<=0.
	var blade=Pose.enemy(a,a.atk_t+1./60.) if clash else []
	for i in range(lines.size()):
		var line=lines[i]
		if guard and a.weapon=="shield":
			var impact=shield(a,line)
			if impact!=null:return [i,"guard",impact]
		if clash:
			var edge=edge_cross(line,blade,.235 if hero.h_move=="S14" else .15)
			if edge!=null:return [i,"clash",edge]
		var hit=body(line,feet,radius)
		if hit:
			if guard and a.weapon!="shield" and hit[1].y>feet.y+.38:return [i,"guard",hit[1]]
			return [i,hit[0],hit[1]]
	return []

static func enemy_line(a,loc,advance=0.):
	if a.attack in ["cut","cleave","stab","thrust"]:
		var prev=Pose.enemy(a,a.atk_t+advance-1./60.)
		var curr=Pose.enemy(a,a.atk_t+advance)
		# The inside of the forearm must not leave a safe zone at very close range.
		for line in sample(prev,curr):
			line[0]=a.pos+UP*1.17+(line[0]-a.pos-UP*1.17)*.3
			var hit=body(line,loc,.15)
			if hit:return hit
	else:
		var hand=a.pos+UP*1.12
		return body([hand,hand+a.aim*(1.56 if a.attack=="bash" else 1.29)],loc,.32)
	return []

