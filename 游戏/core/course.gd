extends "res://core/system.gd"
## Optional, repeatable parkour route. Retrying resets only the runner, never the calendar or other actors.
const START=Vector3(7.2,4.7,-90.93)
const TARGETS=[Vector3(16.5,6.86,-91.18),Vector3(21.,5.69,-87.72),Vector3(32.,5.51,-87.72),Vector3(42.55,5.38,-87.72)]
const TILES=["sky_a_roof","sky_b_roof","sky_c_roof"]
const MAX_TICKS=1800
func ready():
	return g.calm() and p.hp>0. and p.down<=0. and s.rest_until==0 and s.mini==""
func can_offer():
	if s.tour!=0:return false
	return (s.scene==1 and s.complete) or close_to(START,2.94)
func start():
	if not ready():
		info("先脱离战斗、放下负重。")
		return
	s.tour=1
	s.run_pad=0
	s.run_t=0
	s.run_wall=false
	s.run_kick=s.stats.kick
	s.run_trace=PackedVector3Array()
	s.run_splits=[]
	g.pin=""
	p.yaw=PI*.5
	p.pitch=.182
	p.pos=START
	p.face=Vector3.RIGHT
	p.vel=Vector3.ZERO
	p.push=Vector3.ZERO
	p.wall=-1
	p.hang=false
	p.wall_count=0
	p.no_wall=0.
	p.turn=0.
	p.evade=0.
	p.stealth=false
	p.coyote=.1
	p.master_air=false
	p.energy=100.
	p.run=false
	p.landing=0.
	p.jump_buf=0.
	p.atk=""
	p.roll=0.
	p.foot=0.
	p.jump_start=p.pos
	p.lock=""
	g.motion.sample_floor()
	g.reset_input()
	g.notice.clear()
	log_it("燕行","候跑")
	info("燕行台  ·  起步计时，过左墙落上三座屋顶。",1.,1)
func finish(result):
	if s.tour!=2:return
	s.tour=3 if result else 4
	if result:
		var better=s.run_best==0 or s.run_t<s.run_best
		if better:
			s.run_best=s.run_t
			s.ghost=s.run_trace.duplicate()
			s.best_splits=s.run_splits.duplicate()
		g.goal("飞燕三叠  ·  穿过烟波门")
		log_it("燕行","%.2f 秒"%(s.run_t*STEP))
		info(("刷新纪录" if better else "已过三檐")+"  ·  %.2f 秒"%(s.run_t*STEP),3.5,1)
		sound("success")
		if s.scene==0 and better:g.need_save=true
	else:
		info("离开屋脊  ·  还能再来",2.,2)
		log_it("燕行","离开跑线")
func leave():
	s.tour=0
	s.run_trace=PackedVector3Array()
func step():
	if s.tour==0:return
	if g.hit("toss") or not ready() or absf(p.pos.z+89.)>13. or p.pos.x< -.6 or p.pos.x>51.:
		leave()
		return
	if s.tour==1:
		if g.move_dir().length_squared()>.01 or g.hit("jump") or p.pos.distance_to(START)>.2:s.tour=2
		else:return
	if s.tour!=2:return
	s.run_t+=1
	if s.run_t%3==1:s.run_trace.append(p.pos)
	if p.wall==land.named.sky_wall.id:s.run_wall=true
	if s.run_pad==0 and s.run_wall and s.stats.kick>s.run_kick:
		s.run_pad=1
		s.run_splits.append(s.run_t)
	if s.run_pad>0 and p.ground and p.under==land.named[TILES[s.run_pad-1]].id:
		s.run_splits.append(s.run_t)
		sound("bell",p.pos)
		fx("gold",p.pos+UP*.08)
		s.run_pad+=1
		if s.run_pad==4:finish(true);return
	if s.run_t>MAX_TICKS or p.pos.y<2.8 or (p.ground and p.pos.x>23. and s.run_pad<2):finish(false)
func best_label():
	return "最佳 %.2f 秒"%(s.run_best*STEP) if s.run_best>0 else "首跑"
