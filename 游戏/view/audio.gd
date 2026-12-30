extends Node
## Original procedural sound effects. No samples or music are fetched.
const SR=22050
var samples={}
var voices=[]
var head=0
var rain
var river
var breeze
var active=false
var rng=RandomNumberGenerator.new()
var duck=0.
# Each transient carries its own attack, body and tail. One voice per
# accent keeps large sweep attacks from summing a crowd of identical hits.
const DURATION={"wind":.52,"finish_steel":.88,"finish_gust":.95,"heavy":.42,"crash":.55,"dodge":.41,"ready":.78,"burst":.54,
	"surge":.83,"boom":1.04,"slash":.365,"clash":.68,"arrow":.3,
	"dragon":1.43,"roar":1.23,"shell":.88,"vortex":.89,"nine":.68,"blades":1.37,"flash":.67,"ray":.29,"cyclone":.76}
const IMPULSES=["wind","finish_steel","finish_gust","heavy","hit","parry","crack","surge","boom","burst","crash","guard","slash","clash","dodge","hurt","arrow",
	"dragon","roar","shell","vortex","nine","blades","flash","ray","cyclone"]
const CONTACT=["heavy","hit","hurt","boom","guard","slash","parry","clash"]
var struck_voices={}
var long_voice
var wake=[]
var last_session=-1
var last_cloth=-9
var last_crash=-9
var last_steel=-9
func build():
	rng.seed=41162
	for key in ["bell","foot","wood","tile","metal","wall","jump","kick","grip","splash","evade","slip","land","hoof",
		"listen","coin","success","alarm","warn","sword","guard","parry","hurt","swing","hit","select","crack","thunder"]:
		samples[key]=make(key)
	for i in range(14):
		var a=AudioStreamPlayer2D.new()
		a.max_distance=1450.
		a.attenuation=1.
		a.panning_strength=.7
		add_child(a)
		voices.append(a)
	long_voice=voices.pop_back()
	rain=bed("rain")
	river=bed("river")
	breeze=bed("breeze")
	for key in DURATION:samples[key]=make(key)
	active=true
func bed(key):
	var v=AudioStreamPlayer.new()
	add_child(v)
	v.stream=make(key,true)
	v.volume_db=-80.
	v.play()
	return v
func make(key,ambient=false):
	var wav=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=SR
	var duration={"bell":1.48,"success":.75,"alarm":.66,"select":.09,"warn":.33,"splash":.46,"listen":.58,"parry":.46,"thunder":1.84,"sword":.36,"metal":.5,"slip":.36}.get(key,.206)
	if ambient:duration=2.76
	elif DURATION.has(key):duration=DURATION[key]
	elif key=="crack":duration=.39
	elif key=="parry":duration=.56
	var count=int(duration*SR)
	var bytes=PackedByteArray()
	bytes.resize(count*2)
	var smooth=0.
	var low=0.
	var drip=0.
	var hz={"foot":90.,"wood":163.,"tile":297.,"wall":120.,"hoof":124.,"land":64.,"kick":83.,"grip":122.,"hit":74.,"hurt":55.,"guard":163.,"crack":103.}.get(key,96.)
	for i in range(count):
		var t=float(i)/SR
		var u=t/duration
		var peak=minf(1.,t*670.)
		var noise=rng.randf_range(-1.,1.)
		smooth=lerpf(smooth,noise,.22)
		low=lerpf(low,noise,.039)
		var metal=sin(t*TAU*829.)+.43*sin(t*TAU*1243.)+.29*sin(t*TAU*2185.)
		var tone=0.
		match key:
			"bell":tone=metal*.49*exp(-4.35*t)+.22*sin(t*TAU*627.)*exp(-6.*t)
			"alarm":tone=(.41*sin(t*TAU*(313.+27.*sin(t*12.)))+.28*metal)*exp(-3.9*t)
			"select":tone=(sin(t*TAU*770.)*.45+noise*.17)*exp(-t*57.)
			"success","coin","metal":
				tone=(metal*.46+smooth*.39+sin(t*TAU*(1718. if key=="coin" else 456.))*.17)*exp(-u*5.56)
			"guard":
				# Dull blade-on-blade scrape. The long high chime belongs only
				# to an actual deflection, so two guards never sound like one.
				var scrape=sin(TAU*(538.*t+9.7*(1.-exp(-12.*t))))
				var edge=sin(TAU*1537.*t)+sin(TAU*2214.*t)*.29
				tone=(.61*noise+.74*scrape)*exp(-67.*t)+edge*.18*exp(-22.*t)
				tone+=(.28*sin(TAU*176.*t)+.45*smooth+.48*low)*exp(-16.*t)
			"parry","clash":
				var ring=sin(t*TAU*1083.)+.42*sin(t*TAU*1834.)+.35*sin(t*TAU*2940.)
				tone=(noise*.52+sin(t*TAU*270.)*.63)*exp(-t*69.)
				tone+=ring*.393*exp(-t*7.1)+metal*.18*exp(-t*12.)
				if key=="clash":tone+=smooth*.68*sin(PI*u)*(.63+.37*sin(93.*t))
				else:
					var sheen=sin(TAU*3061.*t)+.26*sin(TAU*4091.*t)
					tone+=sheen*.18*exp(-14.*t)+.44*sin(TAU*158.*t)*exp(-32.*t)
			"wind":
				var breath=pow(sin(u*PI),1.4)
				tone=(smooth*.91+low*2.2+.13*sin(TAU*(1730.*t-1290.*t*t)))*breath
			"finish_steel":
				var edge=sin(TAU*957.*t)+.54*sin(TAU*1481.*t)+.23*sin(TAU*2317.*t)
				var rush=sin(TAU*(1270.*t-466.*t*t))
				tone=(.91*noise+.63*rush)*exp(-34.*t)+edge*.38*exp(-5.5*t)
				tone+=low*2.4*sin(PI*sqrt(u))*exp(-u*2.7)
			"finish_gust":
				tone=(2.7*low+.94*smooth)*exp(-3.5*u)+.53*sin(TAU*(56.*t+2.1*(1.-exp(-34.*t))))*exp(-9.*t)
				tone+=.17*sin(TAU*(320.*t-119.*t*t))*sin(PI*pow(u,.54))
			"heavy","hit","burst","boom":
				var big=key in ["burst","boom"]
				var hz_end=46. if big else (68. if key=="heavy" else 102.)
				var bend=2.7 if big else 1.53
				var body=sin(TAU*(hz_end*t+bend*(1.-exp(-43.*t))))
				tone=(noise*.49+smooth*.66)*exp(-t*108.)+body*.72*exp(-u*7.9)
				tone+=low*2.5*exp(-u*5.)+smooth*.54*exp(-u*8.)
				if key=="heavy" or key=="hit":
					# The first, bright body contact is followed by jacket slap
					# and then a short, low chest resonance, in that order.
					var follow=maxf(.0,t-.019)
					var base=54. if key=="heavy" else 88.
					var body_tail=sin(TAU*(base*follow+.46*(1.-exp(-39.*follow))))
					tone+=.49*body_tail*exp(-follow*13.)
					tone+=smooth*.73*exp(-absf(t-.036)*71.)
				if big:
					var echo=maxf(0.,t-.116)
					tone+=(sin(TAU*64.*echo)*.26+low*1.74)*minf(1.,echo*300.)*exp(-u*2.62)
					tone+=smooth*.52*sin(PI*sqrt(u))*exp(-u*2.8)
			"crack","crash":
				for dt in [.0,.036,.083,.147,.22]:
					var d=t-dt
					if d>=0.:
						var split=sin(TAU*(224.-dt*624.)*d)
						tone+=((noise*.76+split*.53)*exp(-d*84.)+smooth*.53*exp(-d*26.))*exp(-dt*6.7)
				tone+=low*2.07*exp(-u*4.3)
				if key=="crack":tone+=metal*.31*exp(-t*10.)
			"ready":
				var bright=sin(t*TAU*(618.+248.*(1.-exp(-21.*t))))
				tone=bright*.31*exp(-u*3.15)+metal*.224*sin(PI*sqrt(u))*exp(-u*1.58)
				tone+=sin(TAU*117.*t)*.45*exp(-u*8.4)+low*1.37*exp(-u*3.1)
			"surge","dodge":
				var air=sin(PI*pow(u,.58))
				tone=(low*2.87+smooth*.59)*air
				if key=="surge":tone+=sin(TAU*(36.+56.*u)*t)*.47*air+metal*.19*exp(-u*4.)
				else:tone+=sin(TAU*(511.-212.*u)*t)*.19*air
			"arrow":
				tone=(smooth*.85+noise*.22+low*1.48)*sin(PI*pow(u,.54))
				tone+=sin(TAU*(1546.-478.*u)*t)*.218*exp(-u*3.84)
			"slash":
				# Air slicing into a short body contact with the blade's ring above it.
				var snap=sin(TAU*(113.*t+1.12*(1.-exp(-44.*t))))
				tone=(noise*.43+smooth*.67)*exp(-73.*t)+snap*.58*exp(-26.*t)
				tone+=(noise*.21+smooth*.57+low*1.27)*exp(-absf(t-.045)*31.)
				tone+=low*.83*exp(-t*11.)
				var whistle=sin(TAU*(1121.*t-961.*t*t)+1.74*sin(55.*t))
				var steel=sin(TAU*1781.*t)+.43*sin(TAU*2657.*t)+.26*sin(TAU*3604.*t)
				tone+=whistle*.21*exp(-absf(t-.045)*22.)+steel*.18*exp(-10.*t)
			"dragon","roar":
				# A transient thump, a rough sliding growl and delayed air
				# pressure share a single envelope, even on a crowded hit.
				var dragon=key=="dragon"
				var swell=sin(PI*pow(u,.57))
				var pressure=sin(TAU*(t*47.+3.1*(1.-exp(-t*40.))))
				var phase=TAU*((71. if dragon else 111.)*t+7.*(1.-exp(-t*9.))-8.*t*t)+.26*sin(97.*t)
				var throat=sin(phase)+.53*sin(2.03*phase+sin(t*62.))+.33*sin(3.1*phase)
				var growl=tanh(throat*1.63+low*2.6)
				tone=(smooth*.86+noise*.51)*exp(-t*58.)+pressure*.82*exp(-t*6.4)
				tone+=(growl*.52+smooth*.43+low*1.73)*swell*(.81+.19*cos(t*(36. if dragon else 23.)))
				tone+=low*2.62*exp(-u*2.72)
				if dragon:
					var snap=maxf(.0,t-.419)
					tone+=sin(TAU*56.*snap)*.42*exp(-snap*6.)+smooth*.46*swell*sin(phase*7.12)
				else:tone+=sin(phase*4.13+1.9*sin(phase))*.18*swell
			"vortex","cyclone":
				var turn=TAU*(t*3.27+u*u*1.9)
				var gust=sin(PI*sqrt(u))*(.65+.35*cos(turn))
				tone=(low*2.87+smooth*.85+noise*.135)*gust
				tone+=sin(TAU*(231.-92.*u)*t+sin(turn)*11.)*.24*gust
				if key=="cyclone":
					var kick=fmod(t,.183)
					tone+=(sin(TAU*91.*kick)*.51+noise*.29)*exp(-kick*35.-u*1.9)
			"ray":
				var snap=sin(TAU*(1853.*t-2230.*t*t))
				tone=(snap*.39+smooth*.57)*exp(-t*16.)+noise*.44*exp(-t*87.)
				tone+=sin(TAU*133.*t)*.49*exp(-t*28.)+metal*.12*exp(-t*12.)
			"nine","shell","flash","blades":
				var steel=sin(TAU*1301.*t)+.48*sin(TAU*2117.*t)+.18*sin(TAU*3731.*t)
				tone=(steel*.24+metal*.18)*exp(-t*6.)+(noise*.43+smooth*.76)*exp(-t*56.)
				if key=="shell":
					tone+=sin(TAU*283.*t)*.37*exp(-t*4.)+sin(TAU*632.*t)*.23*exp(-t*4.9)
					tone+=low*1.63*exp(-t*9.)
				elif key=="blades":
					var pass_time=maxf(.0,t-.39)
					var pass_by=fmod(pass_time,.05)
					tone+=(smooth*.94+low*2.+steel*.16)*(.63+.37*cos(pass_by*TAU/.05))*sin(PI*pass_time/.98)
					tone+=metal*.14*sin(PI*sqrt(u))
				else:
					var ring=sin(TAU*(1071.-631.*u)*t)
					tone+=(low*1.97+smooth*.76+ring*.17)*sin(PI*sqrt(u))*exp(-u*1.2)
					if key=="flash":tone+=(low*2.71+sin(t*TAU*67.)*.66)*exp(-t*8.)
					else:tone+=steel*.15*exp(-absf(t-.112)*19.)
			"listen":tone=sin(t*TAU*(449.-66.*t))*.21*exp(-4.*t)+low*.82
			"sword","swing","jump","evade","warn","slip":
				tone=(smooth*.92+low*2.04)*sin(u*PI)
				if key=="sword" or key=="swing":
					var air=exp(-absf(t-.036)*25.)
					var whistle=sin(TAU*(996.-780.*u)*t)
					tone=(smooth*.77+low*2.49+noise*.18)*air
					if key=="sword":tone+=whistle*.27*air+metal*.046*exp(-u*4.2)
				if key=="warn":tone+=sin(t*TAU*(154.+t*178.))*.42*exp(-u*3.12)
			"splash","rain","river":
				if rng.randf()<.0027:drip=1.
				drip*=.989
				tone=smooth*.65+low*1.36+noise*.16+drip*sin(t*TAU*1600.)*.14
				if key=="splash":tone*=sin(u*PI)*1.23
			"breeze":tone=low*2.36*(.65+.28*cos(TAU*u*2.))
			"thunder":tone=(low*3.28+smooth*.84)*.82*exp(-u*2.21)
			_:
				var strike=sin(t*TAU*hz*(1.15-.63*u))
				tone=(strike*.58+smooth*.63+noise*.14)*exp(-u*6.52)
				if key in ["tile","crack"]:tone+=metal*.16*exp(-u*7.)
		if key in IMPULSES or key=="ready":tone=tanh(tone*1.25)
		var end=minf(1.,(1.-u)*64.)
		bytes.encode_s16(i*2,clampi(int(tone*peak*end*24700.),-32767,32767))
	wav.data=bytes
	if ambient:
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin=0
		wav.loop_end=count
	return wav
func is_contact(key,g):
	# The same split sample is reused by fires and latches outside combat.
	return key in CONTACT or (key=="crack" and (g.p.h_move!="" or g.p.combat>0.))
func play(key,point,g,echo=false):
	if not active or not g.config.audio or not samples.has(key):return
	var strike=echo or is_contact(key,g)
	if strike and not g.config.get("contact_audio",true):return
	var pan=0.
	var att=0.
	if point.is_finite():
		var delta=point-g.p.pos
		if delta.length()>58. and key!="bell":return
		pan=clampf(delta.dot(g.right_dir())/10.,-1.,1.)*391.
		att=minf(22.,delta.length()*.65)
	var held=key in ["dragon","roar","blades"]
	var a=long_voice if held else voices[head]
	if not held:head=(head+1)%voices.size()
	if strike:struck_voices[a]=true
	else:struck_voices.erase(a)
	a.position=get_viewport().get_visible_rect().size*.5+Vector2(pan,0)
	a.stream=samples[key]
	var quiet=key in ["foot","wall","tile","wood","hoof","land"]
	a.volume_db=(-16.2 if quiet else -10.1)-att
	if key in ["boom","burst","surge","ready","flash","nine","shell","cyclone","vortex"]:duck=.45
	if held:
		duck=.89
		a.volume_db+=1.92
	elif duck>.48 and key in ["hit","crash","guard","heavy","arrow","crack","metal","slash"]:
		a.volume_db-=4.4
	if key in ["boom","burst","heavy","parry","guard"]:a.volume_db+=1.25
	if key in ["arrow","sword","swing","warn"]:a.volume_db-=2.7
	a.pitch_scale=rng.randf_range(.93,1.09) if quiet or key in ["hit","heavy","swing","sword","slash","hurt","crash"] else 1.
	if g.p.get("school_h",0)==2 and key in ["hit","heavy","swing"]:a.pitch_scale*=1.19
	elif g.p.get("school_h",0)==1 and key in ["hit","heavy","swing"]:a.pitch_scale*=.84
	if key in ["sword","swing"] and g.p.chain>1:a.pitch_scale*=.91+.046*g.p.chain
	if key=="slash" and g.p.h_id==14:
		a.volume_db-=3.1
		a.pitch_scale=.84+.043*g.p.i_strike
	a.play()
func update(g,delta,paused):
	if not active:return
	duck=maxf(0.,duck-delta)
	var impact={}
	var contact_on=g.config.get("contact_audio",true)
	if not contact_on:
		# Cut ringing steel and queued floor replies even mid-freeze. Keep
		# true footsteps, ambience, movement and attack cues independent.
		for voice in struck_voices:voice.stop()
		struck_voices.clear()
		wake.clear()
	if last_session!=g.loaded_count or not g.config.audio:
		wake.clear()
		struck_voices.clear()
		if not g.config.audio:g.sounds.clear()
		last_session=g.loaded_count
		last_cloth=-9
		last_crash=-9
		last_steel=-9
		for voice in voices+[long_voice]:
			if voice.playing:voice.stop()
	if not paused:
		for i in range(wake.size()-1,-1,-1):
			if g.s.tick>=wake[i][0]:
				play(wake[i][1],wake[i][2],g,true)
				wake.remove_at(i)
	for tuple in g.sounds:
		var key=tuple[0]
		if not contact_on and is_contact(key,g):continue
		if key in IMPULSES:
			if not impact.has(key) or tuple[1].distance_squared_to(g.p.pos)<impact[key].distance_squared_to(g.p.pos):
				impact[key]=tuple[1]
		else:play(key,tuple[1],g)
	for key in impact:
		if key=="hit" and ("heavy" in impact or "boom" in impact or "burst" in impact or "crack" in impact):continue
		if key=="heavy" and ("boom" in impact or "dragon" in impact):continue
		if key=="guard" and ("parry" in impact or "clash" in impact):continue
		if key=="crash":
			if g.s.tick-last_crash<4:continue
			last_crash=g.s.tick
			if "heavy" in impact or "boom" in impact:
				wake.append([g.s.tick+2,key,impact[key]])
				continue
		if key in ["guard","clash"]:
			if g.s.tick-last_steel<3:continue
			last_steel=g.s.tick
		if key in ["heavy","hit","hurt","crack"] and g.s.tick-last_cloth>=5:
			last_cloth=g.s.tick
			var resound="foot"
			if g.s.scene==19 and g.p.pos.y>3.5:resound="tile"
			if g.s.scene in [18,21]:resound="wood"
			wake.append([g.s.tick+3,resound,impact[key]])
		if key in ["parry","crack","boom","nine"]:duck=maxf(duck,.42)
		if key=="boom" and g.p.h_id in [15,16]:
			play("finish_steel" if g.p.school_h==0 else "finish_gust",impact[key],g,true)
		if key=="heavy" and g.p.school_h==0:play("slash",impact[key],g,true)
		var sword_cut=key=="hit" and g.p.get("h_move","").begins_with("S")
		if sword_cut and "slash" in impact:continue
		play("slash" if sword_cut else key,impact[key],g)
	g.sounds.clear()
	# Pause the looping streams when the player disables sound. Even a very
	# low volume is still present on a digital recording.
	var muted=not g.config.audio
	for bed_voice in [rain,river,breeze]:
		if bed_voice.stream_paused!=muted:bed_voice.stream_paused=muted
	var on=g.config.audio and not paused
	var rate=1.-exp(-(17. if duck>.28 else 5.)*delta)
	var reduction=smoothstep(.0,.28,duck)*11.
	var near=absf(g.p.pos.x-60.)<17.
	var covered=g.land.shelter(g.p.pos)
	rain.volume_db=lerpf(rain.volume_db,(-28. if covered else -17.)-reduction if on and g.s.rain>.5 else -80.,rate)
	river.volume_db=lerpf(river.volume_db,-26.-reduction if on and near else -80.,rate)
	breeze.volume_db=lerpf(breeze.volume_db,(-24. if g.s.wind>.5 else -34.)-reduction if on and not covered else -80.,rate)
func mute():
	wake.clear()
	struck_voices.clear()
	for a in voices+[long_voice]:
		if a:a.stop()
	for a in [rain,river,breeze]:
		a.volume_db=-80.
		a.stream_paused=true

func shutdown():
	if not active:return
	active=false
	struck_voices.clear()
	for node in voices+[long_voice,rain,river,breeze]:
		node.stop()
		node.stream=null
	samples.clear()
