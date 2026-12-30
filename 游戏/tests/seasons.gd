extends SceneTree
## No travel, artificial sleeps, clock writes, preselected weather or resource grants.
## A 600 min test covers one complete 12-day calendar and a return to spring.
const Sim=preload("res://core/game.gd")
const Archive=preload("res://core/record.gd")
const MINUTES=600
var g
var store
var result={"days":[],"receipts":[],"saves":0,"weather":[],"events":[],"errors":[],"history":[],"crossings":[]}
var max_age=0
var min_age=100000
var weather_names=[]
var season_names=[]
var high_days=[]
var low_days=[]
func verify(value,label):
	if not value and result.errors.size()<24:
		result.errors.append([g.s.tick,label])
		print("FAIL ",g.s.tick," ",label)
func mark_day():
	var s=g.s
	var name=Sim.Routes.SEASON[s.season]
	if not season_names.has(name):season_names.append(name)
	if s.flood:high_days.append(s.day)
	if s.lowwater:low_days.append(s.day)
	verify(s.day==1+result.days.size(),"日期跳跃")
	verify(s.season==floori((s.day-1)/3.)%4,"季节与日期不符")
	verify(s.lowwater==(s.season==2 and not s.flood),"低水位条件不符")
	verify(g.land.flooded==s.flood and g.land.low==s.lowwater,"可见与模拟水位不同步")
	var crossing=g.land.ground(g.at(60,78),.1)[1]
	verify(crossing==("shoal" if s.lowwater else "water"),"浅滩落脚面不同步")
	verify(g.land.named.lowbridge.on==(not s.flood or g.land.crossing_in_use(s)),"低桥通行不同步")
	var row={"crossing":crossing,"day":s.day,"tick":s.tick,"season":name,"high":s.flood,"low":s.lowwater,"height":g.land.water_h,"receipts":s.deals.size(),"cash":s.cash}
	result.days.append(row)
	print("DAY ",row)
func mark_weather():
	var s=g.s
	var name=Sim.Routes.WEATHER[s.climate]
	if not weather_names.has(name):weather_names.append(name)
	var row=[s.tick,s.day,Sim.Routes.SEASON[s.season],g.sky.clock_string(),name,Sim.Routes.WEATHER[s.next_climate],roundi(s.change-s.time)]
	result.weather.append(row)
	verify((s.rain>=.5)==(s.climate in [2,6]),"降水与天候不一致")
	verify((s.fog>=.5)==(s.climate==3),"雾气与天候不一致")
	verify(s.change>s.time,"预报已过时")
	if s.climate==3:verify(s.phase==0,"非早市起雾")
func checkpoint():
	var s=g.s
	var row=[s.tick,s.day,Sim.Routes.SEASON[s.season],g.sky.clock_string(),Sim.Routes.WEATHER[s.climate],
		s.deals.size(),s.cash,s.supply,s.flood,s.lowwater,s.ford,s.fraud,s.snow,s.wet,s.slip]
	result.history.append(row)
	verify(s.cash==20 and s.debt==0 and s.heat==0 and s.warrant==0,"旁观者被结算或判案")
	verify(s.supply>=0 and s.supply<=8,"供货越界")
	verify(g.p.pos.is_finite() and s.bag.pos.is_finite() and g.dialog.is_empty(),"位置或弹窗异常")
	verify(s.wet>=0 and s.wet<=1 and s.tracks.size()<=96,"湿度或脚印超界")
	verify(s.journey-s.deals.size() in [0,1],"案号或收据不连续")
	if not store.save(g):
		verify(false,"四季保存失败 "+store.error)
		return
	var copy=store.load_game()
	if copy.is_empty():
		verify(false,"四季恢复失败 "+store.error)
		return
	verify(copy.rng==g.rng.state,"天候随机序列不一致")
	for key in ["tick","clock","climate","season","change","next_climate","wet","slip","flood","next_day_flood","lowwater","bag","deals","ford","fraud","snow","supply"]:
		verify(copy.s[key]==s[key],"读回数据不一致 "+key)
	g.restore(copy)
	verify(g.land.flooded==g.s.flood and g.land.low==g.s.lowwater,"恢复后通行状态错误")
	result.saves+=1
func _init():
	var out=ProjectSettings.globalize_path("res://../验收")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.substr(6)
	var started=Time.get_ticks_msec()
	g=Sim.new()
	root.add_child(g)
	g.setup(0)
	store=Archive.new(out+"/运行测试/四季")
	result["build"]=g.BUILD
	result["seed"]=g.s.seed
	mark_day()
	mark_weather()
	var last_journey=g.s.journey
	var launched=0
	for i in range(MINUTES*3600):
		var day=g.s.day
		var climate=g.s.climate
		var flood_due=g.s.next_day_flood
		var ford=g.s.ford
		var snow=g.s.snow
		var fraud=g.s.fraud
		g.step({})
		if g.s.flood and g.s.bag.owner in ["thief","esc1","esc2"]:
			var courier=g.n[g.s.bag.owner]
			if courier.has("swimming") and (i%15==0 or day!=g.s.day):
				result.crossings.append([g.s.tick,g.s.journey,g.s.bag.owner,courier.pos.x,courier.pos.y,courier.pos.z,g.s.bag.v])
		if g.s.day!=day:
			verify(g.s.flood==flood_due,"前日水位预告没有兑现")
			mark_day()
		if g.s.climate!=climate:mark_weather()
		if g.s.climate==3:verify(g.s.phase==0,"午后仍有晨雾")
		if ford!=g.s.ford or snow!=g.s.snow or fraud!=g.s.fraud:
			result.events.append([g.s.tick,g.s.day,g.s.ford,g.s.snow,g.s.fraud])
		if last_journey!=g.s.journey:
			verify(g.s.deals.has(last_journey) and g.s.journey==last_journey+1,"上一趟镖未交代")
			last_journey=g.s.journey
			launched=g.s.tick
		var count=g.s.deals.size()
		if count!=result.receipts.size():
			verify(count==g.s.journey and count==result.receipts.size()+1,"重复收据")
			var r=g.s.deals[count]
			var age=g.s.tick-launched
			min_age=mini(min_age,age)
			max_age=maxi(max_age,age)
			verify(r.amount==0,"未参与却分账")
			result.receipts.append([count,g.s.tick,g.s.day,g.s.cart.route,r.title,age])
		if g.s.tick-launched==220*60:verify(count==g.s.journey,"一趟镖超过 220 秒")
		if (i+1)%18000==0:checkpoint()
		if not result.errors.is_empty():break
	verify(g.s.day==13 and g.s.season==0 and season_names.size()==4,"未完整走过四季")
	verify(weather_names.size()==7,"少了一种天候")
	verify(not high_days.is_empty() and not low_days.is_empty(),"全年未遇到涨水或秋季的浅滩")
	verify(result.saves==120 and result.history.size()==120,"读写次数不足")
	verify(result.receipts.size()>230,"无人干预时结算数量不足")
	result["weather_seen"]=weather_names
	result["season_order"]=season_names
	result["flood_days"]=high_days
	result["low_days"]=low_days
	result["steps"]=g.s.tick
	result["min_receipt_seconds"]=min_age/60.
	result["max_receipt_seconds"]=max_age/60.
	result["clock"]=g.sky.clock_string()
	result["elapsed_ms"]=Time.get_ticks_msec()-started
	var f=FileAccess.open(out+"/日志/四季行历.json",FileAccess.WRITE)
	if f:f.store_string(JSON.stringify(result,"\t"));f.close()
	else:verify(false,"记录输出失败")
	print("SEASONS ",g.s.tick," steps, ",result.days.size()," days, ",result.receipts.size()," receipts, ",result.saves," restores, errors ",result.errors.size()," weather ",weather_names)
	g.free()
	quit(0 if result.errors.is_empty() else 1)
