extends "res://core/system.gd"
## Stationary consignments can be found by sight or by asking somebody who actually saw them.
## The two search routes are independent of the bag coordinates. A failed way point cannot stall the patrol.
const ROOFS=[54.45,59.9,65.35]
const WEST_ROUTE=[
	[52,39],[51,33],[53,23],[53,16],[67,16],[81,16],[94,9],[94,12],[107,39],
	[73,41],[73,48,8],[72,40],[60,40],[48,55],[48,68],[48,61],[48,68],
	[33,42],[33,48,8],[28,39],[28,32,8],[26,39],[28,33],[28,26],[40,38],[40,36,3],
	[40,31,8],[13,40],[8,42],[0,40],[4,21],[16,16,4],[28,10],[42,8],[54,8],
	# Secondary sweep follows the south quay, west boundary and the lane under the training roofs.
	[46,-17],[31,-18],[1,-22],[-14,-22],[-12,7],[-10,40],[-13,70],[11,81],[26,90],[45,90],
	[24,90],[21,105],[-8,115],[-11,151],[-11,175],[19,177],[32,155],[23,125],[31,98],[47,95],[52,72]]
const EAST_ROUTE=[
	[52,58],[53,74],[47,96],[29,100],[47,121],[47,169],[72,169],[108,172],[145,174],[177,179],[170,163],
	[176,115],[145,128],[125,148],[111,154],[121,141],
	[117,141,4],[113,141,6],[109,141,9],[105,141,11],[101,141,13],[97,141,15],[92,141,15],[85,141,15],
	[91,141,15],[97,141,15],[103,141,15],[109,141,12],[115,141,8],[121,141],[131,135],[125,116],
	[114,121,2],[114,116,2],[114,111,2],[94,109],[75,96],[105,75],[151,53],[151,68],[151,88],[150,52],
	[127,20],[150,20],[175,20],[139,1],[139,-12],[139,1],[156,-1],[162,-26],[175,-28],[143,-30],[139,-27,4],[119,-26],[105,-16],[83,16],[75,40],[54,41]]
func witnesses():
	var b=s.bag
	if b.status!="ground" or b.stationary<.4 or s.tick%20!=0:return
	for a in n.values():
		if a.role in ["escort","thief","soldier","brawler","patient","receiver","bandit","fake","friend"]:continue
		if a.pos.distance_squared_to(b.pos)>324.:continue
		if g.law.sees_bag(a):
			a.known_bag=[b.id,b.v,b.pos,s.time]
func ask_witness(a):
	if s.tick%20!=0 or a.get("seek_until",0.)>s.time:return
	for person in n.values():
		if not ready_person(person) or not person.has("known_bag") or person.pos.distance_squared_to(a.pos)>24.:continue
		var memory=person.known_bag
		if memory[0]!=s.journey or memory[1]!=s.bag.v or s.time-memory[3]>90.:continue
		if not land.clear(a.pos+UP*1.32,person.pos+UP*1.32):continue
		if a.get("last_witness","")==person.id and a.get("asked_at",0.)+18.>s.time:continue
		a.last_witness=person.id
		a.asked_at=s.time
		a.clue=memory[2]
		a.seek_until=s.time+6.6
		a.clue_age=0.
		a.intent="recover"
		face(a,a.clue)
		if close_to(a.pos,14.):info(person.title+"  ·  见过那袋银子，往这边找！",2.,1)
		log_it("问路",a.title+" 问过 "+person.title)
		return
# The street grid has water under the three high roofs. Resolve one physical
# gap at a time, including when a saved courier is returning with the bag.
func roof_index(v):
	if v.y<3.05 or v.y>4.15 or absf(v.z+58.)>1.94:return -1
	for j in range(ROOFS.size()):
		if absf(v.x-ROOFS[j])<=2.16:return j
	return -1
func leave_gallery(a,target,dt):
	var tile=roof_index(a.pos)
	if tile<0:return false
	var end=roof_index(target)
	if end==tile:return false
	# If the destination is not on a roof, descend on its side of the river.
	var final_tile=end if end>=0 else (2 if target.x>60. else 0)
	var edge=at(66.22 if tile==2 else 53.52,56.72)
	var landing=at(edge.x,54.58)
	if tile!=final_tile:
		var stride=1 if final_tile>tile else -1
		edge=at(ROOFS[tile]+stride*1.59,58.)
		landing=at(ROOFS[tile+stride]-stride*1.59,58.)
		landing.y=land.ground(landing,4.1)[0]
	if dist(a.pos,edge)>.138:
		g.people.direct(a,edge,3.25,dt)
	elif a.climb_at<=0.:
		a.path=PackedVector2Array()
		a.nav_rev=-1
		a.refresh=0.
		g.people.jump_to(a,landing)
	return true
func move_to(a,dest,dt):
	if a.pos.y>=3. and leave_gallery(a,dest,dt):return
	var people=g.people
	if land.named.island.within(dest,.18) and not land.named.island.within(a.pos,.24):
		var dock=at(50.9 if a.pos.x<60. else 71.66,117.9)
		if dist(a.pos,dock)<.72:a.isle_exit=0
		else:people.go(a,dock,4.2,dt,.39)
		return
	if a.pos.x>80. and a.pos.x<122. and absf(a.pos.z+141.)<1.3 and absf(dest.z+141.)<.05:
		if people.direct(a,dest,4.26,dt):return
	if a.pos.y<dest.y-.51:
		if people.rooftop(a,dest,dt):return
		var distance=a.pos.distance_to(dest)
		if distance<6.4 and land.fits(dest,.19,1.43) and a.climb_at<=0.:
			people.jump_to(a,dest)
			return
		# The front lip of a raised deck blocks the street path even if the
		# objective is visible on top. Step onto the accessible edge first.
		if distance<12. and a.climb_at<=0.:
			var ahead=flat(dest-a.pos).normalized()
			var near=a.pos+ahead*2.3
			var tile=land.ground(near,a.pos.y+1.67)
			near.y=tile[0]
			if tile[1] in ["wood","crate","step","stone"] and near.y>a.pos.y+.42 and land.fits(near,.22,1.43) and land.clear(a.pos+UP*1.55,near+UP*1.15):
				people.jump_to(a,near)
				return
	var d=dist(a.pos,dest)
	var same_level=a.pos.y>1.38 and dest.y>1.38 and absf(dest.y-a.pos.y)<2.4
	if (same_level or d<7.95) and (a.pos.y>.37 or dest.y>.52) and people.direct(a,dest,4.26,dt):return
	people.go(a,dest,4.38,dt,.59)
func sweep(a,dt):
	if a.get("search_id",-1)!=s.journey:
		a.search_id=s.journey
		a.way=0
		a.way_start=s.time
		a.way_best=INF
		a.way_wait=0.
		a.intent="search"
	var path=WEST_ROUTE if a.id=="esc1" else EAST_ROUTE
	var point=path[a.way%path.size()]
	var target=at(point[0],point[1])
	var ht=point[2] if point.size()==3 else .34
	target.y=land.ground(target,ht)[0]
	var r=a.pos.distance_to(target)
	if r<a.way_best-.67:
		a.way_best=r
		a.way_start=s.time
	if r<1.13:a.way_wait+=dt
	else:move_to(a,target,dt)
	a.face=yaw_dir(s.time*4.85+a.order)
	if a.way_wait>1.24 or s.time-a.way_start>5.83:
		a.way+=1
		a.way_start=s.time
		a.way_best=INF
		a.way_wait=0.
		a.path=PackedVector2Array()
		a.refresh=0.
