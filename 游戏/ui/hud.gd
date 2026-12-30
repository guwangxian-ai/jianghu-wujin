extends "res://ui/battle_hud.gd"
var ring=PackedVector2Array()
var radar_blocks=[]
var radar_tick=-1000
var radar_pos=Vector3.INF
var radar_revision=-1
var marker_list=[]
func draw_hud():
	var p=g.p
	var s=g.s
	guide.tick()
	if not show_hud:return
	world_tags()
	if g.config.nav:objective()
	meters()
	if s.act==0 or s.heat>0:heat()
	if s.act not in [18,21]:compass()
	abilities()
	banners()
	battle_ui()
	if g.debug:debug_info()
func gauge(x,y,label,frac,color):
	var w=255.
	txt(label,x,y+6,21,CREAM,0,true)
	slab(x+53,y-8,w,16,Color("bfa56c"))
	slab(x+55,y-6,w-4,12,Color("111c29"))
	if frac>0.:
		var len1=maxf(14.,(w-8)*clampf(frac,.0,1.))
		slab(x+57,y-4.8,len1,9.6,color)
		stroke(V(x+65,y-2.65),V(x+57+len1-7,y-2.65),alpha(Color.WHITE,.38),1.2)
func meters():
	var p=g.p
	panel(28,24,349,108,Color("101923d9"),alpha(GOLD,.5),12.)
	gauge(47,50,"气血",p.hp*.01,RED)
	gauge(47,78,"内力",p.qi*.01,Color("20c6bf"))
	gauge(47,106,"轻功",p.energy*.01,GOLD)
	if in_combat() or p.poise<56.:
		slab(89,139,250,8,BLACK)
		slab(91,140,245.*clamp(p.poise/60.,.07,1.),6,PALE)
		txt("架势",42,149,15,PALE,0,false,5)
	var stats=[]
	if g.s.battle==1:stats=["谢六",g.n.witness.hp/60.]
	if p.load=="brother" or g.s.brother=="ground":stats=["师兄",g.s.companion_hp*.01]
	if stats.size()>0:
		panel(28,162,348,40,Color("121d27d3"))
		gauge(47,183,stats[0],stats[1],JADE)
	if p.energy<16.:txt("轻功不足",392,114,18,CREAM,0,false,6)
func heat():
	var s=g.s
	panel(1299,24,273,62,Color("101923de"),alpha(GOLD,.55),11.)
	txt("通 缉",1320,62,22,CREAM,0,true)
	for i in range(5):
		var pos=V(1414+i*32,54)
		diamond(pos,12.,RED if i<s.heat else BLACK,GOLD,1.9)
		if i<s.heat:diamond(pos,4.,Color("ffb08a"))
	if s.heat>0:
		txt("搜查   %02d 秒"%maxi(0,ceili(18.-s.lost)) if s.lost>=3. else "追捕中",1557,116,21,ALERT,2,false,6)
	elif s.warrant>0:txt("旧案未销   ·   %d"%s.warrant,1557,116,18,CREAM,2,false,5)
	else:txt("%s   ·   %s     %s     %d 文"%[g.Routes.SEASON[s.season],g.Routes.WEATHER[s.climate],g.sky.clock_string(),s.cash],1557,116,18,PALE,2,false,5)
	if g.s.change-g.s.time<=15. and g.config.subs:
		txt("将转"+g.Routes.WEATHER[s.next_climate]+"  ·  %d 秒"%ceili(s.change-s.time),1557,146,17,CREAM,2,false,4)
	if s.fire==1 and g.p.pos.distance_to(s.fire_pos)<25.:txt("火势蔓延  %d 秒"%ceili(s.fire_time),1557,181,20,ALERT,2,false,5)
	if s.ford==1:txt("末班船  %d 秒"%ceili(s.ford_time),1557,181,20,CREAM,2,false,5)
	if s.snow==1:txt("风雪将停  %d 秒"%ceili(s.snow_time),1557,181,20,CREAM,2,false,5)
func mark_icon(kind,pt,active):
	var c=CREAM if active else Color("efe6cd")
	var d=V(1.,1.)
	match kind:
		1:
			circle(pt+V(4,-12),3.45,c)
			for line in [[-3,-5,6,-6],[6,-6,12,0],[2,-5,-4,4],[-4,4,-12,11],[-4,4,6,6],[6,6,3,14],[-13,-1,-6,-4]]:
				stroke(pt+V(line[0],line[1]),pt+V(line[2],line[3]),c,3.)
			stroke(pt+V(-15,-7),pt+V(-7,-9),c,1.5)
		2:
			for x in range(4):stroke(pt+V(-7+x*4,3),pt+V(-7+x*4,-11.-3.*sin(x)),c,3.)
			poly([pt+V(-8,0),pt+V(7,0),pt+V(8,5),pt+V(4,14),pt+V(-5,14),pt+V(-9,6)],c)
			stroke(pt+V(5,8),pt+V(13,-1),c,3.8)
		3:
			poly([pt+V(-5,1),pt+V(10,-13),pt+V(15,-15),pt+V(13,-9),pt+V(-1,6)],c)
			stroke(pt+V(-10,1),pt+V(1,11),GOLD,2.8)
			stroke(pt+V(-12,13),pt+V(-3,4),c,3.)
			circle(pt+V(-12,13),2.6,GOLD)
		4:
			for j in range(-1,2):
				var u=V(.67,-.74).rotated(.48*j)
				var side=u.orthogonal()
				var start=pt+V(-8,7)
				poly([start+u*6.,start+u*12.+side*2.8,start+u*25.,start+u*12.-side*2.8],c)
				stroke(start,start+u*10.,c,1.8)
func abilities():
	var p=g.p
	var school=p.school_h
	var tint=I_HUES[school]
	var air=not p.ground and not p.swim and p.wall<0 and not p.hang
	var combat=(in_combat() or air or p.i_q>0 or p.i_e>0) and not (g.loaded() or p.swim or p.ride or p.hang)
	var y=734. if combat else 783.
	var height=136. if combat else 87.
	panel(1245,y,324,height,Color("101b24ed"),alpha(tint,.5),8.)
	var mark=V(1284,y+(35. if combat else 43.))
	diamond(mark,27.,Color("25333d"),tint,1.6)
	txt(["剑","掌","腿"][school],mark.x,mark.y+9,26,CREAM,1,true)
	var move=p.get("h_label","")
	var active=move!="" and p.h_move!=""
	fit_text(move if active else g.H_NAMES[school],1324,y+(31. if combat else 37.),23,tint if active else CREAM,157,0,true)
	fit_text(app.keys_in("{arts} 招谱"),1551,y+(30. if combat else 36.),16,MUTE,70,2)
	if not combat:
		var detail=app.keyname("point")+"  "+IForms.NAMES[school][17]
		if p.load=="brother":detail=app.keys_in("{point}  止血")
		elif g.loaded():detail=app.keys_in("{toss}  放下")
		elif p.swim or p.hang or p.ride:detail="暂不可出招"
		elif g.focus.is_empty():detail+="    "+app.keyname("interact")+"  "+IForms.NAMES[school][18]
		fit_text(detail,1324,y+65,18,PALE,224)
	else:
		if p.charge>.035:
			rect(1324,y+47,145,5,LINE)
			rect(1324,y+47,145*clampf(p.charge/.3,0.,1.),5,GOLD)
			txt("松手" if p.charge>=.3 else "蓄势",1551,y+56,17,CREAM,2)
		else:
			var step=clampi(p.chain,0,6) if active and p.h_id in IForms.SERIES else 0
			stroke(V(1330,y+50),V(1430,y+50),LINE,1.6)
			for j in range(6):
				diamond(V(1330+j*20,y+50),6. if j==step-1 else 4.,tint if j<step else LINE)
			var state="空中" if air else "地面"
			if step>0:state+="  %d/6"%step
			fit_text(state,1551,y+56,17,tint if air else PALE,108,2)
		var interacting=not g.focus.is_empty() and p.ground and p.atk==""
		ability_slot(1261,y+94,"point",19 if air else 17,p.i_q,120,tint)
		if interacting and g.s.act==0:
			var w=ability_key("interact",1414,y+94,MUTE)
			fit_text("交互",1423+w,y+101,19,MUTE,129.-w)
		else:
			ability_slot(1414,y+94,"pull" if interacting else "interact",20 if air else 18,p.i_e,180,tint)
	if p.aim>.04:txt("抛袋  ·  %d%%"%clampi(roundi(p.aim/.58*100),0,100),1558,733,20,CREAM,2,false,5)

func ability_slot(x,y,key,id,remaining,total,tint):
	var ready=remaining<=0
	var w=ability_key(key,x,y,tint if ready else MUTE)
	var name_text=IForms.NAMES[g.p.school_h][id]
	if not ready:name_text+=" %.1f"%(ceilf(remaining/6.)*.1)
	fit_text(name_text,x+w+9,y+7,19,PALE if ready else MUTE,131.-w)
	rect(x,y+23,137,3,LINE)
	rect(x,y+23,137*clampf(1.-float(remaining)/total,0.,1.),3,tint if ready else GOLD)
func projection(q):
	if stage.cam.is_position_behind(q):return Vector2.INF
	var v=stage.cam.unproject_position(q)-origin
	if v.x<24 or v.x>W-24 or v.y<18 or v.y>H-62:return Vector2.INF
	return v
func objective():
	if not guide.dest.is_finite():return
	if g.s.duel or g.s.spar or (guide.current.begins_with("gang") and g.s.brawl_engaged):return
	if g.p.aim>.18 and guide.current!="bag":return
	var q=guide.dest
	var ds=g.p.pos.distance_to(q)
	if ds<3.3:return
	var pt=projection(q)
	if not pt.is_finite():
		var direct=Vector2(q.x-g.p.pos.x,q.z-g.p.pos.z).rotated(-g.p.yaw)
		pt=V(W*.5+signf(direct.x)*511.,163.)
	pt.x=clampf(pt.x,399.,1204.)
	pt.y=clampf(pt.y,112.,649.)
	if pt.x>604. and pt.x<981. and pt.y>235. and pt.y<634.:
		pt.y=228.
	diamond(pt,12.,alpha(INK,.73),CREAM,2.35)
	diamond(pt,4.,GOLD)
	var text=guide.label+"  %d m"%roundi(ds)
	txt(text,pt.x,pt.y+34,19,CREAM,1,false,5)
func world_tags():
	var p=g.p
	var s=g.s
	var at_risk=false
	for a in g.n.values():
		if not a.active:continue
		var ds=p.pos.distance_to(a.pos)
		if ds>28.:continue
		var broken=p.break_time>0. and p.break_id==a.id
		if a.down>0. and not broken:continue
		var surrendered=a.intent in ["rout","yield"]
		var sentry=a.target=="witness" and s.battle==1
		var urgent=a.attacking and (a.target=="hero" or sentry) and not a.struck
		if a.role=="soldier" and ds>8. and a.weapon!="flag" and not (urgent or broken or a.id==p.lock):continue
		var danger=g.fight.hostile(a)
		var runner=a.report!=""
		var signal1=a.alert>.06 and a.role in ["jailer","palace","marshal"] and a.intent!="pursue"
		var cargo=a.id==s.bag.owner or (a.id=="thief" and s.cart.tied>.08)
		var friend=a.id=="witness" and s.battle==1
		if not (danger or urgent or runner or signal1 or cargo or friend or a.id==p.lock or broken or surrendered):continue
		var point=projection(a.pos+Vector3.UP*2.21)
		if not point.is_finite():
			if urgent:
				var d=Vector2(a.pos.x-p.pos.x,a.pos.z-p.pos.z).rotated(-p.yaw).normalized()
				var pt=V(800,464)+d*253.
				diamond(pt,20.,CINNABAR,CREAM)
				txt("护" if sentry else ("弓" if a.attack=="arrow" else "!"),pt.x,pt.y+6,17,PALE,1)
			continue
		if not g.land.clear(stage.cam.position,a.pos+Vector3.UP*1.55):continue
		if broken:
			var q=point-V(0,18.*(1.-clampf(p.break_time/.55,0.,1.)))
			diamond(q,25.,CINNABAR,CREAM,2.)
			txt("破",q.x,q.y+8,23,PALE,1,true)
			continue
		if surrendered:
			if ds<7. and a.role!="soldier":
				txt("求饶" if a.intent=="yield" else "逃散",point.x,point.y,16,JADE,1,false,5)
			continue
		if urgent:
			at_risk=true
			var ratio=clampf(a.atk_t/maxf(a.wind,.001),.0,1.)
			var sign_text="护" if sentry else {"arrow":"弓","cleave":"重","stab":"刺","thrust":"枪"}.get(a.attack,"!")
			circle(point,21.,alpha(BLACK,.9))
			if ratio>0.:draw_arc(point,20.,-PI*.5,-PI*.5+TAU*ratio,29,CREAM if a.wind-a.atk_t<.16 else RED,4.,true)
			txt(sign_text,point.x,point.y+7,21,JADE if sentry else ALERT,1,true)
		elif runner or signal1:
			var t=CREAM if runner else JADE
			diamond(point,14.,BLACK,t)
			txt("报" if runner else "疑",point.x,point.y+5,14,t,1)
			if signal1:rect(point.x-22,point.y+18,44.*a.alert,3.,t)
		elif cargo:
			diamond(point,10.,INK,GOLD,2.)
			if a.id=="thief" and s.cart.tied>0.:
				rect(point.x-34,point.y-19,68,5,BLACK)
				rect(point.x-33,point.y-18,66*s.cart.tied/1.2,3,RED)
		elif friend:diamond(point,9.,BLACK,JADE,2.)
		elif danger and not (s.act==21 and a.id=="gang0"):
			var style=ENEMY_SIGNS.get(a.get("style",""),"")
			if a.weapon=="flag":style="旗"
			if style!="" and (a.role!="soldier" or ds<5. or a.weapon=="flag"):
				diamond(point,16.,BLACK,GOLD)
				txt(style,point.x,point.y+6,16,CREAM,1,true)
			elif not (s.duel or s.spar):
				poly([point+V(-12,-7),point+V(0,-2),point+V(12,-7),point+V(0,9)],RED)
		var boss=(s.act==21 and a.id=="gang0") or (a.id=="blade" and s.duel) or (a.id=="master" and s.spar)
		if not boss and (a.hp<a.max_hp or p.lock==a.id) and ds<15.:
			rect(point.x-32,point.y-36,64.,10.,BLACK)
			rect(point.x-31,point.y-35,62.*(a.hp/a.max_hp),4.,RED)
			rect(point.x-31,point.y-30,62.*clampf(a.poise/60.,0.,1.),3.,CREAM)
		if p.lock==a.id:
			var q=projection(a.pos+Vector3.UP)
			if q.is_finite():circle(q,26,CREAM,1.5)
	if p.echo>0. and not at_risk:draw_listen()
	if not at_risk and p.lock=="":
		var v=V(W*.5,H*.5)
		circle(v,3.95,alpha(BLACK,.47))
		circle(v,2.08,alpha(PALE,.94))
func banners():
	var s=g.s
	var p=g.p
	var count=0
	for j in range(g.notice.size()-1,-1,-1):
		var msg=g.notice[j]
		var duel=s.duel or s.spar or s.act==21
		if count>=(1 if duel else 2):break
		if not g.config.subs and msg[2]==0:continue
		var a=clampf(msg[1]*3.,.0,1.)
		var yy=148. if duel else 52.+count*38.
		var fs=19*sz
		var ww=minf(816.,width(msg[0],fs)+51.)
		panel(800.-ww*.5,yy-26.,ww,34.,alpha(DEEP,.81*a),alpha(GOLD,.19*a),5.)
		txt(msg[0],800,yy,fs,alpha([PALE,CREAM,ALERT][msg[2]],a),1)
		count+=1
	var status=[]
	if p.stealth:status.append("潜行")
	if p.wear:status.append("易容")
	if p.ride:status.append("骑乘")
	if p.station=="passage":status.append("坐船")
	if p.swim:status.append("游泳")
	if p.wall>=0:status.append("蹬壁直上" if p.ascent else "沿墙横跑")
	if p.skips>0:status.append("踏水 %d / %d"%[p.skips,7 if p.flight==3 else 4])
	if p.slide:status.append("湿瓦")
	if p.block:status.append("格挡")
	if p.down>0.:status.append("失衡")
	if g.bag_held():status.append("负重 · 银袋")
	if p.load!="":status.append("负重 · "+g.story.LABELS[p.load])
	if p.echo>0.:status.append("听声")
	if not status.is_empty() and s.clash<=0.:txt("   ·   ".join(status),800,625,19,CREAM,1,false,5)
	var hint=""
	var phase=g.motion.lesson_phase() if g.config.hint else ""
	if phase=="wait":hint="沿墙跑    准备蹬离"
	elif phase=="ready":hint=app.keys_in("现在按 {jump}  蹬离")
	elif phase=="late":hint=app.keys_in("{retry}  回起点")
	elif p.hang:hint=app.keys_in("{jump}  翻上      {evade}  松手")
	elif p.ascent:hint=app.keys_in("直上翻檐   ·   {evade} 松手")
	elif p.wall>=0:hint=app.keys_in("{jump}  蹬离")
	elif s.tick==0 and s.act>0:
		hint=app.keys_in("移动或出招开战    /    {arts} 看招谱")
		if s.practice_full:hint=app.keys_in("满怒演练    /    按 {rage} 施展"+IForms.NAMES[p.school_h][13])
	elif p.aim>.16:hint=app.keys_in("松开 {toss} 抛出    ·    {guard} 取消")
	elif p.down>0.:hint="失去平衡"
	elif not g.focus.is_empty() and (s.act==0 or (p.atk=="" and p.h_move=="" and p.stun<=0. and not p.block)):
		hint=app.keyname("interact")+"   "+g.focus.text
		if g.focus.hold>.0:hint="按住 "+hint
	elif g.bag_held():hint=app.keys_in("{toss} 轻放  ·  按住瞄准")
	elif p.load=="brother":hint=app.keys_in("{toss} 暂放   ·   {point} 止血")
	elif s.mini=="fish":hint=app.keys_in("{interact} 收竿")
	if hint!="" and s.clash<=0.:
		var fs=23*sz
		var ww=maxf(166.,width(hint,fs)+61.)
		var x=800.-ww*.5
		var lit=phase=="ready"
		panel(x,666.,ww,57.,alpha(DEEP,.92),JADE if lit else alpha(GOLD,.78),7.)
		txt(hint,800,703,fs,JADE if lit else CREAM,1)
		if phase=="wait" or lit:
			rect(x+7.,716.,(ww-14.)*clampf(p.wall_time/.6,0.,1.),4.,JADE if lit else GOLD)
		elif p.use>0. and g.focus.get("hold",0.)>0.:
			rect(x+7.,718.,(ww-14.)*clampf(p.use/g.focus.hold,.0,1.),4.,JADE)
	if g.config.hint and g.roof_trial!=null and s.tour==0:brake_result()
	if g.config.hint and s.scene==12 and g.bag_held() and s.cart.t<34.88:throw_timing()
	if g.config.hint:
		var h=guide.text
		var fs=19*sz
		var ww=clampf(maxf(width(h,fs)+54.,width(guide.title,20*sz)+64.),435.,843.)
		var x=800.-ww*.5
		if s.act>0 and s.tick>0 and not s.complete and g.fail_reason=="":
			panel(x,821.,ww,50.,Color("101c26cd"),alpha(GOLD,.28),8.)
			diamond(V(x+22,846),4.,GOLD)
			fit_text(h,x+38,853,fs,PALE,ww-51.)
			return
		panel(x,781.,ww,89.,Color("101c26dc"),alpha(GOLD,.39),9.)
		diamond(V(x+24,805),5.,GOLD)
		txt(guide.title,x+41,812,20*sz,CREAM)
		fit_text(h,x+23,849,fs,PALE,ww-38.)
	if s.scene==0 and s.time<18. and s.tour==0:
		txt(app.keys_in("{help} 操作   ·   {trials} 试玩   ·   {map} 舆图"),799,754,17,PALE,1,false,5)
func brake_result():
	var m=g.roof_trial.data
	var speed=Vector2(g.p.vel.x,g.p.vel.z).length()
	var dry="%.2f 米"%m.dry if m.dry>0. else "待测"
	var wet="%.2f 米"%m.wet if m.wet>0. else "待测"
	var slippery=g.p.slide if m.testing else g.s.slip
	panel(541,133,518,79,alpha(BLACK,.9),alpha(GOLD,.64),8.)
	txt("干瓦   "+dry,562,165,19,PALE if slippery else CREAM)
	txt("湿瓦   "+wet,739,165,19,JADE if slippery else PALE)
	txt("%.1f 米/秒"%speed,1037,165,18,JADE if speed>=7.96 else PALE,2)
	rect(564,182,471,6,LINE)
	rect(564,182,471.*clampf(speed/8.,0.,1.),6,JADE if speed>=7.96 else GOLD)
func throw_timing():
	var aid=g.cargo.throw_lesson()
	var over=aid.remaining<-.57
	var line="等货车经过"
	if not aid.place:line=app.keys_in("{retry} 回起点")
	elif over:line=app.keys_in("{retry} 重来")
	elif not aid.still:line="站稳再抛"
	elif not aid.aligned:line="调回正南"
	elif not aid.charged:line=app.keys_in("按住 {toss} 蓄满")
	elif aid.go:line="松手"
	elif aid.remaining<-.39:line=app.keys_in("{retry} 重来")
	var color=JADE if aid.go else (ALERT if over or not aid.place else CREAM)
	panel(601,132,398,84,alpha(BLACK,.91),color,9.)
	txt(line,622,167,20,color)
	txt("%.2f 秒"%aid.center if aid.go else "%+.2f 秒"%(-aid.remaining),978,167,18,PALE,2)
	rect(625,186,350,7,LINE)
	var start=29.75
	var span=maxf(4.29,aid.center+.61-start)
	var q=clampf((g.s.cart.t-start)/span,0.,1.)
	var tint=JADE if aid.aligned and aid.place and aid.still else MUTE
	rect(625+350.*(aid.center-.39-start)/span,183,350.*.78/span,13,alpha(tint,.72))
	diamond(V(625+350*q,189.5),8.5,PALE,BLACK,1.7)
func compass():
	var pos=V(148,738)
	var radius=102.
	var ratio=3.27
	var p=g.p
	var c=Vector2(p.pos.x,p.pos.z)
	circle(pos,radius+6,alpha(BLACK,.71))
	circle(pos,radius+2,GOLD)
	circle(pos,radius,INK)
	if ring.is_empty():
		for i in range(52):ring.append(V(cos(i*TAU/52.),sin(i*TAU/52.))*(radius-3.))
	var p0=g.p.pos
	if radar_revision!=g.land.revision or radar_pos.distance_squared_to(p0)>14.:
		radar_blocks=[]
		for b in g.land.blocks:
			if b.on and b.lo<2.83+g.land.Region.relief(b.pos.x,-b.pos.z) and b.h>1.25+g.land.Region.relief(b.pos.x,-b.pos.z) and b.kind not in ["roof","post"] and absf(b.pos.x-p0.x)<47. and absf(b.pos.z-p0.z)<47.:
				radar_blocks.append(Rect2(b.x1,b.z1,b.w,b.d))
		radar_pos=p0
		radar_revision=g.land.revision
	var xf=Transform2D(-p.yaw,pos)
	xf.x*=ratio
	xf.y*=ratio
	xf.origin=pos-xf.basis_xform(c)
	circle(pos,radius-4,Color("a0927d"))
	for ar in g.land.RECTS:
		radar_rect(Rect2(ar.position.x,-ar.end.y,ar.size.x,ar.size.y),xf,pos,Color("4b787e"))
	for ar in radar_blocks:radar_rect(ar,xf,pos,Color("514d47"))
	for b in g.land.bridges:
		if b.on:radar_rect(R(b.x1,b.z1,b.w,b.d),xf,pos,Color("ddcfab"))
	for a in g.n.values():
		if not a.active or a.down>0. or a.intent in ["rout","yield"] or not (a.intent=="pursue" or a.report!="" or g.fight.hostile(a)):continue
		var v=V(a.pos.x,a.pos.z)
		if c.distance_squared_to(v)>28.*28.:continue
		if not g.land.clear(p.pos+Vector3.UP*1.42,a.pos+Vector3.UP*1.38):continue
		var local=xf*v
		circle(local,5.35,BLACK)
		circle(local,3.96,RED if a.report=="" else GOLD)
	if g.s.heat>0:
		var last=xf*V(g.s.last_seen.x,g.s.last_seen.z)
		if last.distance_to(pos)<85.:circle(last,12.,ALERT,1.6)
	if guide.dest.is_finite() and g.config.nav:
		var pin=xf*V(guide.dest.x,guide.dest.z)
		pin=pos+(pin-pos).limit_length(89.)
		diamond(pin,9.4,INK,GOLD,1.7)
		diamond(pin,4.,CREAM)
	if g.s.bag.status!="done" and not g.bag_held() and (g.config.nav or g.law.sees_bag_from_hero()):
		var q=g.s.bag.pos
		var pt=xf*V(q.x,q.z)
		if pt.distance_to(pos)<92.:circle(pt,6.,GOLD);circle(pt,6.,INK,1.)
	poly([pos+V(0,-16),pos+V(10,10),pos+V(0,5),pos+V(-10,10)],INK)
	poly([pos+V(0,-12),pos+V(7,7),pos+V(0,3),pos+V(-7,7)],PALE)
	var north=pos+V(0,-radius).rotated(-p.yaw)
	circle(north,10.,BLACK)
	txt("北",north.x,north.y+5.,14,CREAM,1,true)
	txt(g.land.district(p.pos),pos.x,873,20,PALE,1,true,5)
func radar_rect(area:Rect2,xf:Transform2D,pos:Vector2,tint:Color):
	var points=PackedVector2Array([xf*area.position-pos,xf*V(area.end.x,area.position.y)-pos,xf*area.end-pos,xf*V(area.position.x,area.end.y)-pos])
	var inside=true
	for pt in points:
		if pt.length_squared()>97.*97.:inside=false;break
	var parts=[points] if inside else Geometry2D.intersect_polygons(ring,points)
	for pts in parts:
		for j in range(pts.size()):pts[j]+=pos
		if pts.size()>=3 and Geometry2D.triangulate_polygon(pts).size()>0:draw_colored_polygon(pts,tint)
func debug_info():
	var p=g.p
	var s=g.s
	var y=264 if s.battle==1 else 225
	panel(29,y,337,222,alpha(BLACK,.85))
	var lines=["%s   %d FPS    #%d"%[g.BUILD,Engine.get_frames_per_second(),s.tick],
		"东 %.2f   北 %.2f   高 %.2f"%[p.pos.x,-p.pos.z,p.pos.y],
		"速度 %.2f  ·  %s"%[p.vel.length(),p.surface],
		"接墙 %d  /  %s"%[p.wall_count,g.fail_reason],
		"银袋 %d.%d  %s %s"%[s.bag.id,s.bag.v,s.bag.status,s.bag.owner],
		"车程 %.2f   视野中断 %.1f"%[s.cart.t,s.lost],
		"湿度 %.2f    寻路 %d 次"%[s.wet,g.land.nav_calls]]
	for i in range(lines.size()):txt(lines[i],48,y+29+i*28,16,PALE)

func draw_listen():
	var p=g.p
	var heard=g.law.listen_points()
	var used=[]
	var intensity=clampf(p.echo*2.,.05,.88)
	var center=V(800,445)
	for row in heard:
		var point=row[0]
		var vec=V(point.x-p.pos.x,point.z-p.pos.z).rotated(-p.yaw).normalized()
		var rad=vec.angle()
		var part=posmod(roundi(rad*6./PI),12)
		if part in used:continue
		used.append(part)
		var q=center+vec*190.
		var color=JADE if row[1] in ["脚步","桨声"] else CREAM
		draw_arc(center,163.+fmod(g.s.time*35.,13.),rad-.083,rad+.083,12,alpha(color,intensity),2.6,true)
		panel(q.x-31,q.y-14,62,29,alpha(BLACK,intensity),alpha(color,intensity*.65),5.)
		txt(row[1],q.x,q.y+6,16,alpha(color,intensity),1)
		if used.size()>=6:break
