extends "res://core/system.gd"
## The only writer of bag ownership, journey receipts and moving platforms.
const THROW_ORIGIN=1.35
const RAD=.12
const TRUCK_STOP=Vector3(81,.9,-16.)
const CRATE=Vector3(110,0,-40)
const GUILD_BOX=Vector3(5.6,0,-40)
const HIGH_STOP=Vector3(53,0,-16)
const FENCE=Vector3(94,0,-12)
var requests=[]
var handovers=[]
var scheduled_unload=false
var halted=false
func receipt_point():return GUILD_BOX if s.cart.rev else CRATE
func receipt_label():return "西镖局" if s.cart.rev else "东码头"
func receipt_marker():return "guild_box" if s.cart.rev else "delivery"
func begin():
	s.journey+=1
	s.next_cart=0.
	s.depart=15.
	var rev=s.journey%2==0
	var south=s.switch_route and not s.flood
	var nodes=[at(8,40),at(107.65,40)]
	if south:nodes=[at(8,40),at(52.95,40),at(52.95,37.8),at(54.5,37.8),at(54.5,16),at(81,16),at(81,26),at(91,26),at(91,40),at(107.65,40)]
	if rev:nodes.reverse()
	var dir=Vector3.LEFT if rev else Vector3.RIGHT
	s.cart={"t":-15.,"pos":nodes[0],"dir":dir,"moving":false,"nodes":nodes,"node":1,"rev":rev,"south":south,
		"stuck":0.,"passed":false,"ambush":false,"speed":0.,"gone":false,"helped":false,"civilian":false,
		"recognized":false,"returned":false,"hero_handoff":false,"original":true,"tied":0.,"stolen":false,"thief_first":false,
		"hero_first":false,"recovered":false,"arrived":false,"search_time":0.,"agent":"","route":"南栈道" if south else "白石桥"}
	s.bag={"id":s.journey,"status":"sealed","owner":"cart","v":0,"pos":nodes[0]-dir*.9+UP*1.26,
		"vel":Vector3.ZERO,"local":Vector3.ZERO,"safe":nodes[0],"stationary":0.,"life":0.,"water":0.,"sealed":false}
	s.truck={"pos":at(45.55,32.6),"dir":Vector3.RIGHT,"speed":0.,"gone":false,"arrived":false}
	s.block={"pos":at(54.84,43.83),"vel":Vector3.ZERO,"force":"none","moved":false}
	if s.ferry.is_empty():s.ferry={"pos":at(58.,103.),"dir":Vector3.FORWARD,"speed":0.,"timer":0.}
	if s.skiff.is_empty():s.skiff={"pos":at(65.6,127.),"dir":Vector3.BACK,"speed":0.}
	for id in ["esc1","esc2","thief"]:
		if not n.has(id):continue
		var a=n[id]
		a.pos=nodes[0]+dir*(2.33 if id=="esc1" else -2.23)+Vector3.BACK*(.86 if id=="esc1" else -.86)
		a.face=dir
		a.active=true
		a.hp=a.max_hp
		a.down=0.
		a.stun=0.
		a.intent="watch"
		a.clue=Vector3.INF
		a.clue_age=0.
		a.recognition=0.
		a.seek_until=0.
		a.erase("isle_exit")
		a.erase("swimming")
		a.leap=0.
		a.climb_at=0.
		a.path=PackedVector2Array()
		if id=="thief":
			a.pos=at(56.8,41.1) if rev else at(52,42.2)
			a.face=-dir
			if south:a.pos=at(63,16.6)
			if s.scene==1:a.active=false
	if s.journey>1:
		log_it("出镖","第 %d 趟  ·  %s"%[s.journey,s.cart.route])
		if s.trust>0:info("镖局来信  ·  下一趟走"+s.cart.route)
func recover():
	if s.bag.status=="truck" and s.truck.gone:unload()
	if s.bag.status=="hand" and not (s.bag.owner=="hero" or n.has(s.bag.owner)):
		switch_to("ground","",s.bag.safe+UP*RAD)
	if s.bag.status=="done":s.bag.owner=""
func bag_label(status,owner):
	if status=="hand":
		return ("你" if owner=="hero" else n[owner].title)+"提袋"
	return {"air":"抛出","float":"漂浮","sealed":"镖车封存","truck":"货车","ground":"落地","done":"已交割"}.get(status,status)
func switch_to(status,owner,pos):
	var b=s.bag
	if b.status=="done":return false
	var prev=bag_label(b.status,b.owner)
	b.v+=1
	b.status=status
	b.owner=owner
	b.pos=pos
	b.life=0.
	b.stationary=0.
	b.vel=Vector3.ZERO
	s.cart.tied=0.
	log_it("银袋","%d.%d  %s → %s"%[b.id,b.v,prev,bag_label(status,owner)])
	return true
func tail():
	return s.cart.pos-s.cart.dir*.90
func carry_point(a):
	var side=Vector3(-a.face.z,0.,a.face.x)
	return a.pos+a.face*.22+side*.425+UP*(.875 if a.id=="hero" else .92)
func deck(v,ceiling):
	if ceiling>=.9 and not s.truck.gone and truck_inside(v,.05):return [.9,"truck",-2]
	if not s.cart.gone and ceiling>=1.12 and absf(v.x-s.cart.pos.x)<1.52 and absf(v.z-s.cart.pos.z)<.98:return [1.12,"cart",-2]
	if s.passage.on and ceiling>=land.water_h+.65 and absf(v.x-s.passage.pos.x)<2.19 and absf(v.z-s.passage.pos.z)<1.17:
		return [land.water_h+.65,"passage",-2]
	for key in ["ferry","skiff","fire_pos"]:
		if key=="fire_pos" and s.fire==3:continue
		var q=s.fire_pos if key=="fire_pos" else s[key].pos
		var ht=land.water_h+(.98 if key=="ferry" else .65)
		var large=key=="ferry"
		if ht<=ceiling and absf(v.x-q.x)<(1.64 if large else 1.21) and absf(v.z-q.z)<(3.62 if large else 2.28):return [ht,key,-2]
	return [-999.,"",-1]
func truck_inside(v,pad=0.,forecast_steps=0):
	var location=s.truck.pos
	var direction=s.truck.dir
	if forecast_steps>0:
		# A ball released on the next step must meet the deck at the future
		# collision time. Previewing never advances the truck or bag.
		var when=s.cart.t+forecast_steps*STEP
		var predicted=truck_at(when)
		var stop=s.truck.get("west_stop",false) or (s.flood and location.x<=53.01 and predicted[0].z>=-16.001)
		if when>=(47.12 if stop else 61.25):return false
		location=HIGH_STOP if stop else predicted[0]
		direction=Vector3.BACK if stop else predicted[1]
	var d=v-location
	if absf(direction.x)>.5:return absf(d.x)<1.5+pad and absf(d.z)<1.+pad
	return absf(d.z)<1.5+pad and absf(d.x)<1.+pad
func truck_at(t):
	var time=maxf(0.,t-31.275)
	var a=45.55+time*2.
	if a<=53.:return [at(a,32.6),Vector3.RIGHT,2. if time>0. else 0.]
	if a-53.<16.6:return [at(53.,32.6-a+53.),Vector3.BACK,2.]
	return [at(minf(81.,a-16.6),16.),Vector3.RIGHT,0. if a>=97.6 else 2.]
func attach(key,delta):
	if p.station==key and p.ground:
		var v=p.pos+delta
		if land.fits(v,.235,1.66):p.pos=v
		else:p.station=""
func high_water_detour():
	var c=s.cart
	# Already on the planks or on the receiving bank, finish this run. All others use the stone bridge.
	if not c.south or c.gone or c.arrived:return
	if not c.rev and c.pos.x>54.501:return
	if c.rev and c.pos.x<65.499:return
	var route=[c.pos]
	if c.rev:
		if c.pos.z> -26.02:
			if c.pos.x<81.02:
				route.append(at(81,16))
				route.append(at(81,26))
			route.append(at(91,26))
		if c.pos.z> -39.99:route.append(at(91,40))
		route.append(at(8,40))
	else:
		if c.pos.z> -37.81:
			route.append(at(54.5,37.8))
		if c.pos.z> -39.99:route.append(at(52.95,40))
		route.append(at(107.65,40))
	c.nodes=route
	c.node=1
	c.south=false
	c.route="白石桥"
	if c.ambush:c.passed=true
	if close_to(c.pos,45.) or s.trust>0:info("水涨封桥，这趟改走白石桥。",3.5,1)
	log_it("改道","南栈道水涨")
func move_truck():
	var truck=s.truck
	if truck.gone:return
	var old=truck.pos
	var move=truck_at(s.cart.t)
	if s.flood and old.x<=53.01 and move[0].z>=-16.001:truck.west_stop=true
	if truck.get("west_stop",false):move=[HIGH_STOP,Vector3.BACK,0.]
	truck.pos=move[0]
	truck.dir=move[1]
	truck.speed=move[2]
	attach("truck",truck.pos-old)
	if s.bag.status=="truck":
		s.bag.pos=truck.pos+truck.dir*s.bag.local.x+Vector3(-truck.dir.z,0,truck.dir.x)*s.bag.local.z+UP*1.02
	if truck.get("west_stop",false):
		truck.arrived=true
		if s.cart.t>=47.12:scheduled_unload=true
	elif truck.pos.x>=80.999:
		truck.arrived=true
		if s.cart.t>=61.25:scheduled_unload=true
func embark(west,who="hero"):
	if s.passage.on:return false
	var a=s.passage
	a.west=west
	a.on=true
	a.who=who
	a.pos=at(69.02 if west else 52.86,98.92)
	a.age=0.
	a.speed=4.75 if s.wages==0 else 5.8
	if who=="hero":
		p.pos=a.pos+UP*(land.water_h+.65)
		p.vel=Vector3.ZERO
		p.face=Vector3.LEFT if west else Vector3.RIGHT
		p.yaw=atan2(p.face.x,-p.face.z)
		p.pitch=.217
		p.wall=-1
		p.lock=""
		p.hang=false
		p.stealth=false
		g.motion.sample_floor()
		info("上船了，站稳等靠岸，也可以提前跳下。",2.5,1)
	else:
		n[who].face=Vector3.RIGHT
		n[who].pos=a.pos+UP*(land.water_h+.65)
	log_it("摆渡",who+("  向西" if west else "  向东"))
	sound("wood",a.pos)
	return true
func passage_step():
	var a=s.passage
	if not a.on:return
	var start=a.pos
	a.age+=STEP
	var goal=at(52.86 if a.west else 69.02,98.92)
	if a.age>.43:a.pos=a.pos.move_toward(goal,STEP*a.speed)
	attach("passage",a.pos-start)
	if a.who!="hero":n[a.who].pos=a.pos+UP*(land.water_h+.65)
	if a.pos.distance_squared_to(goal)<.002:
		a.on=false
		if p.station=="passage" and p.ground:
			p.pos=at(48.,97.4,.1) if a.west else at(73.,96.72,.08)
			p.vel=Vector3.ZERO
			g.motion.sample_floor()
			info("已到"+("西渡" if a.west else "东渡"),2.3,1)
		if a.who!="hero":n[a.who].pos=at(73.21,97.6,.08)
		sound("splash",a.pos)
		log_it("靠岸",a.who)
func boats():
	passage_step()
	var f=s.ferry
	if s.tick%98==0 and f.speed>1. and close_to(f.pos,22.):sound("splash",f.pos)
	if s.tick%133==0 and s.cart.speed>0. and not s.cart.gone and close_to(s.cart.pos,37.):sound("bell",s.cart.pos)
	var old=f.pos
	f.timer+=STEP
	var aboard=p.station=="ferry"
	var rush=1. if s.wages>=1 else .78
	f.speed=(3.6+s.wind*.83*f.dir.dot(Vector3.FORWARD))*rush
	if f.timer<2.:f.speed=0.
	if aboard and s.ferry_pass:f.speed*=.7
	f.pos+=f.dir*STEP*f.speed
	f.pos.x=62.85-4.4*cos((-f.pos.z-103.)*.153)
	if f.pos.z<=-162. or f.pos.z>=-101.:
		f.dir=-f.dir
		f.pos.z=clampf(f.pos.z,-161.98,-101.02)
		f.timer=0.
		if close_to(f.pos,30.):sound("bell",f.pos)
	attach("ferry",f.pos-old)
	var sk=s.skiff
	old=sk.pos
	sk.speed=.89+s.wind*.4
	sk.pos+=sk.dir*sk.speed*STEP
	sk.pos.x=53.75
	if sk.pos.z>=-105. or sk.pos.z<=-162.:
		sk.pos.z=clampf(sk.pos.z,-161.98,-105.02)
		sk.dir=-sk.dir
	attach("skiff",sk.pos-old)
	if s.fire_vel>0.:
		var d=Vector3.RIGHT*s.fire_vel*STEP
		s.fire_pos+=d
		attach("fire_pos",d)
		s.fire_vel=maxf(0.,s.fire_vel-1.42*STEP)
func push_block(dir,strength=5.,who="hero"):
	var b=s.block
	if who=="thief" and b.moved:return
	if who=="hero" and not s.cart.arrived:
		if absf(b.pos.x-s.cart.pos.x)<18. and (g.law.sees(n.esc1,p.pos,true) or g.law.sees(n.esc2,p.pos,true)):
			s.cart.helped=true
			log_it("相助","镖师亲见移车")
			info("镖师  ·  多谢让出这条道。",2.)
	b.vel=flat(dir).normalized()*strength
	b.force=who
	if who!="thief":b.moved=true
	sound("wood",b.pos)
	fx("dust",b.pos)
func block_step():
	var b=s.block
	if b.vel.length_squared()<.001:return
	var dest=b.pos+b.vel*STEP
	var t=land.ground(dest,.25)
	if (t[1]=="water" and b.force!="thief") or not land.fits(dest,.44,.86):
		b.vel=Vector3.ZERO
	else:
		dest.y=t[0]
		b.pos=dest
		b.vel=b.vel.move_toward(Vector3.ZERO,4.5*STEP)
	if b.force=="thief" and b.pos.z>=-40.01:
		b.pos.z=-40.
		b.vel=Vector3.ZERO
func vehicles():
	boats()
	block_step()
	scheduled_unload=false
	if s.scene==1:return
	if s.next_cart>0. and s.time>=s.next_cart:
		begin()
		return
	var c=s.cart
	var prev=c.t
	c.t+=STEP
	if prev<0. and c.t>=0.:
		sound("bell",c.pos)
		log_it("启程",str(c.route))
		if close_to(c.pos,44.) or s.trust>0:info("镖铃响了  ·  "+c.route,2.8,1)
	if s.flood:high_water_detour()
	move_truck()
	if c.t<0. or c.arrived or c.gone:return
	var old=c.pos
	if not c.ambush and (absf(c.pos.x-55.)<=18.01 or (c.rev and c.pos.x<=73.)):
		c.ambush=true
		if not c.south and ready_person(n.thief) and not s.block.moved and n.thief.pos.distance_to(s.block.pos)<5.:
			push_block(Vector3.BACK,6.85,"thief")
			if close_to(c.pos,31.):info("桥头的推车动了！",2.35)
	var dx=(s.block.pos-c.pos).dot(c.dir)
	var blocked=not c.south and absf(c.pos.z-s.block.pos.z)<1.56 and dx>=-.35 and dx<=2.05 and not c.passed
	c.speed=0.
	if blocked:
		c.stuck+=STEP
		if c.stuck<=STEP*1.1:
			log_it("堵车",str(c.t))
			if close_to(c.pos,28.):info("镖师  ·  护住车尾！",2.,2)
		if c.stuck>8. and c.stuck<8.+STEP*1.1:
			push_block(Vector3.FORWARD,5.8,"esc1")
		if c.stuck>16.:
			c.passed=true
			if s.bag.status=="sealed":
				switch_to("hand","esc2",n.esc2.pos)
				c.returned=true
	else:
		c.stuck=0.
		var target=c.nodes[c.node]
		c.dir=flat(target-c.pos).normalized()
		c.speed=1.6
		c.pos=c.pos.move_toward(target,STEP*c.speed)
		if c.pos.distance_squared_to(target)<.00001:
			c.node+=1
			if c.node>=c.nodes.size():
				c.arrived=true
				c.speed=0.
				if s.bag.status=="sealed":submit("auto","cart",s.bag.v)
	attach("cart",c.pos-old)
	if s.bag.status=="sealed":s.bag.pos=tail()+UP*1.26
func can_untie(v):
	return s.bag.status=="sealed" and not s.bag.sealed and not s.cart.arrived and s.cart.t>=0. and dist(v,tail())<=1.52 and absf(v.y-s.bag.pos.y)<1.6 and land.clear(v+UP*1.1,s.bag.pos)
func ask(who,version,untie=false):
	var a=p if who=="hero" else n[who]
	if a.down>0. or a.stun>0. or a.hp<=0:return
	var b=s.bag
	if version!=b.v or b.status=="done":return
	if untie:
		if not can_untie(a.pos) or (who=="thief" and s.cart.speed>=.5):return
	else:
		if not b.status in ["ground","truck"]:return
		if b.status=="truck" and s.truck.speed>.01 and (who!="hero" or p.station!="truck"):return
		if dist(a.pos,b.pos)>1.51 or absf(a.pos.y-b.pos.y)>1.6 or not land.clear(a.pos+UP*1.02,b.pos):return
	requests.append([dist(a.pos,b.pos),who,version,untie])
func submit(kind,who,version):
	handovers.append([kind,who,version])
func pickup(request):
	var b=s.bag
	var c=s.cart
	var who=request[1]
	var a=p if who=="hero" else n[who]
	if request[2]!=b.v or a.hp<=0. or a.down>0. or a.stun>0.:return false
	if who=="hero" and (p.load!="" or p.ride):return false
	if request[3]:
		if not can_untie(a.pos):return false
		c.original=false
		c.stolen=true
		c.thief_first=who=="thief"
		c.hero_first=who=="hero"
		if who=="hero":
			for id in ["esc1","esc2","thief"]:
				n[id].cool=maxf(.78,n[id].cool)
			g.law.incident("robbery",p.pos,1)
			
		else:
			if close_to(a.pos,30.):info("劫匪抢走了银袋，往南巷去了！",3.8,2)
			g.law.noise(a.pos,12.,"theft")
	elif who=="hero" and c.thief_first and not c.returned:
		c.recovered=true
		g.law.incident("mistake",p.pos,1)
	if who in ["esc1","esc2"]:
		b.sealed=true
		c.returned=true
	if who=="hero":
		info("提袋  ·  轻按放下，长按瞄准。负重只能短跳。",3.8,1)
		p.hang=false
		g.motion.stop_wall()
	if who=="thief":n.thief.intent="escape"
	switch_to("hand",who,carry_point(a))
	b.safe=a.pos
	sound("coin",a.pos)
	return true
func drop(who,forced=false):
	if s.bag.status!="hand" or s.bag.owner!=who:return
	var a=p if who=="hero" else n[who]
	var point=a.pos+UP*1.03+a.face*.31
	if not land.clear(a.pos+UP,point):point=a.pos+UP
	switch_to("air","",point)
	s.bag.vel=a.face*(1.35 if forced else .52)+UP*(1.26 if forced else 0.)
	if forced:info("银袋脱手",2.,2)
	if who=="hero":
		p.aim=0.
		p.use=0.
func launch(v:Vector3):
	if not g.bag_held():return false
	var start=p.pos+UP*THROW_ORIGIN
	switch_to("air","",start)
	s.bag.vel=v
	s.bag.safe=p.pos if not land.is_river(p.pos) else p.safe
	p.aim=0.
	p.throw=.33
	sound("evade",p.pos)
	log_it("抛袋","车程 %.3f  %s"%( [s.cart.t,str(start)] ))
	return true
func aim_velocity():
	var power=clampf(p.aim/.58,.45,1.)
	return g.forward()*g.tune.throw_speed*cos(g.tune.throw_angle)*power+UP*g.tune.throw_speed*sin(g.tune.throw_angle)*power
func collision(start:Vector3,next:Vector3,vel:Vector3,forecast_steps=0):
	# Sphere path is substepped to less than a diameter. Top contact requires crossing the bed from above.
	var bottom=next.y-RAD
	var old_bottom=start.y-RAD
	if not s.truck.gone and vel.y<0. and old_bottom>=.89999 and bottom<=.9 and truck_inside(next,-.035,forecast_steps):
		return ["truck",Vector3(next.x,1.02,next.z)]
	for b in land.near(next):
		if not b.on or b.lo>next.y+RAD or b.h+b.rise<bottom or not b.within(next,RAD):continue
		var y=b.level(next)
		if y<bottom:continue
		if old_bottom>=y-.015 and vel.y<0.:
			return ["ground",Vector3(next.x,y+RAD+.004,next.z)]
		if start.y+RAD<=b.lo+.01 and vel.y>0.:
			return ["bounce",start,Vector3.DOWN]
		return ["bounce",start,b.normal(start)]
	if land.is_river(next):
		if bottom<=land.water_h:return ["water",Vector3(next.x,land.water_h+RAD,next.z)]
	elif bottom<=0.:return ["ground",Vector3(next.x,RAD,next.z)]
	if next.x<land.WEST+.5 or next.x>land.EAST-.5 or next.z< -land.NORTH+.5 or next.z> -land.SOUTH-.5:return ["safe",s.bag.safe+UP*RAD]
	return []
func predict():
	return projection().points
func projection():
	var contact=""
	var pts=PackedVector3Array()
	var v=aim_velocity()
	var a=p.pos+UP*THROW_ORIGIN
	pts.append(a)
	for i in range(180):
		var q=a+v*STEP-UP*(.5*GRAVITY*STEP*STEP)
		v.y-=GRAVITY*STEP
		# Release happens on the next tick, the first air step one tick later.
		var hit=collision(a,q,v,i+2)
		if not hit.is_empty():
			contact=hit[0]
			pts.append(hit[1])
			break
		if i%3==0:pts.append(q)
		a=q
	return {"points":pts,"contact":contact}
func throw_lesson():
	# Only trial 12 uses the calibrated aiming aid. Compensate for a small
	# shift in heading by following the projected meeting point on the deck.
	var dir=g.forward()
	var aligned=dir.dot(Vector3.BACK)>.995
	var in_place=dist(p.pos,at(51,39))<.48 and p.ground and absf(p.pos.y)<.04
	var still=flat(p.vel).length()<.08 and p.stun<=0. and p.down<=0.
	var center=33.18
	if aligned and in_place:
		var rise=g.tune.throw_speed*sin(g.tune.throw_angle)
		var flight=(rise+sqrt(rise*rise+2.*GRAVITY*(p.pos.y+THROW_ORIGIN-RAD-.9)))/GRAVITY
		var reach=ceili(flight/STEP)*STEP*g.tune.throw_speed*cos(g.tune.throw_angle)
		center+=(p.pos.x-51.+dir.x*reach)/2.
	var remaining=center-s.cart.t
	var charged=p.aim>=.58
	var ready=in_place and aligned and still and charged
	var go=ready and absf(remaining)<.39 and projection().contact=="truck"
	return {"center":center,"remaining":remaining,"charged":charged,"aligned":aligned,
		"place":in_place,"still":still,"go":go}
func fly():
	var b=s.bag
	var a=b.pos
	var q=a+b.vel*STEP-UP*(.5*GRAVITY*STEP*STEP)
	b.vel.y-=GRAVITY*STEP
	var impact=collision(a,q,b.vel)
	if impact.is_empty():
		b.pos=q
		if b.life>4.:rescue_bag()
		return
	var pos=impact[1]
	match impact[0]:
		"truck":
			switch_to("truck","truck",pos)
			var d=pos-s.truck.pos
			b.local=Vector3(d.dot(s.truck.dir),0,d.dot(Vector3(-s.truck.dir.z,0,s.truck.dir.x)))
			sound("wood",pos)
			fx("gold",pos)
			if close_to(pos,40.):info("银袋落上货车，水涨改在栈桥西头卸货。" if s.flood and s.truck.pos.x<=53. else "银袋落上了货车，卸货点在南栈道东头。",4.,1)
			if s.scene==12:g.done("隔墙飞银  ·  落袋入车")
		"ground","safe":
			if not land.fits(pos-UP*RAD,.11,.17):pos=a
			switch_to("ground","",pos)
			b.safe=pos-UP*RAD
			sound("metal",pos)
		"water":
			switch_to("float","",pos)
			fx("splash",pos)
			sound("splash",pos)
			if close_to(pos,30.):info("银袋入水，正在漂回原岸。")
		"bounce":
			b.pos=pos+impact[2]*.025
			b.vel=b.vel.bounce(impact[2])*.46
			sound("metal",pos)
			if b.life>3.2:rescue_bag()
	g.law.noise(pos,12.,"bag")
func rescue_bag():
	var pos=s.bag.safe
	if land.is_river(pos) or not land.fits(pos,.14,.22):
		var xx=52. if pos.x<60. else 68.
		if -pos.z>84:xx=47. if pos.x<60. else 73.
		var nav=land.nav_point(at(xx,-pos.z))
		pos=Vector3(nav.x,0.,nav.y)
	switch_to("ground","",pos+UP*RAD)
	fx("gold",s.bag.pos)
	log_it("搁浅",pos)
func objects():
	var b=s.bag
	b.life+=STEP
	if b.status=="hand":
		var owner=p if b.owner=="hero" else n[b.owner]
		b.pos=carry_point(owner)
		if not land.is_river(owner.pos) and owner.pos.y<.32 and land.fits(owner.pos,.12,.34):b.safe=owner.pos
		if owner.down>0. or owner.hp<=0.:drop(b.owner,true)
	elif b.status=="air":fly()
	elif b.status=="float" and b.life>1.9:rescue_bag()
	elif b.status=="truck":
		if s.truck.speed<=.01:b.stationary+=STEP
	elif b.status=="ground":
		var floor_at=land.ground(b.pos,b.pos.y+.055,.115)
		if floor_at[1]=="water" or b.pos.y>floor_at[0]+.234:
			switch_to("air","",b.pos)
			return
		b.stationary+=STEP
		if b.stationary>45.:s.cart.search_time+=STEP
	if g.bag_held() and p.stun<=0. and p.down<=0.:
		if g.hit("toss"):p.aim_cancel=false
		if g.held("toss") and not p.aim_cancel:p.aim+=STEP
		if g.hit("guard") and p.aim>0.:
			p.aim=0.
			p.aim_cancel=true
			info("已收势",1.3)
		if g.lift("toss") and not p.aim_cancel:
			if p.aim<.18:drop("hero")
			else:launch(aim_velocity())
	else:p.aim=0.
func unload():
	var stop=HIGH_STOP if s.truck.get("west_stop",false) else TRUCK_STOP-UP*.9
	if s.bag.status=="truck":
		switch_to("ground","",stop+UP*RAD)
		s.bag.safe=stop
	if p.station=="truck":p.station=""
	s.truck.gone=true
	log_it("卸车","南栈道西" if s.truck.get("west_stop",false) else "南栈道东")
func resolve():
	if scheduled_unload and not s.truck.gone:unload()
	if requests.size()>1:
		requests.sort_custom(func(a,b):return a[1]<b[1] if is_equal_approx(a[0],b[0]) else a[0]<b[0])
	for req in requests:
		if pickup(req):break
	requests.clear()
	for query in handovers:
		if deliver(query[0],query[1],query[2]):break
	handovers.clear()
func deliver(action,who,v):
	var b=s.bag
	if b.status=="done" or v!=b.v or s.deals.has(b.id):return false
	if action=="auto":
		if who!="cart" or b.status!="sealed" or not s.cart.arrived:return false
		return finish("legal","cart")
	if b.status!="hand" or b.owner!=who:return false
	var actor=p if who=="hero" else n[who]
	if actor.down>0. or actor.stun>0. or actor.hp<=0.:return false
	if action in ["esc1","esc2"]:
		if who!="hero" or not ready_person(n[action]) or actor.pos.distance_to(n[action].pos)>2.4 or not clear_to(n[action].pos):return false
		b.sealed=true
		s.cart.returned=true
		s.cart.hero_handoff=true
		switch_to("hand",action,carry_point(n[action]))
		g.law.clear_mistake()
		info("封签已贴  ·  镖师会送到"+receipt_label()+"再结算。",3.5,1)
		return true
	if action=="sell" and actor.pos.z<=-10.39 and actor.pos.distance_to(FENCE)<=2.6 and land.clear(actor.pos+UP,FENCE+UP):
		if who=="hero" and g.law.guard_sight():
			info("接应人  ·  先甩掉看着你的官差。")
			return false
		return finish("sale",who)
	if action=="legal" and actor.pos.distance_to(receipt_point())<=2.35 and land.clear(actor.pos+UP*1.25,receipt_point()+UP*1.13):
		return finish("legal",who)
	return false
func finish(result,who):
	var c=s.cart
	var b=s.bag
	if s.deals.has(b.id) or b.status=="done":return false
	var gain=0
	var respect=0
	# A sealed bag may have been found by an escort. Only a completed delivery
	# or a witnessed handoff counts as the player returning the silver.
	var by_hero=result=="legal" and (who=="hero" or c.get("hero_handoff",false))
	var title="镖银如期送达"
	if result=="sale":
		title="劫匪交货，南仓收银"
		if who=="hero":
			title="南仓私卖"
			gain=g.tune.reward_sale
			if c.recognized:respect=-2
			s.underworld+=1
			s.back_street=true
	elif c.hero_first:
		title="自劫自还，抵了货损" if by_hero else "镖师夺回，货已送达"
	elif c.thief_first and by_hero:
		title="失镖追回"
		gain=g.tune.reward_save
		respect=1
		g.law.clear_mistake()
	elif c.original and c.helped and not c.civilian:
		title="无伤护镖"
		gain=g.tune.reward_guard
		respect=1
	elif c.thief_first:title="镖师自行寻回"
	var together=s.aid_trip==s.journey
	if together:
		s.aid_trip=0
		if result=="legal" and not c.hero_first:g.goal("兄弟同镖  ·  银货两清")
		log_it("同行","陆衡已回醉月楼")
	s.deals[b.id]={"result":result,"who":who,"amount":gain,"title":title,"tick":s.tick,"day":s.day,
		"route":c.route,"rev":c.rev,"recognized":c.recognized,"first":"hero" if c.hero_first else ("thief" if c.thief_first else "cart"),
		"trust":clampi(s.trust+respect,-3,3)-s.trust,"together":together,"returned_by_hero":by_hero}
	switch_to("done","",FENCE if result=="sale" else receipt_point())
	c.gone=true
	if gain>0:g.pay(gain,title)
	elif close_to(c.pos,48.) or c.hero_first or s.scene==11:info(title,3.5,1)
	if respect:g.trust(respect,title)
	if gain>0:g.goal(title)
	if s.scene==11:g.done("白石桥  ·  "+title)
	s.recent.append(c.stolen or result=="sale")
	if s.recent.size()>3:s.recent.pop_front()
	if c.stolen or result=="sale":s.safe_runs=0
	else:s.safe_runs+=1
	if s.recent.count(true)>=2:s.switch_route=true
	if s.safe_runs>=2:s.switch_route=false
	s.supply=clampi(s.supply+(1 if result=="legal" else -1),0,8)
	s.next_cart=s.time+52.
	log_it("收据","%d %s  %+d"%[b.id,title,gain])
	if s.scene==0:g.need_save=true
	return true
