extends "res://core/schools.gd"
## Kinetic fronts travel independently after the arm has finished. One input
## owns one target ledger, shared by all of its blades and its melee sweep.
func contact_book(seq):
	if not s.i_contacts.has(seq):
		s.i_contacts[seq]={}
		if s.i_contacts.size()>40:s.i_contacts.erase(s.i_contacts.keys()[0])
	return s.i_contacts[seq]

func cast_wave(origin,dir,radius,speed,life,index):
	if s.i_waves.size()>=48:s.i_waves.pop_front()
	s.i_waves.append({"pos":origin,"origin":origin,"dir":dir.normalized(),"school":p.school_h,
		"move":p.h_id,"speed":speed,"radius":radius,"age":0,"life":life,"side":p.h_side,
		"index":index,"seq":s.stats.attack,"chain":p.chain,"air":not p.ground})
	stat("发劲")

func release_wave():
	var id=p.h_id
	var family=p.school_h
	var d=p.dir
	var across=d.cross(UP)
	var origin=p.pos+UP*1.13
	var target_distance=6.
	var focus=p.i_focus
	if focus!="" and ready_person(n[focus]):
		var delta=n[focus].pos+UP*(.99+n[focus].get("launch",0.))-origin
		target_distance=maxf(flat(delta).length(),1.)
		d=(d*target_distance+UP*clampf(delta.y,-4.,3.1)).normalized()
	elif not p.ground:
		d=(d-UP*(.46 if id!=19 else .16)).normalized()
	if id==14:
		if not p.i_paid:
			p.i_paid=true
			p.rage=maxf(0.,p.rage-100.)
			stat(special_name())
			log_it("绝招",special_name())
			sound(["blades","dragon","cyclone"][family],p.pos)
		if family==0:
			cast_wave(origin,d.rotated(UP,.09*sin(2.7*p.i_strike)),1.58,.71,16,p.i_strike-1)
			sound("slash",p.pos+across*p.h_side)
		elif family==1:
			cast_wave(origin,d,2.34,.54,24,p.i_strike-1)
			fx("wind",p.pos,p.dir)
		else:
			cast_wave(origin,d,1.96,.42,12,p.i_strike-1)
			if p.i_strike%2==1:sound("vortex",p.pos)
		return
	if id in [15,16]:
		cast_wave(origin,d,3.24,.65,27,0)
		if family==0:
			for k in [-1,1]:cast_wave(origin,d.rotated(UP,k*.4),1.68,.61,22,k+2)
		if family==2:
			for k in range(1,6):cast_wave(origin,p.dir.rotated(UP,k*TAU/6.),1.9,.49,12,k)
		damage_props(p.pos,p.dir,4.3,-.28)
		fx("land",p.pos,p.dir)
		fx("burst",origin,p.dir)
		sound("boom",p.pos)
		stat("绝招收势")
		return
	if id==20 and family==0:
		# Real descending blades start above the character, clipped by eaves.
		var height=2.45*maxf(0.,land.trace(origin,origin+UP*2.45)-.07)
		var aim=origin+d*clampf(target_distance,1.2,8.)
		if focus=="":aim=p.pos+p.dir*4.-UP*.6
		for i in range(11):
			var lane=i%5-2
			var from=origin+UP*(height*(.69+.145*(i%3)))+across*(lane*.56)
			if not land.clear(origin,from):from=origin
			var tip=aim+across*(lane*.93)+p.dir*(int(i/5.)-1)*1.28
			if i==10:tip=aim
			cast_wave(from,tip-from,.51,.46+.035*(i%4),26,i)
		sound("nine",p.pos)
		return
	if id==18:
		var count=5 if family==0 else 3
		for i in range(count):
			var angle=(i-float(count-1)*.5)*(.23 if family==0 else .41)
			cast_wave(origin,d.rotated(UP,angle),1.14 if family==0 else 1.56,.5,23,i)
		sound(["nine","roar","vortex"][family],p.pos)
	elif id in [9,20]:
		cast_wave(origin,d,1.84,.48,10,0)
		if id==20 or p.chain==6:
			for k in range(1,5):cast_wave(origin,p.dir.rotated(UP,TAU*k/5.),1.33,.38,9,k)
			fx("burst",p.pos,p.dir)
			damage_props(p.pos,p.dir,2.8,-.37)
		sound("burst",p.pos)
	elif id in [3,11,17,19]:
		cast_wave(origin,d,1.63 if id==11 else 1.1,.57,22 if id in [3,11] else 13,0)
		sound("slash" if family==0 else "burst",p.pos)
	else:
		var life=9 if id in [4,5,7,8,10] else 6
		cast_wave(origin,d,1.19 if id in [4,8] else .69,.42,life,0)
		if id==4:
			for sign_dir in [-1,1]:
				cast_wave(origin,p.dir.rotated(UP,sign_dir*1.37),.93,.35,7,sign_dir+2)

func wave_contacts(w,from,tip):
	var book=contact_book(w.seq)
	var id=w.move
	var pool=[]
	var h=flat(w.dir).normalized()
	if h==Vector3.ZERO:h=p.dir
	var zone=w.radius+.23
	var x_limit=zone+w.speed+1.
	var cut=id in [11,14,15,16,18,20]
	for a in n.values():
		if not a.active or a.hp<=0. or a.down>0. or book.has(a.id):continue
		if absf(a.pos.x-tip.x)>x_limit or absf(a.pos.z-tip.z)>x_limit or not available_enemy(a):continue
		var chest=a.pos+UP*(a.get("launch",0.)+1.)
		var nearest=Geometry3D.get_closest_point_to_segment(chest,from,tip)
		var diff=chest-nearest
		if absf(diff.y)>minf(2.14,.78+w.radius*.62) or flat(diff).length_squared()>zone*zone:continue
		if (chest-w.origin).dot(w.dir)<-.22:continue
		# Width lies across the front. Large waves cannot hit an entire file
		# on frame one, or reach through the corner of a solid wall.
		if absf(diff.dot(w.dir))>.52 or not land.clear(nearest,chest):continue
		pool.append([w.origin.distance_squared_to(chest),a.id,chest])
	pool.sort_custom(func(a,b):return a[0]<b[0])
	for event in pool:
		var a=n[event[1]]
		if book.has(a.id) or not available_enemy(a):continue
		var point=event[2]
		var side=signf((a.pos-w.origin).dot(h.cross(UP)))
		var shove=h
		if w.school==1 and id in [14,15]:shove=(h*.62+h.cross(UP)*side*.81).normalized()
		var values=FORMS.numbers(w.school,id)
		var active=w.seq==s.stats.attack and p.h_id==id
		var blocked=a.guard and a.face.dot(-h)>.33 and a.disarm<=0.
		book[a.id]=true
		var before=a.poise
		if blocked and a.poise>values[1]:
			a.poise-=values[1]
			a.h_pressure=s.tick
			a.h_blocked=true
			a.impact=h
			a.push=h*1.55
			a.hit=.115
			fx("spark",point,-h)
			if book.size()==1:sound("guard",point)
			if active:
				g.fight.mark_contact(a,"guard")
				prompt_h("架住")
			stat("挡劲")
			if a.weapon=="shield" or not cut:return true
			continue
		if blocked:
			a.guard=false
			a.poise=0.
			a.h_break=s.tick+30
			fx("crack",point,h)
			stat("破架")
			if id not in [14,15,16]:award(w.seq,20)
		if active:g.fight.mark_contact(a,"lift" if id==7 else "hit")
		var force=FORMS.FORCE[w.school][id]
		if w.chain==5 and id==5:force=1.45
		a.h_part="chest"
		var type=FORMS.variety(w.school,id)
		if not g.fight.hit_npc(a,values[0],values[1],shove,force,"hero",type,point,w):continue
		if w.school==1 and id in [14,15]:stat("掌浪命中")
		if w.school==0:stat("剑气命中")
		var row={"tick":s.tick,"input":-1,"seq":w.seq,"move":FORMS.PREFIX[w.school]+str(id),"result":"破架" if blocked else "气劲","id":a.id,
			"point":point,"poise":[before,a.poise],"hero_ready":p.h_start+p.h_length,"foe_ready":s.tick+roundi(a.stun/STEP)}
		s.h_trace.append(row)
		if s.h_trace.size()>128:s.h_trace.pop_front()
		if not cut and id not in [4,8,9,17,19]:return true
	return false

func step_waves():
	for i in range(s.i_waves.size()-1,-1,-1):
		if i>=s.i_waves.size():continue
		var w=s.i_waves[i]
		var from=w.pos
		var tip=from+w.dir*w.speed
		var extent=land.trace(from,tip)
		var wall=extent<.999
		if wall:tip=from.lerp(tip,extent)
		var spent=extent<=.001 or wave_contacts(w,from,tip)
		w.pos=tip
		w.age+=1
		if wall:
			fx("spark",tip,-w.dir)
			if w.move in [9,11,14,15,16,18,20]:
				g.story.smash_wood(tip-UP*.64,w.dir,1.08,-.36)
		if wall or spent or w.age>=w.life:
			if i<s.i_waves.size():s.i_waves.remove_at(i)

