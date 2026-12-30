extends "res://core/system.gd"
## 正向蹬墙与横跑共用墙编号、蹬离窗口和轻功槽。曲线的起落点随角色存档。
const SHELL=.285
const TURN_OVER=.32
const FOOT_TIME=1./6.
const PUSH_OFF=.09

# Static collision and living bodies must both leave room for the climber.
func landing_free(q:Vector3)->bool:
	for a in n.values():
		if not a.active or a.hp<=0. or a.down>0.:continue
		if absf(a.pos.y-q.y)>.78 or absf(a.pos.x-q.x)>.57 or absf(a.pos.z-q.z)>.57:continue
		if Vector2(a.pos.x-q.x,a.pos.z-q.z).length_squared()<.57*.57:return false
	return true

func start_ascent(b,normal:Vector3)->bool:
	if b.kind not in ["house","wall","parapet"] or p.wall_grace>0. or p.turn>0.:return false
	# Recover launch speed too, so simply running off a roof cannot trigger it.
	if p.vel.y+GRAVITY*p.air_time<4. or p.air_time>.81 or p.pos.y<p.jump_start.y-.12:return false
	var edge=p.pos-normal*b.bounds_dist(p.pos)
	var depth=b.w if normal.x!=0. else b.d
	var landing=edge-normal*minf(depth*.5,.55)
	if not b.within(landing):return false
	landing.y=b.h
	# A hall's wall is thinner than the player. Its far (inside) face must never
	# become an exit through the ceiling. Resolve only its outside eave here.
	for tile in land.near(landing):
		if not tile.on or tile.kind!="roof" or not tile.within(landing) or absf(tile.lo-b.h)>.31:continue
		var overhang=(tile.pos-edge).dot(normal)+.5*(tile.w if normal.x!=0. else tile.d)
		if overhang>.39:return false
		landing=edge-normal*.55
		landing.y=tile.level(landing)
		break
	var height=landing.y-p.pos.y
	if height>7.5 or height<.35:return false
	var cost=ceili(8.+height*3.)
	if p.energy<cost:
		g.fail_reason="轻功不足"
		return false
	if not land.fits(landing,SHELL,1.71) or not landing_free(landing):
		g.fail_reason="檐上受阻"
		return false
	p.energy-=cost
	p.ascent=true
	p.wall=b.id
	p.wall_norm=normal
	p.wall_time=0.
	p.wall_count+=1
	p.wall_origin=p.pos
	p.crown=0.
	p.ledge=landing
	p.coyote=0.
	p.jump_buf=0.
	p.face=-normal
	p.push=Vector3.ZERO
	p.vel=Vector3.ZERO
	g.fail_reason=""
	g.fight.stat("直上")
	log_it("直上",b.key)
	return true

# Feet drive upward in short impulses, push out around the eave, then arc in.
# The outside radius includes both the projecting tiles and the player's body.
func ascent_step()->bool:
	var wall=land.blocks[p.wall]
	var origin=p.wall_origin
	var normal=p.wall_norm
	var height=p.ledge.y-origin.y
	var lift=maxf(.15,height/(9.8 if p.flight==2 else 8.))
	var clearance=SHELL+(.41 if p.ledge.y>wall.h+.01 else .035)
	var gap=wall.bounds_dist(origin)
	# Under a low roof we must first step back from the wall. Higher roofs
	# have enough room for that same motion during the first upward step.
	var delay=PUSH_OFF if wall.h-origin.y<2.65 and gap<clearance else 0.
	var before=p.wall_time
	p.wall_time+=STEP
	var t=clampf((p.wall_time-delay)/lift,0.,1.)
	var crown=clampf((p.wall_time-delay-lift)/TURN_OVER,0.,1.)
	var beat=p.wall_time/FOOT_TIME
	var toe=origin+normal*(clearance-gap)*smoothstep(0.,PUSH_OFF,p.wall_time)
	toe.y=origin.y+(height+.05)*t+sin(beat*TAU)*.034*sin(PI*t)
	var next=toe.lerp(p.ledge,smoothstep(0.,1.,crown))
	next.y+=sin(PI*crown)*.37
	if not wall.on or not land.fits(next,SHELL-.005,1.71) or (crown>0. and not landing_free(p.ledge)):
		g.fail_reason="檐上受阻"
		return false
	p.crown=crown
	p.face=-normal
	p.vel=(next-p.pos)/STEP
	p.pos=next
	p.air_time+=STEP
	if t<1. and (before==0. or floori(beat)>floori(before/FOOT_TIME)):
		sound("wall",p.pos)
		fx("dust",p.pos-normal*SHELL,normal)
	if crown>0. and before<=delay+lift:
		sound("kick",p.pos)
		fx("wind",p.pos,p.face)
	return true
