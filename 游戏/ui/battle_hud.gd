extends "res://ui/paper.gd"
## All timers use simulation time. Pausing, reloading and hit-stop keep the
## prompt in sync with the frame on which the next action can be taken.
const EMBER=Color("ff7949")
const FLARE=Color("ffd392")
const CINNABAR=Color("b43428")
const IForms=preload("res://core/h_forms.gd")
const I_HUES=[Color("91e8e1"),Color("ffc176"),Color("9dcfff")]
const ENEMY_SIGNS={"captain":"首","assassin":"刺","brute":"甲","archer":"弓"}

func in_combat():
	var s=g.s
	return s.duel or s.spar or s.battle==1 or (s.brawl==1 and s.brawl_engaged) or g.p.combat>0.

func fury_blocked():
	var p=g.p
	return p.hp<=0. or p.down>0. or p.hang or p.swim or p.ride or g.loaded() or p.aim>0.

func ability_key(key,x,y,tint):
	var label=app.keyname(key)
	var w=clampf(width(label,17)+14.,31.,61.)
	panel(x,y-15.,w,30.,alpha(BLACK,.93),alpha(tint,.78),4.)
	fit_text(label,x+w*.5,y+6.,17,tint,w-7.,1)
	return w

func battle_ui():
	var p=g.p
	var s=g.s
	if s.scene!=21 and (in_combat() or p.rage>0. or s.scene==4):rage_wheel()
	if s.duel or s.spar or s.act==21:duel_bar()
	elif s.battle==1 or (s.act!=19 and s.brawl==1 and s.brawl_engaged):morale()
	if p.combo_time>0. and p.combo>=2 and not g.debug:combo_count()
	if p.h_move!="" and p.h_id in [13,14,15,16]:flourish()
	if s.clash>0.:clash_bar()
	elif p.counter>0.:
		timed_prompt(app.keys_in("迎刃   /   {attack} 反击"),p.counter/.2,JADE)
	elif p.get("h_prompt_until",0)>s.tick and p.get("h_prompt","")!="":
		var color=CREAM if not p.h_prompt in ["落空","挥空","被挡"] else ALERT
		fit_text(p.h_prompt,56,294,27,color,339,0,true,5)
	if not s.arrows.is_empty():arrow_alerts()
func arrow_alerts():
	var p=g.p
	for bolt in g.s.arrows:
		if bolt.target!="hero":continue
		# A fired arrow is a moving threat even after the bowman's wind-up ends.
		var d=V(bolt.pos.x-p.pos.x,bolt.pos.z-p.pos.z)
		var vel=V(bolt.vel.x,bolt.vel.z)
		var eta=-d.dot(vel)/maxf(.001,vel.length_squared())
		if eta<=0. or eta>.47 or (d+vel*eta).length_squared()>.75:continue
		var normal=d.rotated(-p.yaw).normalized()
		var center=V(800,432)+normal*166.
		var side=normal.orthogonal()*11.
		poly([center+normal*17.,center+side,center+normal*4.,center-side],CREAM if eta<.16 else RED)
		var point=center-normal*11.
		txt("箭",point.x,point.y+5.,16,PALE,1,false,4)

func flourish():
	var p=g.p
	var label=IForms.NAMES[p.school_h][13]
	var remain=(p.h_length-p.h_frame)/60.
	# Multi-hit supers change motion repeatedly. Keep one continuous title.
	var fade=clampf(remain/.16,0.,1.) if p.h_id in [15,16] else 1.
	var x=1467.+(23.*clampf(1.-p.atk_t/.10,0.,1.) if p.h_id==13 else 0.)
	var y=380.-(label.length()-1)*24.
	var start=y-47.
	var end=y+(label.length()-1)*48.+49.
	# A brief ink stroke leaves the enemy, the horizon and escape routes clear.
	poly([V(x-43,start+13),V(x+40,start-14),V(x+32,end-29),V(x+8,end+6),V(x-7,end-17),V(x-32,end+16)],alpha(DEEP,.86*fade))
	poly([V(x-42,start-3),V(x-29,start-10),V(x-35,end+27)],alpha(RED,.94*fade))
	stroke(V(x+48,start-19),V(x+37,end-8),alpha(I_HUES[p.school_h],.92*fade),2.)
	diamond(V(x+38,end-7),6,alpha(CREAM,fade))
	for i in range(label.length()):
		txt(label[i],x,y+13.+i*48.,40,alpha(PALE if i else CREAM,fade),1,true)

func rage_wheel():
	var p=g.p
	var fury=clampf(p.rage,0.,200.)
	var casts=floori(fury/100.)
	var ready=casts>0 and not fury_blocked()
	var casting=p.h_move!="" and p.h_id in [13,14,15,16]
	var pos=V(1292,676)
	var glow=FLARE if casts else MUTE
	panel(pos.x,636,277,81,Color("491f1bee") if ready else Color("111b27ed"),alpha(glow,.59),9.)
	# Two independent 100-point rings. Never mask the first when filling the next.
	circle(pos,49.,BLACK)
	circle(pos,48.,alpha(glow,.82),1.4)
	if ready and not g.config.reduce_flash:
		var pulse=.5+.5*sin(g.s.time*4.)
		circle(pos,49.+pulse*4.,alpha(EMBER,.32+.39*pulse),2.)
	for i in range(2):
		var r=36.+7.*i
		var fraction=clampf(fury*.01-i,0.,1.)
		circle(pos,r,LINE,4.)
		if fraction>0.:
			draw_arc(pos,r,-PI*.5,TAU*fraction-PI*.5,56,FLARE if fraction==1. else EMBER,5.,true)
		diamond(pos+V(0,-r),3.,CREAM)
	txt(str(floori(fury)),pos.x,pos.y+2,26,PALE,1,true)
	txt("怒 气",pos.x,pos.y+22,15,glow,1)
	var key_width=ability_key("rage",1357,662,CREAM if ready else MUTE)
	fit_text(IForms.NAMES[p.school_h][13],1369+key_width,670,23,CREAM if ready else PALE,177-key_width,0,true)
	var status="还差 %d 怒"%ceili(100.-fury)
	if casts>0:status="可放 %d 次"%casts if ready else "已蓄 %d 次"%casts
	if casting:status="施展中"
	for i in range(2):
		diamond(V(1365+20*i,695),7.,FLARE if i<casts else INK,FLARE if i<casts else MUTE)
	fit_text(status,1404,701,17,glow,147)
func combo_count():
	var p=g.p
	var left=clampf(p.combo_time/1.25,0.,1.)
	var power=clampf((left-.9)*10.,0.,1.)
	var color=FLARE if p.combo>=6 else CREAM
	var x=49.
	var y=347.
	var fade=clampf(left*6.,0.,1.)
	poly([V(x-26,y-35),V(x+169,y-70),V(x+140,y-34),V(x+176,y-36),V(x+138,y+9),V(x-19,y+18)],alpha(BLACK,.76*fade))
	poly([V(x-19,y+8),V(x+172,y-26),V(x+139,y+3),V(x-21,y+14)],alpha(CINNABAR,.81*fade))
	fit_text(str(p.combo),x+66,y,58+power*9.,alpha(PALE,fade),85,2,true,4)
	txt("连 击",x+80,y-8,21,alpha(color,fade),0,true,4)
	rect(x-9,y+19,142,4,alpha(BLACK,.76*fade))
	rect(x-9,y+19,142*left,4,alpha(color,fade))
	if p.h_true>=2:txt("真连  %d"%p.h_true,x+60,y+49,18,alpha(CREAM,fade),1,true,4)

func duel_bar():
	var s=g.s
	var who=g.n.gang0 if s.act==21 else (g.n.master if s.spar else g.n.blade)
	var round_label=["切磋","一式 · 试锋","二式 · 回燕","三式 · 断竹"][clampi(s.duel_round,0,3)]
	var hp=clampf(who.hp/maxf(who.max_hp,1.),0.,1.)
	var poise=clampf(who.poise/60.,0.,1.)
	panel(574.,24.,452.,87.,Color("111c26e6"),alpha(GOLD,.58),10.)
	txt(who.title,601,55,22,PALE,0,true)
	txt(g.DRILLS[s.drill] if s.act==21 else round_label,998,54,18,CREAM,2)
	for i in range(3):
		if s.duel_round>0:diamond(V(784.+16.*i,47.),5.,GOLD if i<s.duel_round else INK,GOLD)
	slab(598.,65.,404.,12.,BLACK)
	if hp>0.:slab(598.,65.,maxf(14.,404.*hp),12.,RED)
	txt("架势",998,99,15,CREAM,2)
	rect(601.,88.,354.,6.,LINE)
	rect(601.,88.,354.*poise,6.,GOLD if poise>.25 else ALERT)

func morale():
	var s=g.s
	var y=230. if s.battle==1 else 183.
	var ratio=clampf(s.morale*.01,0.,1.)
	var line="各队士气" if s.battle==1 else "青衣帮士气"
	var detail="军旗在阵" if s.flag else "军旗已倒"
	if s.battle!=1:detail="第 %d 波"%s.wave if s.quick_fight else ""
	if s.act==18:detail="%d / 3 波"%(3-int(s.i_reinforcements/4.))
	panel(28,y-20,348,41,Color("121d27dc"),alpha(GOLD,.24),6.)
	txt(line,42,y+6,16,PALE)
	rect(131,y-3,143,7,LINE)
	if s.battle==1 and s.squads.size()>0:
		for i in range(s.squads.size()):
			var squad=s.squads[i]
			rect(131+i*14,y-6,11,13,ALERT if squad<30 else (GOLD if squad<75 else JADE))
	else:rect(131,y-3,143*ratio,7,CREAM if ratio>.33 else ALERT)
	txt(detail if detail!="" else "%d"%roundi(s.morale),358,y+6,16,CREAM,2)

func timed_prompt(label,ratio,tint):
	var w=maxf(134.,width(label,22)+48.)
	var x=800.-w*.5
	panel(x,536,w,46,alpha(DEEP,.9),tint,6.)
	txt(label,800.,566.,22,tint,1,true)
	rect(x+8,578,(w-16)*clampf(ratio,0.,1.),4,tint)

func clash_bar():
	var time=g.s.clash
	panel(484,574,632,116,Color("181b21f2"),GOLD,9.)
	txt(["剑压刃","掌封腕","腿架膝"][g.p.school_h],800,611,25,CREAM,1,true)
	var options=app.keys_in("{attack} 压制")
	if g.p.energy>=15.:options+=app.keys_in("     {evade} 侧步")
	if g.p.qi>=15.:options+=app.keys_in("     {point} 奇招")
	if g.p.rage>=100.:options+=app.keys_in("     {rage} 绝招")
	fit_text(options,800,654,20*sz,MUTE if time>1.05 else PALE,590,1)
	rect(508,670,584,6,LINE)
	rect(508,670,584.*clampf(time/1.2,0.,1.),6,ALERT if time<.4 else GOLD)
