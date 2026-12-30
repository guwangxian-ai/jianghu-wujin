extends "res://core/vertical.gd"
## Fixed-step swept character. Velocities in world metres per second, .y is vertical.
const R=SHELL
const DT=1./60.
func sample_floor():
	var tile=surface(p.pos,p.pos.y+.35)
	p.under=tile[2]
	p.ground=tile[1]!="water" and absf(tile[0]-p.pos.y)<.36
	p.swim=tile[1]=="water" and p.pos.y<=tile[0]+.015
	if p.ground:
		p.pos.y=tile[0]
		p.surface=tile[1]
		p.station=tile[1] if tile[2]==-2 else ""
	else:p.station=""
func surface(v:Vector3,ceiling:float)->Array:
	var t=land.ground(v,ceiling,.105)
	var dynamic_floor=g.cargo.deck(v,ceiling)
	return dynamic_floor if dynamic_floor[0]>t[0] else t
func stop_wall(cause=""):
	p.ascent=false
	p.crown=0.
	if p.wall>=0:
		p.forbid=p.wall
		p.no_wall=.35
		p.wall_grace=.105
		p.wall=-1
	if cause!="":g.fail_reason=cause
func wall_jump(extra=false):
	var cost=g.tune.kick-(3. if s.mastered else 0.)
	if p.energy<cost or g.loaded() or p.borrow>=2:
		g.fail_reason="负重" if g.loaded() else "轻功不足"
		return
	p.energy-=cost
	p.borrow+=1
	var tangent=Vector3.ZERO if p.ascent else flat(p.vel).slide(p.wall_norm).normalized()
	var impulse=(p.wall_norm*.78+tangent*.64).normalized()
	if extra:
		var aim=g.move_dir()
		if aim.length_squared()<.1:aim=g.forward()
		impulse=((aim.slide(p.wall_norm)*.66+p.wall_norm*.89)).normalized()
	p.vel=impulse*(9.3 if extra else 8.25)+UP*(8.25 if extra else 7.52)
	p.face=impulse
	p.turn=.19
	p.jump_buf=0.
	p.coyote=0.
	s.stats.kick+=1
	p.wall_strike=.72
	stop_wall()
	p.wall_grace=0.
	sound("kick",p.pos)
	fx("dust",p.pos,p.wall_norm)
	log_it("蹬离",p.pos)
func jump(strength=7.5):
	p.vel.y=strength
	p.ground=false
	p.station=""
	p.coyote=0.
	p.jump_buf=0.
	p.stand=0.
	p.jump_start=p.pos
	p.air_time=0.
	p.swim=false
	p.stealth=false
	s.stats.jump+=1
	sound("jump",p.pos)
	fx("dust",p.pos)
func take_wall(b,normal):
	p.wall=b.id
	p.wall_norm=normal
	p.wall_time=0.
	p.wall_grace=0.
	p.wall_count+=1
	p.hang=false
	p.ground=false
	p.jump_buf=0.
	p.vel=flat(p.vel).slide(normal).normalized()*g.tune.wall+UP*2.05
	p.face=flat(p.vel).normalized()
	s.stats.wall+=1
	sound("wall",p.pos)
	fx("dust",p.pos,normal)
	log_it("贴墙","%s  %s"%[b.key,str(p.pos)])
	g.fail_reason=""
func find_wall(dir):
	if p.wall>=0 or p.hang or p.ground or p.swim or p.ride or p.evade>0. or p.air_time<.07:return
	if not p.run or dir.length()<.2:return
	if g.loaded():g.fail_reason="负重";return
	if p.energy<1.:g.fail_reason="轻功不足";return
	if p.wall_count>=2:g.fail_reason="须先落脚";return
	var speed=flat(p.vel)
	var best=.56
	var chosen=null
	var norm=Vector3.ZERO
	for b in land.near(p.pos):
		if not b.on or not b.wall or (p.no_wall>0. and p.forbid==b.id):continue
		if b.lo>p.pos.y+.52 or b.h<p.pos.y+.4:continue
		var d=b.bounds_dist(p.pos)
		# A low eave can stop the player's head .34 m ahead of the facade.
		if d>.70 or (d>.55 and b.h-p.pos.y>2.):continue
		var nrm=b.normal(p.pos)
		# At a standstill against a facade, sweep collision has zeroed the
		# inward speed. The held direction still identifies a vertical jump.
		if nrm.dot(dir.normalized())<-.707107:
			if start_ascent(b,nrm):return
			continue
		if d>.55 or d>=best:continue
		if speed.length()<4.:g.fail_reason="速度不足";continue
		if nrm.dot(dir.normalized())>.04 or speed.slide(nrm).length()<3.99:
			g.fail_reason="正面撞墙"
			continue
		if not land.fits(p.pos+UP*.33,R-.01,1.55):
			g.fail_reason="头顶被挡"
			continue
		best=d
		chosen=b
		norm=nrm
	if chosen!=null:take_wall(chosen,norm)
# Visible only on the west practice wall. Never changes the physical jump or buffers a kick.
func lesson_phase():
	if s.scene!=1 or s.complete or s.tour!=0 or p.ascent or p.wall!=land.named.training.id:return ""
	if p.vel.x<.1 or p.pos.x>19.17 or p.wall_norm.z<.9:return "late"
	if p.wall_time+.000001<.6 or p.pos.y<1.44:return "wait"
	return "ready"
func wall_move():
	var b=land.blocks[p.wall]
	var normal=p.wall_norm
	var req=g.move_dir()
	p.wall_time+=DT
	p.energy=maxf(0.,p.energy-g.tune.wall_cost*DT)
	if p.jump_buf>0.:
		wall_jump()
		return
	if not p.run or p.wall_time>=g.tune.wall_time or p.energy<=.0 or not b.on or b.bounds_dist(p.pos)>.61 or b.normal(p.pos)!=normal or p.pos.y>b.h-.08:
		stop_wall("离开墙面")
		return
	var along=flat(p.vel).slide(normal).normalized()
	p.vel=along*g.tune.wall+UP*(1.9-p.wall_time*1.56-clampf(req.dot(normal),-1.,1.)*1.1)
	p.pos-=normal*clampf(b.bounds_dist(p.pos)-.314,-.04,.069)
	p.face=along
func climb_wall():
	if p.jump_buf>0.:
		wall_jump()
		if p.wall<0:integrate();return
	if g.hit("evade") or g.loaded() or not ascent_step():
		stop_wall()
		p.wall_grace=0.
		p.vel=p.wall_norm*2.-UP*.3
		p.jump_buf=0.
		return
	if p.crown<1.:return
	stop_wall()
	var tile=surface(p.pos,p.pos.y+.05)
	p.vel=p.face*4. if g.move_dir().dot(p.face)>.2 else Vector3.ZERO
	p.vault=.27
	p.jump_buf=0.
	impact(-3.25,tile,false)
	g.fight.stat("翻檐")
func check_grab(dir:Vector3):
	if p.ground or p.wall!=-1 or p.hang or p.ride or g.loaded() or p.energy<10. or p.vel.y>1.1 or p.evade>0. or p.hit>.12:return
	if p.stun>0 or p.down>0. or p.no_wall>.27:return
	if dir.length_squared()<.05:return
	var lead=p.pos+dir.normalized()*.52
	for b in land.near(lead):
		if not b.on or not b.within(lead) or b.within(p.pos) or b.kind in ["bars","rail","post","hidden"]:continue
		var h=b.level(lead)
		if h-p.pos.y<.14 or h-p.pos.y>.815:continue
		var normal=b.normal(p.pos)
		if dir.dot(normal)>-.2:continue
		var target=p.pos-normal*(b.bounds_dist(p.pos)+.43)
		target.y=b.level(target)
		if not land.fits(target,.266,1.72) or not landing_free(target):continue
		p.ledge=target
		p.hang=true
		p.swim=false
		p.pos.y=h-.75
		p.vel=Vector3.ZERO
		p.face=-normal
		p.energy-=10.
		p.jump_buf=0.
		p.wall_norm=normal
		sound("grip",p.pos)
		log_it("抓檐",b.key)
		return
func climb():
	if g.hit("evade"):
		p.hang=false
		p.vel=p.wall_norm*2.-UP*.3
		p.no_wall=.49
		p.jump_buf=0.
		return
	if p.jump_buf>0. or g.hit("interact") or g.config.assist:
		if land.fits(p.ledge,.255,1.71) and landing_free(p.ledge):
			p.hang=false
			p.pos=p.ledge
			p.ground=true
			p.vel=Vector3.ZERO
			p.vault=.27
			p.jump_buf=0.
			p.no_wall=.28
			p.wall_count=0
			sound("kick",p.pos)
		else:
			p.hang=false
			p.no_wall=.44
func water_step():
	var skimming=p.flight==3
	var cost=10. if skimming else g.tune.step
	if g.loaded() or p.ride or p.energy<cost or p.skips>=(7 if skimming else 4) or p.water_lock>0.:return false
	var h=flat(p.vel).normalized()
	if g.move_dir().length_squared()>.15:h=g.move_dir().normalized()
	if h.length_squared()<.1:h=g.forward()
	p.energy-=cost
	p.skips+=1
	p.water_lock=.24
	p.pos.y=land.water_h+.035
	jump(7.95)
	p.vel=h*(13. if skimming else 11.2)+UP*7.95
	p.turn=.5
	p.face=h
	s.stats.step+=1
	sound("splash",p.pos)
	fx("splash",p.pos,h)
	log_it("踏水",str(p.skips))
	return true
func impact(v,tile,was_ground):
	var impact_speed=-v
	if p.atk in ["dive","meteor","nine","dragon","cyclone"]:impact_speed=minf(impact_speed,14.)
	var mat=tile[1]
	if mat=="water":
		if (p.jump_buf>0. or can_skim()) and water_step():return
		if not p.swim:
			fx("splash",p.pos)
			sound("splash",p.pos)
			if impact_speed>18. and ((-p.pos.z<128. or -p.pos.z>157.) or p.pos.x<56.):
				p.hp=maxf(1.,p.hp-24.)
				info("浅水撞伤  ·  去渡头求医")
		p.swim=true
		p.ground=false
		p.wall_count=0
		p.air_time=0.
		p.vel.y=0.
		p.station=""
		if p.ride:g.story.dismount()
		return
	p.swim=false
	p.ground=true
	p.surface=mat
	p.under=tile[2]
	p.station=mat if tile[2]==-2 else ""
	p.skips=0
	p.wall_count=0
	p.wall_grace=0.
	if not was_ground and p.air_time>.21 and p.skips==0:p.landing_bonus=true
	p.vel.y=0.
	p.air_time=0.
	if mat in ["pine","bamboo"]:
		p.rebound=.54
		if mat=="bamboo":
			var key=land.blocks[p.under].key
			if key.begins_with("cane") and not was_ground:s.bamboo[int(key.right(1))]=.8
	if not was_ground and impact_speed>3.:
		p.landing=clampf(.08+impact_speed*.007,.1,.26)
		fx("land",p.pos)
		sound("land",p.pos)
		if impact_speed>=16.5 and not (mat in ["pine","bamboo"]) and p.evade<=0.:
			var dmg=minf(80.,pow(impact_speed-15.,1.54)*2.26)
			p.hp-=dmg
			p.hit=.34
			p.stun=.46
			s.stats.fall+=1
			info("落差过大  ·  气血 −%d"%int(dmg))
		if s.scene==1 and s.stats.kick>0 and p.under==land.named.training_b_roof.id:g.done("燕返  ·  蹬墙落上对檐")
	if not land.is_river(p.pos) and p.pos.y<.5:
		p.safe=p.pos
func solve_xz(delta:Vector3):
	# Axis sweeps are substepped for horse gallops and high impulse contacts.
	var count=maxi(1,ceili(delta.length()/.16))
	var rr=.37 if p.ride else R
	var ht=2.2 if p.ride else (1.22 if p.stealth else 1.71)
	for _k in range(count):
		for axis in [0,2]:
			var d=delta[axis]/count
			if absf(d)<.000001:continue
			var v=p.pos
			v[axis]+=d
			v.x=clampf(v.x,land.WEST+.58,land.EAST-.58)
			v.z=clampf(v.z,-land.NORTH+.58,-land.SOUTH-.58)
			var allow=.344 if p.ground else (.95 if p.swim else .055)
			for b in land.near(v):
				if not b.on or b.lo>=p.pos.y+ht or b.h+b.rise<=p.pos.y+.015 or not b.within(v,rr):continue
				var h=b.level(v)
				if h<=p.pos.y+.026:continue
				if h-p.pos.y<=allow and b.lo<=p.pos.y+.42 and b.within(v,.09):
					if land.fits(Vector3(v.x,h,v.z),rr-.012,ht):v.y=maxf(v.y,h)
					continue
				if h-p.pos.y<=allow:continue
				var edge=(b.x1-rr if d>0. else b.x2+rr) if axis==0 else (b.z1-rr if d>0. else b.z2+rr)
				if absf(edge-v[axis])>.31:
					if b.within(p.pos,rr-.004) and b.bounds_dist(v)>=b.bounds_dist(p.pos):continue
					edge=p.pos[axis]
				v[axis]=edge
				p.vel[axis]=0.
				p.push[axis]=0.
			p.pos=v
func integrate(extra=Vector3.ZERO):
	var was_ground=p.ground
	var start_y=p.pos.y
	solve_xz(flat(p.vel+p.push+extra)*DT)
	p.push=p.push.move_toward(Vector3.ZERO,DT*25.)
	var old_y=p.pos.y
	if p.wall<0 and not p.swim:
		p.pos.y+=p.vel.y*DT-.5*GRAVITY*DT*DT
		p.vel.y-=GRAVITY*DT*(.24 if p.i_hang>0 else 1.)
	elif p.wall>=0:p.pos.y+=p.vel.y*DT
	if p.vel.y>0.:
		var ht=1.68
		for b in land.near(p.pos):
			if b.on and b.within(p.pos,.228) and b.lo>=old_y+ht-.04 and b.lo<p.pos.y+ht:
				p.pos.y=b.lo-ht-.015
				p.vel.y=0.
				stop_wall("头顶被挡")
	var ceiling=maxf(old_y,start_y)+(.35 if was_ground else (.98 if p.swim else .065))
	if p.swim:ceiling=old_y+1.04
	var tile=surface(p.pos,ceiling)
	if tile[1]=="water" and not p.swim and (p.jump_buf>0 or can_skim()) and p.vel.y<=0. and p.pos.y-land.water_h<=.18:
		if water_step():return
	if p.wall<0 and p.vel.y<=0. and (p.pos.y<=tile[0]+.001 or (was_ground and tile[0]>=old_y-.36 and tile[1]!="water") or p.swim):
		p.pos.y=tile[0]
		impact(p.vel.y,tile,was_ground)
	else:
		p.ground=false
		p.station=""
		p.air_time+=DT
	if p.pos.y< -3. or not p.pos.is_finite():
		p.pos=p.safe
		p.vel=Vector3.ZERO
		log_it("返回安全点")
func can_skim()->bool:
	return p.flight==3 and p.run and g.move_dir().length_squared()>.1 and p.hp>0. and p.stun<=0. and p.down<=0. and p.atk==""
func step():
	if p.wall<0 and p.ascent:stop_wall()
	for k in ["no_wall","wall_grace","turn","jump_buf","water_lock","evade","vault","throw","landing","rebound","roll","echo","touch"]:
		p[k]=maxf(0.,p[k]-DT)
	if s.clash>0.:
		p.jump_buf=0.
		return
	if g.hit("run") and g.config.sprint:p.run=not p.run
	elif not g.config.sprint:p.run=g.held("run")
	if p.atk!="":
		# Foot travel comes from the same move that drives the pose and weapon.
		# Air attacks retain real momentum, ground attacks cannot steer past a block.
		p.jump_buf=0.
		if p.ground:p.vel=Vector3.ZERO
		elif p.atk not in g.fight.SUPERS and p.h_id not in [9,20]:
			var steer=g.move_dir()
			if steer.length_squared()>.1:
				p.vel=flat(p.vel).move_toward(steer*(7.7 if p.run else 4.8),DT*18.)+UP*p.vel.y
			if g.hit("jump") and p.i_borrow<2 and p.h_kind in ["hit","lift"] and p.h_frame>=p.h_wind:
				p.i_borrow+=1
				p.vel.y=6.5
				fx("wind",p.pos,UP)
				sound("kick",p.pos)
				g.fight.stat("踏敌")
		if p.wall<0 and not p.hang:
			integrate()
			return
	if p.ground:
		p.coyote=.1
		p.stand+=DT
		if p.stand>=.099:
			p.master_air=false
			p.borrow=0
			p.vault_targets.clear()
			if p.landing_bonus and p.school_h==2:p.energy=minf(100.,p.energy+6.)
			p.landing_bonus=false
		if p.stand>=.6:p.energy=minf(100.,p.energy+20.*DT)
	else:
		p.coyote=maxf(0.,p.coyote-DT)
		p.stand=0.
	if p.swim:p.energy=minf(100.,p.energy+4.*DT)
	if g.hit("jump") and p.atk=="" and not p.charging:p.jump_buf=.15 if land.is_river(p.pos) else .12
	if g.hit("listen") and p.qi>=5.:
		p.echo=3.8
		p.qi-=5.
		p.qi_time=0.
		sound("listen",p.pos)
	var dir=g.move_dir()
	var awake=p.down<=0. and p.stun<=0. and p.hp>0.
	if not awake:
		dir=Vector3.ZERO
		p.hang=false
		stop_wall()
		p.jump_buf=0.
		p.evade=0.
	if p.hang:
		climb()
		return
	if p.ascent:
		climb_wall()
		return
	if g.hit("evade") and awake and p.reflect<=0. and p.atk=="" and not p.charging and p.evade<=0. and p.wall<0:
		if dir.length_squared()<.05 and p.ground and not p.ride and p.combat<=0. and not s.duel and s.act==0 and s.battle!=1 and not s.brawl_engaged:
			p.stealth=not p.stealth
			p.evade_hold=.01
		elif p.flight==1 and p.borrow<2 and not p.master_air and not p.ground and not p.swim and not p.ride and p.wall<0 and not g.loaded() and dir.length_squared()>.1 and p.energy>=15.:
			p.master_air=true
			p.borrow+=1
			p.energy-=15.
			p.evade=.17
			p.dodge_age=0.
			p.dodge_from=p.pos
			p.evade_dir=dir.normalized()
			p.face=p.evade_dir
			p.vel.y=maxf(p.vel.y,1.85)
			p.turn=.23
			p.charging=false
			p.charge=0.
			sound("evade",p.pos)
			fx("dodge",p.pos,p.face)
			g.fight.stat("凌波变向")
		elif not p.ride and p.energy>=15. and (p.ground or -p.vel.y>6.):
			p.evade=.20
			p.dodge_age=0.
			p.dodge_from=p.pos
			p.energy-=15.
			p.evade_dir=dir.normalized() if dir.length()>.1 else -p.face
			p.stealth=false
			p.roll=.32
			p.charging=false
			p.charge=0.
			sound("evade",p.pos)
	if p.run and dir.length()>.1:p.stealth=false
	if p.wall>=0:
		wall_move()
		if p.wall>=0:
			integrate()
			footsteps()
			return
	if p.jump_buf>0 and awake:
		if p.wall_grace>0. and not p.ground:wall_jump()
		elif p.swim:
			if not water_step() and flat(p.vel).length()>.1:
				jump(5.75)
				p.water_lock=.29
		elif p.coyote>0.:
			var strength=4.5 if g.loaded() else g.tune.jump
			if p.rebound>0. and not g.loaded():
				strength=10.1
				p.rebound=0.
				sound("kick",p.pos)
			if p.ride:strength=6.32
			# Forward launch from a standing sprint jump. Existing running
			# routes keep their full takeoff speed and direction.
			if p.run and not p.ride and not g.loaded() and dir.length_squared()>.15 and flat(p.vel).length()<3.5:
				p.vel=dir*3.5
			jump(strength)
		elif try_vault():pass
		elif p.energy>=20. and p.flight==2 and not p.master_air and p.borrow<2 and not g.loaded() and not p.ride and p.air_time>.16 and not land.is_river(p.pos):
			p.master_air=true
			p.borrow+=1
			p.energy-=20.
			if dir.length_squared()>.1:p.vel=dir.normalized()*8.
			p.vel.y=8.5
			sound("kick",p.pos)
			g.fight.stat("梯云纵")
			p.jump_buf=0.
			fx("wind",p.pos)
	var speed=g.tune.sprint if p.run else g.tune.walk
	if p.stealth:speed=2.36
	if g.loaded():speed*=g.tune.heavy
	if p.block:speed*=.49
	if p.charging:speed*=.18
	if p.burn>0.:speed*=1.15
	if p.aim>.18:speed*=.6
	if p.swim:speed=3.42 if p.run else 2.6
	if p.ride:
		speed=14.1 if p.run else 7.8
		if abs(p.pos.x-60.)<7. and -p.pos.z<81.:speed=minf(speed,7.)
		p.mounted_speed=move_toward(p.mounted_speed,speed*dir.length(),DT*13.)
		if dir.length()>.1:
			var target=atan2(dir.x,-dir.z)
			p.face=yaw_dir(rotate_toward(atan2(p.face.x,-p.face.z),target,4.6*DT))
		dir=p.face
		speed=p.mounted_speed
	var hz=flat(p.vel)
	var average_correction=Vector3.ZERO
	if p.evade>0.:
		hz=p.evade_dir*(5.5 if g.loaded() else 11.)
	elif p.ground or p.swim:
		if dir.length_squared()<.001:
			if not p.braking:
				p.slide=s.slip and p.surface=="roof" and p.under>=0 and hz.length()>6.
				p.braking=true
				if p.slide:sound("slip",p.pos)
			var before=hz
			hz=hz.move_toward(Vector3.ZERO,(g.tune.wet_brake if p.slide else g.tune.brake)*DT)
			average_correction=(before-hz)*.5
		else:
			p.braking=false
			p.slide=false
			hz=hz.move_toward(dir*speed,(18. if p.ride else g.tune.acc)*DT)
	elif p.turn<=0.:
		if dir.length()>.05:
			var target=dir*maxf(speed,hz.length() if p.skips>0 else speed)
			hz=hz.move_toward(target,DT*g.tune.air_acc)
		else:hz=hz.move_toward(Vector3.ZERO,DT*4.)
	p.vel=hz+UP*p.vel.y
	if p.block or p.aim>.05 or p.charging or p.reflect>0.:p.face=g.forward()
	elif p.lock!="" and n.has(p.lock):face(p,n[p.lock].pos)
	elif dir.length_squared()>.05 and awake and p.turn<=0. and p.atk=="":
		p.face=yaw_dir(lerp_angle(atan2(p.face.x,-p.face.z),atan2(dir.x,-dir.z),.29))
	if p.atk=="" and not p.charging:find_wall(dir)
	if p.ascent:
		climb_wall()
		return
	integrate(average_correction)
	if awake and p.atk=="" and not p.charging:check_grab(dir)
	footsteps()
func try_vault():
	if p.borrow>=2 or p.ride or g.loaded() or p.energy<16. or p.air_time<.12 or p.vel.y>0.:return false
	for a in n.values():
		if not a.active or a.hp<=0. or a.id in p.vault_targets or not g.fight.hostile(a):continue
		var height=p.pos.y-a.pos.y
		if dist(a.pos,p.pos)>.91 or height<.84 or height>1.7 or not clear_to(a.pos):continue
		if a.attacking and a.attack=="thrust" and a.stun<=0.:
			p.stun=.2
			p.vel.y=-4.
			p.jump_buf=0.
			log_it("截空",a.id)
			return true
		p.borrow+=1
		p.vault_targets.append(a.id)
		p.vault_foe=true
		p.energy-=16.
		var takeoff=g.move_dir().normalized()
		p.vel=(takeoff if takeoff.length_squared()>.1 else g.forward())*8.4+UP*8.6
		p.jump_buf=0.
		p.turn=.28
		p.wall_strike=.64
		fx("wind",a.pos+UP,g.forward())
		sound("kick",p.pos)
		g.fight.stat("踏敌")
		return true
	return false
func footsteps():
	if not (p.ground or p.swim or p.wall>=0):return
	var speed=flat(p.vel).length()
	p.stride+=speed*DT*(2.52 if p.ride else (2.4 if p.run else 3.12))
	p.foot+=speed*DT
	if p.foot< (2.05 if p.ride else (1.31 if p.run else .99)):return
	p.foot=0.
	var material="foot"
	if p.wall>=0:material="wall"
	elif p.swim:material="splash"
	elif p.ride:material="hoof"
	elif p.surface in ["wood","crate","truck","ferry","cart","bamboo","skiff","passage","bridge_roof"]:material="wood"
	elif p.surface=="roof":material="tile"
	sound(material,p.pos)
	if not p.stealth:g.law.noise(p.pos,8.,"step")
	if (s.climate==5 or (s.rain>=.5 and s.battle==1)) and not land.shelter(p.pos) and not p.swim:
		g.sky.print_track(p.pos,p.face,"hero")
	if p.wall>=0 or (p.run and s.wet>.5):fx("dust",p.pos,p.wall_norm if p.wall>=0 else UP)
