extends RefCounted
## The simulator and the actor mesh sample the very same articulated strike.
## Local axes are +X to the right, +Y up, -Z forward. No scene nodes, wall
## clock, random calls, or implicit pose history enter this calculation.
const UP=Vector3.UP
const R=Vector3.RIGHT
const F=Vector3.FORWARD
const BLADE=1.191
const Form=preload("res://core/h_forms.gd")

static func joint(a:Vector3,b:Vector3,upper:float,lower:float,pole:Vector3)->Vector3:
	var d=clampf(a.distance_to(b),.03,upper+lower-.001)
	var axis=a.direction_to(b)
	var x=(d*d+upper*upper-lower*lower)/(2.*d)
	var out=pole.slide(axis)
	if out.length_squared()<.0001:out=axis.cross(R if absf(axis.x)<.95 else UP)
	return a+axis*x+out.normalized()*sqrt(maxf(.0,upper*upper-x*x))

static func local_frame(p)->Basis:
	var direction=p.get("dir",p.face)
	if direction.length_squared()<.001:direction=p.face
	return Basis(UP,-atan2(direction.x,-direction.z))

static func weapon(p,frame=-1)->Array:
	var strike=pose(p,frame)
	var xf=Transform3D(local_frame(p),p.pos)
	return [xf*strike.root,xf*strike.tip]

static func pose(p,frame=-1)->Dictionary:
	var t=float(p.h_frame if frame<0 else frame)
	var part=int(p.get("i_strike",1))
	var link=p.get("chain",0)
	var side=p.get("h_side",1.)
	var air=not p.get("ground",true)
	var hp=sample(str(p.h_move),t,int(p.h_wind),int(p.h_active),int(p.h_length),side,link>=2,air,part)
	# Blend the previous follow-through into the next windup. Reconstruct
	# the previous key from the sequence so a saved pose has no pose cache.
	# Complete the blend before the sweep's first pair of active samples.
	var span=minf(3.,p.h_wind-1.)
	if t>=span or not p.has("school_h"):return hp
	var from_id=0
	var previous_side=side
	var prev_air=air
	var previous_part=part
	var clip=0
	if link>=2 and link<=Form.SERIES.size() and hp.id==Form.SERIES[link-1]:
		from_id=Form.SERIES[link-2]
		prev_air=link>=5
		clip=6
	elif hp.id in [14,15,16]:
		from_id=13 if hp.id==14 and part<=1 else 14
		previous_side=-side if from_id==14 else side
		previous_part=part-1 if hp.id==14 else part
	if from_id>0:
		var times=Form.TIMES[p.school_h][from_id]
		var duration=times[0]+times[1]+times[2]
		var end=times[0]+clip if clip else duration-1
		var prior=sample(Form.PREFIX[p.school_h]+str(from_id),end,times[0],times[1],duration,previous_side,from_id==4,prev_air,previous_part)
		mix_pose(hp,prior,smoothstep(.0,span,t))
	return hp

static func mix_pose(h,prior,u):
	for key in ["head","torso","pelvis","spin"]:
		h[key]=prior[key].slerp(h[key],u)
	for key in ["edge","toe"]:
		h[key]=prior[key].slerp(h[key],u).normalized()
	for key in ["center","wrist","left_wrist","ankle","left_ankle"]:
		h[key]=prior[key].lerp(h[key],u)
	h.skull=h.center+h.torso.y*.603+h.head.y*.171
	for sign_side in [-1.,1.]:
		var k="left_" if sign_side<0. else ""
		var shoulder=h.center+h.torso*Vector3(.239*sign_side,.494,0.)
		var hip=h.center+R*.113*sign_side
		var elbow_axis=prior[k+"elbow"].lerp(h[k+"elbow"],u)-shoulder
		var knee_axis=prior[k+"knee"].lerp(h[k+"knee"],u)-hip
		h[k+"wrist"]=shoulder+(h[k+"wrist"]-shoulder).limit_length(.602)
		h[k+"ankle"]=hip+(h[k+"ankle"]-hip).limit_length(.868)
		h[k+"knee"]=joint(hip,h[k+"ankle"],.445,.426,knee_axis)
		h[k+"elbow"]=joint(shoulder,h[k+"wrist"],.304,.3,elbow_axis)
	h.root=h.knee if h.kick else h.wrist
	h.tip=h.ankle+h.toe*.18 if h.kick else h.wrist+h.edge*(.149 if h.palm else BLADE)

# The swept segment determines the first contact. Afterwards the sword
# arm yields to the recorded point rather than passing through clothing or
# a raised shield while the simulation waits in hit stop. The sword never
# changes length and the correction cannot affect the next sweep test.
static func visual(p,now:int)->Dictionary:
	var hp=pose(p)
	if p.get("charging",false):
		var progress=smoothstep(.066,.31,p.charge)
		return sample(p.h_move.left(1)+"11",2.+progress*3.1,10,5,40,p.h_side)
	if not p.h_move.begins_with("S") or p.h_kind not in ["hit","guard","clash","break","lift","wall"]:return hp
	var point=p.get("h_meta",{}).get("point",null)
	if not point is Vector3 or not point.is_finite():return hp
	var dt=now-int(p.h_contact)
	if dt<0 or dt>8:return hp
	var blocked=p.h_kind in ["guard","clash","wall"]
	var back=1.-smoothstep(1.,8.,dt)
	var local=local_frame(p).inverse()*(point-p.pos)
	var shoulder=hp.center+hp.torso*Vector3(.239,.494,0.)
	var aim=hp.edge
	var wrist=hp.wrist
	if hp.id in [1,2,5,10,15] or blocked:
		var travel=(hp.tip-local).dot(aim)
		if travel>.0:
			wrist=wrist.lerp(local-aim*(BLADE+.012),back)
		if blocked:
			var peel=smoothstep(.0,4.,dt)*back
			wrist+=Vector3(.19,.09,.18)*peel
			aim=aim.rotated(R,.72*peel).rotated(UP,-.39*peel)
		wrist=shoulder+(wrist-shoulder).limit_length(.602)
		if travel>.0 and not blocked and local.distance_to(wrist)>.42:
			aim=aim.slerp(wrist.direction_to(local),back).normalized()
		hp.root=wrist
		hp.wrist=wrist
		hp.elbow=joint(shoulder,wrist,.304,.30,Vector3(.51,-.62,.27))
		hp.edge=aim
		hp.tip=wrist+aim*BLADE
	return hp
static func sample(move:String,frame:float,wind:int,active:int,length:int,side:float=1.,linked:bool=false,airborne:bool=false,pulse:int=1)->Dictionary:
	var id=int(move.substr(1))
	var sword=move.begins_with("S")
	var palm=move.begins_with("P")
	var kick=not (sword or palm)
	var sign_side=-1. if side<0 else 1.
	# Alternate cutting planes within one release. The simulation resets
	# the sub-stroke clock for each contact, not the player's facing.
	var volley=id==14 or (id==15 and kick)
	var last=id==16 if kick else id==15
	var alt=1. if pulse%2==1 else -1.
	var air=airborne
	var rising=id in [3,7] and (id!=3 or sword)
	var overhead=id in [9,11,16,20] or (last and sword)
	var sweep=id in [4,6,8,12,18] or (kick and id in [14,15,17,19]) or (sword and id==14 and pulse%3!=0)
	var wide=id in [4,8,15,18,19]
	var heavy=id in [5,6,7,9,11,14,15,16,17,18,19,20]
	var held=id==13
	var coil=smoothstep(-.3,maxf(1.,wind*.52),frame)
	if held:coil=smoothstep(-.1,maxf(1.,length*.82),frame)
	var strike=smoothstep(wind*.48,maxf(1.,wind),frame) if not held else .0
	var beat=clampf((frame-wind)/maxf(1.,active-1.),0.,1.)
	var follow=smoothstep(wind+active-.5,float(maxi(wind+active+1,length-1)),frame)
	var drive=strike*(1.-follow)
	var ready=coil*(1.-follow)
	var cocked=ready-drive
	# Horizontal cuts cross centre partway through the contact interval. Point
	# attacks stay extended until the elbow releases into the follow-through.
	var arc=sign_side*(beat*2.-1.)*(1.13 if wide else .61) if sweep else .0
	# When linked, the tip is already on the centre line. Roll the wrist
	# and carry the strike outward instead of resetting into a wide cut.
	if linked and id==4:
		arc=sign_side*lerpf(-.055,1.33,beat)
	if id==18:arc=sign_side*(beat*2.-1.)*1.43
	if volley and sweep:arc=sign_side*(beat*2.-1.)*.92
	var yaw=arc*drive
	var dip=(.23 if heavy else .13)*cocked
	var advance=(.085 if sword else (.28 if palm else .59))*drive
	var center=Vector3(.046*sign_side*ready,.84-.113*ready-dip,.094*cocked-advance)
	if id==1 and sword:center.z*=.48
	if id==5:center.y-=.085*ready
	if id==7:center.y+=.141*drive*beat
	if held:center.y-=.095*coil
	if id==7:center.z-=.093*drive
	if id==4:center.x+=sign_side*.09*cocked
	if palm and id==4:
		# The outside foot plants wide; the heel of the hand still reaches
		# back across the original opponent's centre line.
		center+=Vector3(-.086*sign_side,.0,-.088)*drive
	if id==1:
		center.x+=.114*cocked
		center.y-=.068*cocked
	if id in [5,17,19]:
		center.z-=.104*drive
		center.x+=sign_side*(.19*cocked-.118*drive)
	if id in [9,16,20] or last:
		center.y-=.16*drive*beat
		center.z-=.088*drive
	var lean=lerpf(-.085,.08,cocked)+drive*(-.181 if sword else -.57)
	var twist=(-.79*cocked+.71*drive) if not kick else .71*cocked-1.07*drive
	var tilt=.0
	if sweep:
		twist+=.85*yaw-sign_side*.39*cocked
		tilt=-sign_side*.22*drive
	if kick:
		lean=.12*ready+(.60 if not air else .92)*drive
		tilt+=.19*drive
		center.z-=.066*drive
		if air:center.y+=.24*drive
		if id==6:center.y-=.18*drive
		if id==7:lean+=.38*drive*beat
	elif air:lean-=.48*drive
	if palm and id in [5,11,13,14,15,17,20]:
		twist*=.57
		center.y-=.065*ready
	if id==1 and sword:
		twist-=.36*cocked
		tilt+=.19*cocked
	if id==7:
		lean+=(-.31*cocked+.22*drive*beat)
		tilt+=.26*(beat-.63)*drive
	if id==5 or id==19:
		lean+=(-.29 if sword else (-.15 if palm else .26))*drive
		tilt+=sign_side*.33*drive
	if volley:
		lean+=drive*(-.14 if palm else .31*alt)
		tilt+=sign_side*.37*ready
		if kick:lean+=.43*drive
	if last:
		twist+=(-.45 if sword else .22)*cocked
		lean+=.27*cocked-.32*drive*beat
	if id==17:tilt+=sign_side*(.36*cocked-.29*drive)
	if id==18:tilt+=sign_side*(.32-.54*beat)*drive
	if id==20:lean-=.48*drive*beat
	if held:
		twist=lerpf(.18,-1.14 if sword else (.32 if palm else .87),coil)
		lean=lerpf(-.08,-.49 if sword else (.11 if palm else -.29),coil)
		tilt=sign_side*.25*coil
	var torso=Basis(R,lean)*Basis(Vector3.BACK,tilt)*Basis(UP,twist)
	var shoulder=center+torso*Vector3(.239,.494,0.)
	var hand=shoulder+Vector3(.05,-.23,-.39)
	var axis=Vector3(.14,-.22,-.97).normalized()
	var foot=Vector3(.218,.092,-.16)
	var hip=center+Vector3(.113,0.,0.)
	var heel_dir=F
	var ankle=foot
	var root=Vector3.ZERO
	var tip=Vector3.ZERO
	if sword:
		var draw=shoulder+Vector3(.113,-.21,.061)
		var poise=Vector3(.14,.13,-.98)
		var cut=Vector3(.02,1.17,-.55)
		var edge=F
		if id==1:
			# Draw from the opposite hip. The point is already down the
			# line at the first live sample, opening into the following turn.
			draw=center+Vector3(-.118,.159,-.205)
			poise=Vector3(-.74,-.185,.67)
			cut.y=1.27
			edge=F.rotated(UP,-beat*.24).rotated(R,.20*beat)
		if id==2:cut.y=1.02
		if id==5:cut.y=.89;poise=Vector3(.12,-.27,-.94)
		if id in [10,17]:cut.y=1.31;poise=Vector3(-.83,.49,-.36)
		if id==17:
			draw=shoulder+Vector3(.07,.28,-.32)
			edge=F.rotated(R,-.18*beat)
		if id==19:
			draw=shoulder+Vector3(.43,.16,.32)
			poise=Vector3(.45,.34,.85)
			cut=Vector3(-.056,1.1,-.84)
			edge=F.rotated(R,-.09)
		if volley and not sweep:
			draw=shoulder+Vector3(.11,.25,-.08)
			poise=Vector3(.23,.92,-.38)
			cut=Vector3(.0,1.26,-.79)
			edge=F.rotated(R,-.25*beat)
		if held:
			poise=Vector3(.84,-.31,.48)
			draw=shoulder+Vector3(.42,-.18,.23)
		elif sweep:
			draw=shoulder+Vector3(.42*sign_side,.172,-.202)
			poise=F.rotated(R,.41).rotated(UP,-sign_side*1.54)
			cut=F.rotated(UP,arc)*.54+UP*(1.25-.25*beat)
			edge=F.rotated(R,(.33-.69*beat)*sign_side).rotated(UP,arc)
			if id==8:cut.y-=.24;edge.y-=.27
			if linked and id==4:
				draw=shoulder+Vector3(.14,.09,-.14)
				poise=Vector3(.29,.19,-.94)
				edge=F.rotated(R,(.115-.49*beat)*sign_side).rotated(UP,arc)
			if id==14:
				cut.y+=sign_side*(.31-.53*beat)
				edge=F.rotated(R,sign_side*(.56-1.12*beat)).rotated(UP,arc)
			if id==18:
				cut.y+=sign_side*(.436-.74*beat)
				edge=F.rotated(R,sign_side*(.66-1.26*beat)).rotated(UP,arc)
		elif rising:
			draw=shoulder+Vector3(.17,-.41,-.12)
			poise=Vector3(.32,-.73,-.58)
			cut=Vector3(.037,.76+.56*beat,-.54)
			edge=F.rotated(R,-.41+.93*beat)
		elif overhead:
			draw=shoulder+Vector3(.04,.47,.02)
			poise=Vector3(.18,.93,.33)
			cut=Vector3(.056,1.4-.66*beat,-.54)
			edge=F.rotated(R,.36-1.13*beat-(.34 if air else .0))
			if id==20:
				draw=shoulder+Vector3(.36,.29,.15)
				cut=Vector3(-.26,.93-.46*beat,-.62)
				edge=F.rotated(R,-.54-.61*beat)
		hand=hand.lerp(draw,cocked).lerp(cut,drive)
		axis=axis.lerp(poise.normalized(),cocked).lerp(edge.normalized(),drive).normalized()
	elif palm:
		var draw=shoulder+Vector3(.01,-.352,.062)
		if overhead:draw=shoulder+Vector3(.28,.32,-.16)
		if id==7:draw=shoulder+Vector3(-.12,-.47,-.24)
		var height=1.12
		if id==7:height=.59+.80*beat
		if id==2:height=.97
		if id==9:height=.89-.84*beat
		if id==11:height=1.27-.42*beat
		if id==8:height=.93-.4*beat
		var aim=F.rotated(UP,arc*.78)+UP*(height-1.1)
		var palm_end=aim.normalized()*1.3+UP*1.08
		if id in [5,11,14,15,17,20]:palm_end.x=.14
		if held:draw=shoulder+Vector3(.14,-.17,-.23)
		if id==14:
			draw=shoulder+Vector3(.18,.38*alt,-.12)
			palm_end.y+=.14*alt
		if id in [15,17]:
			draw=shoulder+Vector3(.25,.24,.19)
			palm_end.y+=.13-.24*beat
		if id==19:palm_end.y+=.24-.58*beat
		if id==20:
			palm_end.y=.62-.44*beat
			palm_end.z=lerpf(-1.24,-.94,beat)
			aim=Vector3(0.,-.87,-.49)
		hand=hand.lerp(draw,cocked).lerp(palm_end,drive)
		axis=aim.normalized()
	else:
		var height=.82
		if id==1:height=.50
		if id==3:height=.74
		if id==6:height=.20
		if id==7:height=.38+1.08*beat
		if id==8:height=1.07-.44*beat
		if id==10:height=1.13
		if volley:height=1.1+.31*alt
		if id==17:height=.61+.84*beat
		if id==19:height=1.34-.75*beat
		if overhead:height=1.47-1.43*beat
		var bearing=F.rotated(UP,arc)
		var knee_up=hip+Vector3(.09,.018,-.347)
		if overhead:knee_up=hip+Vector3(.09,.61,-.33)
		if held:knee_up=hip+Vector3(.10,.19,-.35)
		var target=bearing*1.61+UP*height
		foot=foot.lerp(knee_up,cocked).lerp(target,drive)
		heel_dir=F.lerp((bearing+UP*(height-.71)*.59).normalized(),drive).normalized()
		hand=shoulder+Vector3(.18+.371*drive,.09-.36*drive,-.37+.49*drive)
	# Work in one body frame right through the launch, aerial arc and
	# landing. The same transform drives the collision sweep and the rig.
	var motion=choreography(id,frame,wind,active,length,sign_side,air,kick,palm,volley,pulse,drive,cocked)
	var turn=motion.turn
	center.y+=motion.lift
	hip=center+Vector3(.113,0.,0.)
	hand=center+turn*(hand-center+UP*motion.lift)
	torso=turn*torso
	axis=turn*axis
	shoulder=center+torso*Vector3(.239,.494,0.)
	heel_dir=turn*heel_dir
	foot=center+turn*(foot-center+UP*motion.lift)
	if not air:foot.y=maxf(.092,foot.y)
	ankle=hip+(foot-hip).limit_length(.868)
	hand=shoulder+(hand-shoulder).limit_length(.602)
	var knee=joint(hip,ankle,.445,.426,turn*(Vector3(.18+.4*drive,-.08,-1.)+UP*(drive if kick else .0)))
	var elbow=joint(shoulder,hand,.304,.300,turn*Vector3(.45,-.54,.62))
	if sword:root=hand;tip=hand+axis*BLADE
	elif palm:root=hand;tip=hand+axis*.149
	else:root=knee;tip=ankle+heel_dir*.18
	var result={"id":id,"torso":torso,"center":center,"torque":twist,"prep":ready,"cocked":cocked,"drive":drive,"root":root,"tip":tip,"wrist":hand,"elbow":elbow,"edge":axis,"knee":knee,"ankle":ankle,"toe":heel_dir,"kick":kick,"palm":palm,"air":air,"heavy":heavy,"sweep":sweep,"follow":follow}
	complete_pose(result,motion,beat,sign_side)
	return result

# The acrobatic turns finish on the foot plant. Even on a short attack the
# blade passes through its authored aim at the start of the active interval.
# No camera-relative offsets are applied to a striking hand or foot.
static func choreography(id,t,wind,active,length,side,air,kick,palm,volley,pulse,drive,cocked):
	var take=smoothstep(0.,maxf(float(wind),1.),t)
	var release=smoothstep(wind+active-.5,maxf(wind+active+.5,length-1.),t)
	var rise=sin(PI*take)
	var turn=.0
	var roll=.0
	var pitch=.0
	var lift=.0
	var tuck=.0
	var accent=1. if pulse%2 else -1.
	match id:
		2:
			roll=-side*.31*rise
		3:
			# Flick the blade under the opposing guard, then back somersault.
			var flip=smoothstep(.0,.92,release)
			pitch=TAU*flip
			tuck=sin(PI*flip)
			lift=.47*tuck
		4,12,18:
			# The lead foot pivots first. Wrists and scarf finish the arc.
			turn=side*TAU*take
			roll=-side*(.48 if kick else .29)*rise
			tuck=rise*(.85 if kick else .41)
			lift=rise*(.23 if kick else .11)
		5:
			if air:roll=side*TAU*take;tuck=rise
			else:turn=-side*1.19*rise
		6:
			roll=-side*.46*rise
			pitch=-.24*rise
		7:
			if kick:turn=-side*TAU*take
			else:roll=-side*.43*rise
		8:
			turn=side*TAU*take
			roll=side*rise*(1.12 if kick else .85)
			tuck=rise
		9,16:
			pitch=-TAU*take
			tuck=rise
			lift=.53*rise
		13:
			var open=smoothstep(0.,maxf(1.,length*.95),t)
			turn=(.66 if palm else -1.06)*sin(PI*open)
			roll=side*.23*sin(PI*open)
		14,15:
			if volley and kick:
				turn=TAU*take
				roll=.96*rise
				tuck=rise
				lift=.17*rise
			elif volley and palm:
				turn=-side*1.32*rise
				roll=side*.23*rise
			elif volley:
				# Spiral, cross-cut, then a straight thrust on each third beat.
				if pulse%3==0:turn=side*1.51*rise
				else:turn=-side*1.27*rise
				roll=side*rise*(.82 if pulse%3==1 else -.62)
				tuck=rise
			elif not palm:
				pitch=-TAU*take
				roll=side*.73*rise
				lift=.54*rise
				tuck=rise
			else:
				turn=-.82*rise
				pitch=.47*rise
		17:
			turn=side*(TAU*take if kick else -1.36*rise)
			roll=side*(.56 if palm else -.84)*rise
			tuck=rise*.58
			lift=rise*.16
		19:
			# The axis runs along the direction of travel, like a swallow roll.
			roll=-side*TAU*take
			pitch=-1.03*rise
			tuck=rise
			lift=.55*rise
		20:
			if kick:pitch=-TAU*take
			else:
				turn=-side*TAU*take
				pitch=(.58 if palm else .39)*rise
			lift=.49*rise
			tuck=rise
	var spin=Basis(UP,turn)*Basis(Vector3.BACK,roll)*Basis(R,pitch)
	return {"turn":spin,"lift":lift,"tuck":tuck,"accent":accent,"flare":maxf(tuck,drive if air else cocked*.72)}

# Solve the balancing arm and both legs as part of the same pose. This keeps
# the belt, hair, back scabbard and afterimages in phase with the body.
static func complete_pose(h,motion,beat,side):
	var spin=motion.turn
	var center=h.center
	var coil=h.cocked
	var drive=h.drive
	var bend=motion.tuck
	var strike=h.id
	var pelvis=spin*Basis(UP,h.torque*.47)
	var head=spin.slerp(h.torso,.36)
	h.skull=center+h.torso*UP*.603+head*UP*.171
	h.head=head
	h.pelvis=pelvis
	h.spin=spin
	h.flare=motion.flare
	var shoulder=center+h.torso*Vector3(-.239,.494,0.)
	var help=Vector3(.11,.018,-.41)
	var reach=Vector3(-.41,.143,.371)
	if h.palm and strike in [5,6,11,13,14,15,17,20]:
		help=Vector3(-.128,-.29,.04)
		reach=Vector3(.147,.112,-.544)
		if strike==14:reach.y=-.19*motion.accent
		if strike==20:reach=Vector3(-.11,-.441,-.283)
	elif h.kick:
		help=Vector3(.093,.117,-.299)
		reach=Vector3(-.46,.244,.27)
		if strike in [9,16,20]:reach=Vector3(-.51,.21,-.1)
	elif strike in [9,11,15,20]:
		help=Vector3(-.26,.42,-.085)
		reach=Vector3(-.51,.173,.229)
	elif strike in [2,5,17,19]:
		help=Vector3(.04,.219,-.407)
		reach=Vector3(-.17,.08,.56)
	elif strike==7:
		help=Vector3(-.16,-.313,-.36)
		reach=Vector3(-.45,-.351,.12)
	elif strike==13:help=Vector3(.249,.314,-.381)
	elif strike==14:reach=Vector3(-.39,.33*side,.316)
	var guard=Vector3(.079,-.09,-.387)
	var balance=guard.lerp(help,coil).lerp(reach,drive)
	h.left_wrist=shoulder+spin*balance.limit_length(.602)
	h.left_elbow=joint(shoulder,h.left_wrist,.304,.3,spin*Vector3(-.38,-.51,.62))
	for sign_side in [-1.,1.]:
		if sign_side>0. and h.kick:continue
		var rear=sign_side<0.
		var hip=center+R*(.113*sign_side)
		var stance=.43 if h.heavy else .29
		var foot=Vector3((.152+.125*h.prep)*sign_side,.092,-sign_side*(.106+stance*h.prep))
		if rear:foot.z+=center.z*.44
		if h.kick:foot.z=-.13-.31*h.prep
		if h.air:
			foot=center+(Vector3(-.24,-.50,.57) if rear else Vector3(.194,-.25,-.409))
			if strike in [5,19]:foot=center+Vector3(.226*sign_side,-.33+.22*sign_side,.667+.134*sign_side)
			if strike in [9,16,20]:foot=center+Vector3(.254*sign_side,-.42-.19*sign_side,.26-.34*sign_side)
		else:
			if not rear:foot.y+=sin(PI*clampf(coil,0.,1.))*.144
			var available=.868*.868-pow(foot.y-center.y,2)-pow(foot.x-hip.x,2)
			var stride=sqrt(maxf(0.,available))
			foot.z=clampf(foot.z,center.z-stride,center.z+stride)
		if bend>.0:
			var tucked=Vector3(.224*sign_side,-.279-.14*sign_side,.27-.38*sign_side)
			foot=foot.lerp(center+tucked,bend)
		foot=center+spin*(foot-center+UP*motion.lift*(.0 if h.air else 1.-bend))
		foot.y=maxf(foot.y,.092)
		foot=hip+(foot-hip).limit_length(.868)
		var knee=joint(hip,foot,.445,.426,spin*Vector3(.31*sign_side,.17+bend*.53,-1.))
		if rear:
			h.left_ankle=foot
			h.left_knee=knee
		else:
			h.ankle=foot
			h.knee=knee

# The blade telegraphs before the release. A feint shares the high guard
# for the first 18 simulation ticks, then withdraws into a short point.
static func enemy(a,age=-1.)->Array:
	var data=enemy_pose(a,age)
	var xf=Transform3D(Basis(UP,-atan2(a.aim.x,-a.aim.z)),a.pos+UP*a.get("launch",.0))
	return [xf*data.wrist,xf*data.tip]

static func enemy_pose(a,age=-1.)->Dictionary:
	var t=float(a.atk_t) if age<.0 else float(age)
	var wind=maxf(.016,a.wind)
	var release=t-wind
	var recover=smoothstep(.065,maxf(a.rec,.071),release)
	var prep=smoothstep(.0,minf(wind*.51,.173),t)*(1.-recover)
	var extend=smoothstep(maxf(.0,wind-minf(.16,wind*.52)),wind,t)*(1.-recover)
	var cut=a.attack=="cut"
	var high=a.attack=="cleave"
	var spear=a.attack=="thrust"
	var feint=(1.-smoothstep(.273,.378,t))*(1.-extend) if a.get("h_feint",false) else .0
	var coil=prep-extend
	var pass_by=smoothstep(.0,.118,release)*(1.-recover)
	var yaw=-.91*coil+.75*extend
	if cut:yaw+=pass_by*.92
	var torso=Basis(R,.092*coil-.38*extend)*Basis(UP,yaw)
	var center=Vector3(.09*coil,.845-.14*prep,.079*coil-.155*extend)
	var shoulder=center+torso*Vector3(.239,.494,0.)
	var hand=shoulder+Vector3(.123,-.15,.063)
	var edge=Vector3(.03,.18,-.98)
	var raised=shoulder+Vector3(.17,.496,-.08)
	var vertical=Vector3(.08,.95,.26)
	var draw=hand.lerp(raised,feint)
	var target=Vector3(.036,1.13,-.83)
	var slash=F
	if high:
		draw=raised
		edge=vertical
		target.y-=.373*pass_by
		slash=F.rotated(R,-.717*pass_by)
	elif cut:
		draw=shoulder+Vector3(.47,.214,-.172)
		edge=F.rotated(R,.53).rotated(UP,-1.52)
		slash=F.rotated(UP,1.321*pass_by).rotated(R,-.233*pass_by)
		target+=Vector3(-.49,-.16,.29)*pass_by
	elif spear:
		edge=Vector3(.135,.39,-.91)
		target.y=.96
	elif a.attack=="stab":
		edge=edge.lerp(vertical,feint)
		target.y=1.19
	var rest=shoulder+Vector3(.072,-.302,-.364)
	hand=rest.lerp(draw,coil).lerp(target,extend)
	hand=shoulder+(hand-shoulder).limit_length(.602)
	edge=Vector3(.09,.29,-.95).lerp(edge,coil).lerp(slash,extend).normalized()
	var tip=hand+edge*(2.26 if spear else BLADE)
	return {"wrist":hand,"tip":tip,"edge":edge,"torso":torso,"center":center,"drive":extend,"prep":prep,"cocked":coil,"torque":yaw,"heavy":high,"feint":feint}

