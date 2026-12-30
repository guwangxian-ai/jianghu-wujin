extends "res://core/system.gd"
## Scene 13 reads the actual start and end of an unassisted stop, including the lock-on-release wet state.
## Waiting advances the normal simulation. Neither a clock jump nor a preset distance counts as a result.
const START=Vector3(38.,5.05,-31.45)
var data:Dictionary
func prepare():
	if not s.has("roof_run"):
		s.roof_run={"dry":-1.,"wet":-1.,"from":Vector3.ZERO,"testing":false,"until":0,"tile":-1}
	data=s.roof_run
func on_roof():
	return p.ground and p.under>=0 and land.blocks[p.under].key in ["wine_roof","inn_roof"]
func measured():
	return data.dry>0. and data.wet>0.
func can_return():
	return g.calm() and p.down<=0. and p.stun<=0. and p.hp>0. and not s.medicine and not s.get("ferry_job",false) and s.brother!="ground" and s.mini=="" and s.tour==0 and close_to(START,18.) and s.rest_until<=0
func offer():
	if data.until>s.tick or measured() or not can_return() or not close_to(START,.45) or not on_roof() or flat(p.vel).length()>.1:return ""
	if s.tick<1620 and data.dry>0.:return "等雨打湿琉璃瓦"
	if s.tick>=1620 and s.tick<6540 and data.wet>0. and data.dry<0.:return "等瓦面恢复抓地"
	return ""
func wait_next():
	if offer()=="":return
	data.until=1680 if s.tick<1620 else 6600
	g.reset_input()
func back_to_line():
	data.testing=false
	data.until=0
	g.reset_input()
	p.pos=START
	p.vel=Vector3.ZERO
	p.push=Vector3.ZERO
	p.yaw=PI*.5
	p.pitch=.27
	p.face=Vector3.RIGHT
	p.stealth=false
	p.wall=-1
	p.hang=false
	p.turn=0.
	p.no_wall=0.
	p.wall_count=0
	p.skips=0
	p.coyote=.1
	p.station=""
	p.jump_buf=0.
	p.run=false
	p.braking=false
	p.roll=0.
	p.evade=0.
	p.lock=""
	p.slide=false
	p.air_time=0.
	g.motion.sample_floor()
	g.loaded_count+=1
func before_move():
	if data.until>s.tick and (g.move_dir().length_squared()>.0 or g.hit("jump") or not g.calm()):data.until=0
	if g.hit("toss") and can_return():
		back_to_line()
		return
	if data.testing or not on_roof() or p.braking or not g.calm():return
	if g.move_dir().length_squared()>.0001 or absf(flat(p.vel).length()-8.)>.02 or p.evade>0.:return
	data.testing=true
	data.tile=p.under
	data.from=p.pos
func after_move():
	if not data.testing:return
	if not on_roof() or p.under!=data.tile or not p.braking or g.move_dir().length_squared()>.0001 or p.evade>0. or not g.calm():
		data.testing=false
		return
	if flat(p.vel).length()>.002:return
	data.testing=false
	var distance=dist(p.pos,data.from)
	if distance<.05:return
	var wet=p.slide
	if wet:data.wet=distance
	else:data.dry=distance
	log_it("湿瓦试跑",["湿" if wet else "干",distance,s.tick])
	sound("bell",p.pos)
	if measured() and not s.complete:g.done("湿瓦对照  ·  多滑 %.2f 米"%(data.wet-data.dry))
func hint():
	if data.until>s.tick:return "正在等候天色变化，移动可提前起身"
	if not can_return():return "回到酒楼屋脊，或按 {retry} 重新开始对照"
	if not on_roof():return "按 {toss} 回到屋脊，保留本场成绩和天气"
	if data.testing:return "等脚步完全停下，再做下一次试跑"
	if measured():return "湿瓦多滑 %.2f 米  ·  按 {toss} 回到起点，还可重测"%(data.wet-data.dry)
	if offer()!="":return "按 {interact} 等到下一次变化，或继续在原地试跑"
	if flat(p.vel).length()>=7.96:return "松开方向键，等人物完全停稳"
	if not close_to(START,.52):return "按 {toss} 回到起点，保留时间和成绩"
	if s.tick>6540 and data.wet<0. and not s.slip and s.rain<.5:return "暂停后用天候试验降雨，或按 {retry} 重开"
	return "按住 {run} 和 {f} 冲刺，速度到 8 后松手    {toss} 回起点"
