extends Node3D
const Town=preload("res://view/town.gd")
const Actors=preload("res://view/actors.gd")
const Props=preload("res://view/props.gd")
const Ink=preload("res://view/ink.gd")
const Impact=preload("res://view/impact.gd")
var impact=Impact.new()
var g
var cam:Camera3D
var sky_mat
var title_delay=0.
var sun:DirectionalLight3D
var environment:Environment
var town
var actors
var props
var air
var bank
var eyes=[]
var burst=[]
var shadow_discs
var dolly=4.2
var shoulder=.27
var pivot_y=0.
var back=0.
var visual_dir=Vector3.FORWARD
var shift=0.
var prev_scene=-1
var last_pos=Vector3.INF
var pitch=.22
var day=1.
var real_time=0.
var lamp_timer=0.
var style=0
var boot=false
var speed_fov=0.
var kites=[]
var eye_dist=4.2
var camera_lift=0.
var portrait=false
var h_view=0
var duel_orbit=.0
var lens_pull=.0
var aerial_frame=.0
var side_track=.0
func build(game,font):
	g=game
	cam=Camera3D.new()
	cam.keep_aspect=Camera3D.KEEP_WIDTH
	cam.fov=78.
	cam.near=.058
	cam.far=1200.
	cam.current=true
	add_child(cam)
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-34,116,0)
	sun.shadow_enabled=true
	sun.light_angular_distance=.6
	sun.directional_shadow_max_distance=65.
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_blend_splits=true
	sun.shadow_bias=.054
	sun.shadow_normal_bias=1.12
	sun.shadow_opacity=.78
	add_child(sun)
	var env=WorldEnvironment.new()
	environment=Environment.new()
	sky_mat=preload("res://view/atmosphere.gd").new()
	var sky=Sky.new()
	sky.process_mode=Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size=Sky.RADIANCE_SIZE_128
	sky.sky_material=sky_mat
	environment.sky=sky
	environment.background_mode=Environment.BG_SKY
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	environment.ambient_light_color=Color("f2f4ff")
	environment.ambient_light_energy=.81
	environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure=.998
	environment.adjustment_enabled=true
	environment.adjustment_contrast=1.075
	environment.adjustment_saturation=1.08
	environment.glow_enabled=true
	environment.glow_intensity=.48
	environment.glow_strength=.97
	environment.glow_hdr_threshold=1.08
	environment.ssao_enabled=true
	environment.ssao_radius=1.28
	environment.ssao_intensity=2.35
	environment.ssao_power=1.53
	environment.ssao_light_affect=.42
	environment.ssao_detail=.74
	environment.tonemap_white=4.85
	environment.fog_enabled=true
	environment.fog_density=.0037
	environment.fog_light_color=Color("e0e7f1")
	environment.fog_sky_affect=.03
	environment.fog_height=-1.
	environment.fog_height_density=.0025
	env.environment=environment
	add_child(env)
	town=Town.new()
	add_child(town)
	bank=town.library
	sky_mat.set_shader_parameter("panorama",bank.sky_panorama)
	town.build(g.land,font)
	actors=Actors.new(bank)
	add_child(actors)
	actors.build(g)
	props=Props.new(bank)
	add_child(props)
	air=Ink.new(bank)
	air.shadow=false
	add_child(air)
	impact.build(self)
	for i in range(7):
		var lamp=OmniLight3D.new()
		lamp.light_color=Color("ffad65")
		lamp.omni_range=6.38
		lamp.omni_attenuation=1.14
		lamp.shadow_enabled=false
		lamp.visible=false
		add_child(lamp)
		eyes.append(lamp)
	make_shadows()
	pose(.016,true)
func make_shadows():
	var mi=MultiMeshInstance3D.new()
	var mesh=PlaneMesh.new()
	mesh.size=Vector2.ONE
	var shader=Shader.new()
	shader.code="""shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
void fragment(){
	float t = max(1.0-length((UV-.5)*2.),.0);
	ALBEDO=vec3(.025,.033,.051);
	ALPHA=t*t*.34;
}"""
	var mat=ShaderMaterial.new()
	mat.shader=shader
	mesh.material=mat
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=160
	mi.multimesh=mm
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	shadow_discs=mm
func contact_shadows():
	var all=g.n.values()
	all.append(g.p)
	var index=0
	for actor in all:
		if not actor.get("active",true) or actor.pos.distance_squared_to(g.p.pos)>26.*26.:continue
		var v=actor.pos
		var h=g.land.ground(v,v.y+.12)
		if h[1]=="water" or v.y-h[0]>3.:continue
		var factor=.96+minf(1.,(v.y-h[0])*.22)
		v.y=h[0]+.035
		shadow_discs.set_instance_transform(index,Transform3D(Basis.IDENTITY.scaled(Vector3(factor,1.,factor*1.19)),v))
		index+=1
	shadow_discs.visible_instance_count=index
func lighting(delta,instant):
	var s=g.s
	var dusk=g.sky.day_weight()
	var rain=s.rain
	var snow=1. if s.climate==5 else 0.
	var cover=maxf(rain,maxf(.54*s.fog,snow*.49))
	if s.climate==1:cover=.46
	if s.next_climate in [2,5,6] and s.change-s.time<=15.:
		cover=lerpf(cover,1.,smoothstep(0.,15.,15.-(s.change-s.time)))
	var direct=(1.-cover*.71)*dusk
	day=dusk
	sun.light_energy=(.155+direct*1.98)+s.flash*(.25 if g.config.get("reduce_flash",false) else 1.75)
	sun.light_color=Color("a3b8e7").lerp(Color("ffdfb4"),dusk)
	sun.shadow_opacity=lerpf(.49,.81,direct)
	sun.directional_shadow_max_distance=67. if g.config.detail else 36.
	var haze=Color("435779").lerp(Color("c0c7d6"),dusk)
	var grey=Color("445371").lerp(Color("a2b2c2"),dusk)
	haze=haze.lerp(grey,cover*.64)
	sky_mat.apply(dusk,cover,s.time)
	environment.ambient_light_color=Color("879dc6").lerp(Color("e5ebff"),dusk)
	environment.ambient_light_energy=.235+dusk*.27+cover*.12
	environment.background_energy_multiplier=.27+dusk*.685
	environment.fog_density= .00165+cover*.0055+s.fog*.038+(1.-dusk)*.0028
	environment.fog_light_color=haze
	environment.fog_light_energy=.63+.37*dusk
	var act=18 if s.scene==21 else s.get("act",0)
	if s.scene==22:
		sun.light_color=Color("ffc17a")
		sun.light_energy=2.02
		environment.fog_light_color=Color("bcb0a9")
	elif act==19:
		# Cold rim on the wet tiles, warm window light on the chase.
		sun.light_energy+=.37
		sun.light_color=Color("b4dcff")
		environment.ambient_light_color=Color("8cb7df")
		environment.ambient_light_energy=.48
		environment.fog_light_color=Color("2e4262")
		environment.fog_density=.014
	elif act==18:
		environment.ambient_light_energy=clampf(environment.ambient_light_energy,.42,.59)
		environment.ambient_light_color=Color("a5aec6")
	elif act==20:
		sun.light_color=Color("ffe1b3")
		environment.fog_light_color=haze.lerp(Color("edd3b4"),.5)
		environment.fog_density+=.004
	preload("res://view/j_surfaces.gd").weather(bank,s.wet,snow,dusk)
	town.apply_weather(s.wet,snow,dusk)
	town.water_material.set_shader_parameter("day",dusk)
	town.water.position.y=g.land.water_h
	town.water_material.set_shader_parameter("sim_time",s.time)
	town.water_material.set_shader_parameter("storm",rain)
	bank.glaze.roughness=.58-s.wet*.39
	bank.glaze.metallic=.05+s.wet*.21
	bank.base.albedo_color=Color.WHITE if snow<.5 else Color("f3f8ff")
	lamp_timer-=delta
	if lamp_timer>0. and not instant:return
	lamp_timer=.19
	var points=[]
	if act==18 or (act==0 and g.p.pos.distance_squared_to(Vector3(28,0,-31))<77.):
		# Amber practicals and a cool key separate two crossing silhouettes.
		points.append([.33,Vector3(28.1,2.87,-30.9),Color("a1cce5")])
		points.append([.41,Vector3(24.85,2.63,-32.65)])
		points.append([.43,Vector3(31.43,2.63,-31.68)])
		points.append([.45,Vector3(28.02,2.88,-35.47)])
	elif act==19 and s.scene!=22:
		var runner=g.p.pos
		points.append([.62,runner+Vector3(1.93,2.95,-.91),Color("94cfff")])
		for x in [21.3,32.9,44.7]:
			points.append([.93,Vector3(x,5.64,-45.1)])
	if dusk<.96 or s.scene==0:
		for item in g.land.lanterns:
			if item[1] in s.disabled_lamps:continue
			var ds=item[0].distance_squared_to(g.p.pos)
			if ds<36.*36.:points.append([ds,item[0]])
		for id in g.people.officers:
			var a=g.n[id]
			if a.pos.distance_squared_to(g.p.pos)<23.*23.:points.append([a.pos.distance_squared_to(g.p.pos),a.pos+Vector3(.5,1.22,0.)])
	if s.fire==1:points.append([.01,s.fire_pos+Vector3.UP*1.4])
	points.sort_custom(func(a,b):return a[0]<b[0])
	for i in range(eyes.size()):
		var light=eyes[i]
		light.visible=i<points.size() and (g.config.detail or i<4)
		if light.visible:
			light.position=points[i][1]
			light.light_color=points[i][2] if points[i].size()>2 else Color("ffad65")
			light.light_energy=3.3 if i==0 and s.fire==1 else (2.87 if act in [18,19] else 2.09)
func camera_room(pivot,ray_dir,reach,travel):
	# Sweep ahead of the runner. A narrow wall can cover the boom for only a few frames.
	var end=pivot-ray_dir*reach
	var room=maxf(.24,reach*g.land.trace(pivot,end,.155)-.085)
	if travel.length_squared()<=4.:return room
	var lead=travel.limit_length(12.)*.306
	var samples=clampi(ceili(lead.length()/.26),2,15)
	for j in range(1,samples):
		var weight=float(j)/float(samples)
		var ahead=lead*weight
		if g.land.trace(pivot,pivot+ahead,.08)<.998:break
		var future=maxf(.24,reach*g.land.trace(pivot+ahead,end+ahead,.155)-.085)
		room=minf(room,lerpf(future,reach,smoothstep(.04,1.,weight)))
	return room
var clash_orbit=0.
var palm_orbit=.0
var blade_pull=.0
var flash_orbit=.0
var roof_follow=.0
func camera_step(delta,instant):
	var p=g.p
	var s=g.s
	var alpha=1. if instant else 1.-exp(-14.*delta)
	back=lerpf(back,PI if g.held("backview") else 0.,alpha)
	var speed=Vector3(p.vel.x,0,p.vel.z).length()
	var view_yaw=p.yaw+back
	var desired=p.pitch
	var act=18 if s.scene==21 else s.get("act",0)
	var climbing=p.wall>=0 and p.get("ascent",false)
	var orbit=1. if p.atk=="dragon" else .0
	for e in impact.active:
		if e.kind in ["dragon","dragon_echo"]:
			orbit=maxf(orbit,1.-smoothstep(.57,.94,impact.clock-e.t))
			break
	# Clip the lens offset instead of rotating the player's aim. The rear
	# view and the camera-effects setting always take precedence.
	var cinema=g.config.fov and absf(back)<.03 and p.aim<.1
	palm_orbit=lerpf(palm_orbit,orbit if cinema else .0,1. if instant else 1.-exp(-delta*8.1))
	blade_pull=lerpf(blade_pull,1. if p.atk=="blades" and cinema else .0,1. if instant else 1.-exp(-delta*7.6))
	flash_orbit=lerpf(flash_orbit,1. if p.atk=="flash" and cinema else .0,1. if instant else 1.-exp(-delta*11.))
	var rooftop=act==19 and s.scene!=22 and p.pos.y>3.76 and not climbing and absf(back)<.03 and p.aim<.1
	roof_follow=lerpf(roof_follow,1. if rooftop else .0,1. if instant else 1.-exp(-delta*7.3))
	var clash_target=1. if s.clash>0. and g.config.fov else 0.
	clash_orbit=lerpf(clash_orbit,clash_target,1. if instant else 1.-exp(-delta*10.))
	var duel=p.lock!="" and g.n.has(p.lock) and absf(back)<.03
	var rise=0.
	var training=s.scene==21
	var dual_focus=(training or duel) and p.ground and not p.ride and not climbing and absf(back)<.1 and ((p.pos.y<1.7 and act!=19) or s.scene==22)
	var action=p.atk in ["nine","cyclone"] and cinema
	var battling=act in [18,19,20,21] or p.combat>0.
	var flying=not p.ground and not climbing and p.wall<0 and battling and (p.atk!="" or p.lock!="")
	aerial_frame=lerpf(aerial_frame,1. if flying and cinema else .0,1. if instant else 1.-exp(-delta*9.))
	var spin=0.
	if action:
		spin=.26+.15*sin((s.tick-p.i_cast)*.051)
	elif battling and p.atk!="" and cinema and not duel:
		spin=.16 if act!=19 else .12
	side_track=lerpf(side_track,spin,1. if instant else 1.-exp(-delta*6.7))
	lens_pull=lerpf(lens_pull,1. if action else .0,1. if instant else 1.-exp(-delta*10.))
	duel_orbit=lerpf(duel_orbit,1. if dual_focus and cinema else .0,1. if instant else 1.-exp(-delta*7.))
	if duel:
		var v=g.n[p.lock].pos-p.pos
		var dir=v.normalized()
		var aim_yaw=atan2(dir.x,-dir.z)
		view_yaw=lerp_angle(p.yaw,aim_yaw,.8)
		rise=clampf(v.y*.63,-.18,1.95)
		# Raise the pivot above a nearby dais, keeping both heads and attack cues inside the frame.
		desired=clampf(.227-asin(clampf(dir.y,-.65,.65))*.16,.158,.56)
		# See both sword arms during the bind, then ease back onto the regular shoulder.
		view_yaw-=1.18*clash_orbit
	# Keep the two forearms separated on screen instead of hiding a hit
	# directly behind the player's shoulder. No change to gameplay facing.
	view_yaw-=palm_orbit*.39+flash_orbit*.46+duel_orbit*(.63 if training else (.84 if s.scene==22 else .29))+lens_pull*.113+side_track
	# On reaching the ridge, ease out of the steep upward view used to
	# locate the runner. The player retains pitch and yaw adjustment.
	if not duel:desired=lerpf(desired,clampf(desired+.43,-.16,1.1),roof_follow)
	desired=lerpf(desired,.148,flash_orbit)
	desired=lerpf(desired,.135,palm_orbit)
	desired=lerpf(desired,.061,blade_pull)
	if not climbing and act!=19:
		desired=lerpf(desired,.12 if training else .16,duel_orbit*.88)
	if aerial_frame>.01:desired=lerpf(desired,.33 if act==19 else .19,aerial_frame*.83)
	if climbing:desired=lerpf(desired,-.111,1.-clampf(p.get("crown",0.),.0,1.))
	var main_dir=Vector3(sin(view_yaw),0,-cos(view_yaw))
	var side=Vector3(cos(view_yaw),0,sin(view_yaw))
	if p.vel.y< -10.:desired+=clampf((-p.vel.y-10.)*.014,0,.27)
	pitch=lerpf(pitch,desired,alpha)
	var height=1.44+(.69 if p.ride else 0.)+(.38 if p.load=="brother" else 0.)-(.39 if p.swim else 0.)
	height+=.43*blade_pull+.19*palm_orbit-.32*flash_orbit-.27*duel_orbit
	if act==18 and p.pos.y>1.45:height-=.29
	if act==20:height-=.16+.31*palm_orbit
	elif act==18:height-=.109
	if climbing:height+=.27
	if duel:
		if s.duel and p.pos.y<1.1 and absf(p.pos.z+116.)<4.8:rise=maxf(rise,.16)
		var up_test=p.pos+Vector3.UP*height
		var high=up_test+Vector3.UP*rise
		height+=rise*maxf(0.,g.land.trace(up_test,high,.083)-.06)
	var target=p.pos+Vector3.UP*(height-.42*aerial_frame)
	if absf(p.pos.x-28.)<5.5 and absf(p.pos.z+32.)<4.1 and p.pos.y<3.69:
		target.y=minf(2.29,target.y)
		pitch=minf(pitch,.208)
	if p.hang:target.y-=.27
	var lateral=1.04 if duel else (.71 if s.tour in [1,2] else .28)
	if duel and clash_orbit>.01:
		lateral=lerpf(lateral,clampf((g.n[p.lock].pos-p.pos).dot(side)*.5,.36,1.),clash_orbit)
	if p.wall>=0:lateral=p.wall_norm.dot(side)*(1.83 if s.tour==2 else 1.11)
	if climbing:lateral=.64
	lateral=lerpf(lateral,1.56 if act==20 else .86,palm_orbit)
	lateral=lerpf(lateral,.81,roof_follow)
	lateral=lerpf(lateral,1.38,flash_orbit)
	if p.aim>.14:lateral=.54
	if duel_orbit>.0:
		lateral=lerpf(lateral,.59 if training else .47,duel_orbit*(1.-clash_orbit))
	shoulder=lerpf(shoulder,lateral,alpha)
	pivot_y=lerpf(pivot_y,target.y,1. if instant or not p.ground else 1.-exp(-17.*delta))
	if absf(pivot_y-target.y)>1.:pivot_y=target.y
	target.y=pivot_y
	var shift_dir=side*shoulder
	var pivot=target+shift_dir*maxf(0.,g.land.trace(target,target+shift_dir,.09)-.04)
	visual_dir=main_dir*cos(pitch)-Vector3.UP*sin(pitch)
	var ideal=4.98 if duel else (4.16 if not p.ride else 5.95)
	if duel:ideal=lerpf(ideal,3.26,clash_orbit)
	if training:ideal=3.98
	if act==18 and p.pos.y>1.45:ideal=minf(3.57,ideal)
	if p.aim>.1:ideal=3.64
	if p.wall>=0:ideal=3.91
	if act==20:ideal+=.47
	ideal=lerpf(ideal,5.23,palm_orbit)
	ideal=lerpf(ideal,6.24,blade_pull)
	ideal=lerpf(ideal,4.83,roof_follow)
	ideal=lerpf(ideal,5.48,flash_orbit)
	ideal+=.58*lens_pull+.36*aerial_frame
	var travel=Vector3.ZERO if instant else Vector3(p.vel.x,0.,p.vel.z)
	# At the base of the chase wall the runner turns upward. Extending the
	# prediction *through* the facade would cause a false zoom for six frames.
	if act==19 and s.beat==0 and travel.dot(main_dir)>.0:
		travel=travel.slide(main_dir)
	var room=camera_room(pivot,visual_dir,ideal,travel)
	# Slide away from a pillar before shortening the view. Keep the aiming shoulder fixed.
	if room<2.5 and (absf(lateral)<.36 or duel or act==18) and p.aim<.1:
		for shift_by in [0.,-.39,-.68,.69,-1.02] if duel or act==18 else [0.,-.39,-.68]:
			var near_eye=target+side*shift_by
			if shift_by!=0. and g.land.trace(target,near_eye,.135)<.998:continue
			var alternative=camera_room(near_eye,visual_dir,ideal,travel)
			if alternative<room+.88:continue
			# A clear shoulder boom can still peer across a wall corner.
			if not g.land.clear(near_eye-visual_dir*alternative,p.pos+Vector3.UP*1.21):continue
			shoulder=shift_by
			pivot=near_eye
			room=alternative
			if room>=2.5:break
	var limit=room
	var z=1.-smoothstep(.48,4.04,room)
	if g.land.shelter(p.pos):z=0.
	var goal=maxf(pitch,1.325)
	var lift_target=(goal-pitch)*z
	if instant:camera_lift=lift_target
	else:camera_lift=move_toward(camera_lift,lift_target,maxf(delta,1./60.)*(5.3 if camera_lift<lift_target else 2.6))
	if camera_lift>.001:
		var angle=minf(1.33,pitch+camera_lift)
		var raise_by=Vector3.UP*smoothstep(.36,1.2,camera_lift)*.68
		pivot+=raise_by*maxf(0.,g.land.trace(pivot,pivot+raise_by,.088)-.06)
		visual_dir=main_dir*cos(angle)-Vector3.UP*sin(angle)
		var max_len=ideal*g.land.trace(pivot,pivot-visual_dir*ideal,.155)-.085
		limit=maxf(.24,minf(max_len,room+camera_lift*1.9))
	dolly=minf(limit,lerpf(dolly,limit,1. if instant else 1.-exp(-8.9*delta)))
	eye_dist=dolly
	var cam_pos=pivot-visual_dir*dolly
	if g.config.shake and p.hit>0. and impact.force<.012:
		cam_pos+=side*cos(real_time*116.)*p.hit*.186+Vector3.UP*sin(real_time*107.)*p.hit*.132
	if g.config.shake and dolly>1.7 and impact.force>.012:
		var push=impact.push(side,visual_dir)
		var degrees=.6 if impact.force<.52 else 1.4
		push=push.slide(visual_dir).limit_length(tan(deg_to_rad(degrees))*maxf(.2,dolly-.23))+visual_dir*push.dot(visual_dir)
		cam_pos+=push*maxf(0.,g.land.trace(cam_pos,cam_pos+push,.08)-.04)
	cam_pos.y=maxf(g.land.water_h+.23,cam_pos.y)
	if not g.land.is_river(cam_pos):cam_pos.y=maxf(.32,cam_pos.y)
	cam.position=cam_pos
	cam.look_at(pivot)
	speed_fov=lerpf(speed_fov,clampf((speed-4.9)*2.5,.0,8.) if g.config.fov else .0,alpha*.72)
	var accent=impact.fov(p) if g.config.fov else .0
	var lens=71. if training else (79. if act==18 else 78.)
	cam.fov=clampf(lens+speed_fov+accent-3.*lens_pull+(1.-dolly/ideal)*15.,66.,94.) if g.config.fov else lens
	if h_view!=0:study_view(p)
func study_view(p):
	var stand=p.pos+Vector3.UP*.97
	var line=Vector3(p.face.x,0.,p.face.z).normalized()
	if line.length_squared()<.5:line=g.forward()
	var wing=line.cross(Vector3.UP)
	var focus=stand+line*.69
	var ray=((line+wing*.72) if h_view==1 else (wing-line*.07)).normalized()
	var boom=ray*4.05+Vector3.UP*.49
	var ratio=g.land.trace(focus,focus+boom,.117)
	if ratio<.59:
		boom=boom.reflect(line) if h_view==1 else -ray*4.05+Vector3.UP*.49
		ratio=g.land.trace(focus,focus+boom,.117)
	if ratio<.21:return
	cam.position=focus+boom*(ratio-.03)
	cam.look_at(focus)
	cam.fov=68.
	visual_dir=cam.position.direction_to(focus)
	eye_dist=cam.position.distance_to(p.pos)
func title_tick(dt):
	real_time+=dt
	title_camera(dt)
	title_delay+=dt
	if title_delay>=1./30.:
		g.s.time+=title_delay
		actors.draw_all(g,title_delay,4.)
		sky_mat.apply(.94,.09,g.s.time)
		title_flock()
		title_delay=0.
func title_flock():
	# A small flight crosses the actual skyline between the ridge and moon.
	air.begin()
	var wing=Vector3(.43,.0,.903)
	var origin=g.p.pos+Vector3(24.7,5.26,-11.43)
	for i in range(6):
		var u=fposmod(real_time*.72+i*.711,32.)-7.
		var pos=origin+wing*u+Vector3.UP*(sin(i*1.91)*.653+u*.065)
		var beat=sin(real_time*5.63+i*3.63)
		for k in [-1.,1.]:
			var elbow=pos+wing*.21*k+Vector3.UP*(.079+.091*beat)
			air.beam(pos,elbow,.055,Ink.INK,"mark")
			air.beam(elbow,elbow+wing*.196*k+Vector3.UP*(beat*.164-.028),.031,Ink.INK,"mark")
	air.flush()
func title_camera(delta):
	# Reserve the gap between the two title panels. A constant proportional
	# offset keeps the hero at 46.6% of viewport width throughout the orbit.
	var a=real_time*.13
	var yaw=1.064+sin(a)*.014
	var d=Vector3(sin(yaw),0.,-cos(yaw))
	var side=d.cross(Vector3.UP)
	var reach=4.17+.11*cos(a*.81)
	cam.position=g.p.pos-d*reach+Vector3.UP*(1.423+.047*cos(a))
	cam.look_at(g.p.pos+Vector3.UP*1.176+side*(.045*reach))
	cam.fov=67.
	visual_dir= -cam.global_basis.z
func title_light():
	sky_mat.apply(.94,.09,g.s.time)
	sun.light_color=Color("ffc078")
	sun.light_energy=1.23
	environment.ambient_light_color=Color("9fb6e8")
	environment.ambient_light_energy=.58
	environment.background_energy_multiplier=1.09
	environment.fog_light_color=Color("e2b798")
	environment.fog_light_energy=.72
	environment.fog_density=.0028
	eyes[0].position=g.p.pos+Vector3(1.97,1.88,.87)
	eyes[0].light_color=Color("ff9643")
	eyes[0].light_energy=2.67
	eyes[0].visible=true
func sparks(delta):
	var s=g.s
	var p=g.p
	air.begin()
	impact.draw(visual_dir)
	for i in range(burst.size()-1,-1,-1):
		var e=burst[i]
		var age=s.time-e[3]
		if age>.64 or age<0.:burst.remove_at(i);continue
		var type=e[0]
		if g.config.get("clean_fx",false) and type!="pull":continue
		var q=e[1]
		var dir=e[2]
		if type=="pull":
			if age>.28:continue
			var u=minf(1.,age*7.)
			if type=="pull":u=1.-u
			air.beam(q.lerp(dir,u),q.lerp(dir,clampf(u-.13,.0,1.)),.034,Ink.HONEY,"mark")
		elif type in ["splash","land","wind"]:
			var size=(age*3.1+.1)*(1.55 if type=="wind" else 1.)
			var is_water=type=="splash"
			var rotation=Basis.IDENTITY if is_water or type=="land" else Basis(Vector3.UP,-atan2(dir.x,-dir.z))*Basis(Vector3.RIGHT,PI*.5)
			var place=q+Vector3.UP*.052 if type in ["land","splash"] else q+dir*age*6.
			if age<.31:air.append("ring",place,Vector3(size,.16,size),Ink.SNOW,rotation)
			if is_water:
				for j in range(8):
					var v=Vector3(sin(j*TAU/8.),2.72,cos(j*TAU/8.))
					air.orb(q+v*age-Vector3.UP*5.*age*age,.098*(1.-age/.64),Ink.SNOW,"bead")
		else:
			for j in range(7):
				var v=Vector3(cos(j*2.4),1.3+fmod(j*.72,1.9),sin(j*2.4))
				var pos=q+v*age-Vector3.UP*4.4*age*age
				var tint=Ink.HONEY if type in ["spark","gold","fruit"] else (Ink.RED if type=="hit" else Ink.SNOW)
				air.orb(pos,.106*(1.-age/.64),tint,"low")
	# Local particles avoid spawning inside a roof or under a canopy.
	var precipitation=s.precip
	if precipitation>.0:
		var snow=s.climate==5
		var count=430 if g.config.detail else 165
		for i in range(count):
			var speed=1.52 if snow else 16.7
			var v=cam.position+visual_dir*5.
			var h=fposmod(i*7.738-s.time*speed,14.)-4.
			var q=v+Vector3(fposmod(i*5.1627+h*.112,22.)-11.,h,fposmod(i*3.7653,22.)-11.)
			var pad=q+Vector3.DOWN*1.2
			if g.land.shelter(pad):continue
			if snow:air.orb(q,.063+sin(i)*.019,Ink.WHITE,"bead")
			else:
				if q.distance_squared_to(cam.position)<1.76:continue
				var trail=Vector3(.066,.56,.004)*(.83+.27*sin(i*1.61))
				air.beam(q,q+trail,.009 if i%3 else .014,Color("819aae") if i%3 else Color("cae7ff"),"mark")
		if not snow and g.config.detail and p.pos.y>3.8 and p.ground and p.surface!="water":
			for j in range(20):
				var u=fposmod(s.time*2.7+j*.631,1.)
				var q=Vector3(floorf(p.pos.x*.22)*4.55+fmod(j*5.716,10.)-2.7,p.pos.y+.043,floorf(p.pos.z*.22)*4.55+fmod(j*3.65,8.)-1.7)
				var floor_info=g.land.ground(q,q.y+.23)
				if absf(floor_info[0]-p.pos.y)>.21 or g.land.shelter(q):continue
				q.y=floor_info[0]+.057
				var size=.064+.263*u
				air.append("ring",q,Vector3(size,.034*(1.-u),size),Color("8caabd"))
				if u<.42:air.orb(q+Vector3.UP*sin(u*7.48)*.13,.039,Ink.WHITE,"bead")
	# Droplets continue from the eaves after rainfall stops. None are emitted through a roof.
	if (s.rain>.5 or (s.wet>.04 and s.dry_time<44.)) and g.config.detail:
		for key in ["inn_roof","wine_roof","north_shop_roof","guild_roof"]:
			var roof=g.land.named[key]
			if p.pos.distance_squared_to(roof.pos)>34.*34.:continue
			var rate=1. if s.rain>.5 else s.wet*.52
			for k in range(30):
				var u=fposmod(k*.1367+s.time*(.63+.62*rate),1.)
				if u>rate:continue
				var q=Vector3(lerpf(roof.x1,roof.x2,fmod(float(k)*.737,1.)),roof.h-.22-4.16*u*u,roof.z1-.05 if k%2 else roof.z2+.05)
				if not g.land.shelter(q):air.beam(q,q+Vector3.UP*(.055+u*.19),.025,Color("c5e0e7"),"mark")
	if s.phase>=2:
		for id in g.people.officers:
			var a=g.n[id]
			if a.active and a.pos.distance_squared_to(p.pos)<950. and a.down<=0.:
				var q=a.pos+Vector3(-a.face.z,.0,a.face.x)*-.399+Vector3.UP*1.06
				air.orb(q,.204,Ink.HONEY,"bead")
	air.flush()
func freeze(dt):
	# Keep the ink and lens response alive while the combat simulation is held.
	real_time+=dt
	impact.advance(dt,false,true)
	camera_step(dt,false)
	sparks(dt)
func pose(dt,force=false,menu=false):
	real_time+=dt
	var instant=force or prev_scene!=g.loaded_count or g.p.pos.distance_squared_to(last_pos)>12.
	if instant:burst.clear()
	impact.advance(dt,instant)
	for ev in g.effects:
		if not impact.add_event(ev):burst.append([ev[0],ev[1],ev[2],g.s.time])
	g.effects.clear()
	prev_scene=g.loaded_count
	last_pos=g.p.pos
	lighting(dt,instant)
	if menu:
		title_light()
		title_camera(dt)
	else:camera_step(dt,instant)
	actors.draw_all(g,dt,eye_dist)
	props.update(g)
	contact_shadows()
	sparks(dt)
