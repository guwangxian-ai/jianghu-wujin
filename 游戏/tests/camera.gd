extends "res://tests/playthrough.gd"
## Use the same physical inputs as our 17 routes and rendering benchmark.
## Test the real camera, without drawing. Scene transforms require an active tree.
var view
var controls
var samples=[]
var current={}
var last_d=Vector3.INF
var last_aim=Vector3.INF
var last_yaw=0.
var render_delta=1./120.
func _init():call_deferred("run_checks")
func begin_path(title,must_turn_smooth=false):
	view.camera_step(.016,true)
	last_d=Vector3.INF
	last_yaw=g.p.yaw
	last_aim=Vector3.INF
	current={"route":title,"samples":0,"hidden":0,"tight":0,"hero_culled":0,"worst_deg":0.,
		"max_rel_m":0.,"peak_step":0,"min_eye_m":100.,"obstructions":[],"turn_check":must_turn_smooth}
func step(cmd={}):
	super.step(cmd)
	view.camera_step(render_delta,false)
	current.samples+=1
	var eye=view.cam.position
	var delta=eye-g.p.pos
	var chest=g.p.pos+Vector3.UP*1.21
	if not g.land.clear(eye,chest):
		current.hidden+=1
		if current.obstructions.size()<5:
			var hit=eye.lerp(chest,g.land.trace(eye,chest))
			var keys=[]
			for b in g.land.near(hit):
				if b.on and b.box.grow(.01).has_point(hit):keys.append(b.key if b.key!="" else b.kind)
			current.obstructions.append([g.s.tick,str(hit),keys])
	if view.eye_dist<1.25:current.tight+=1
	if view.eye_dist<=.49:current.hero_culled+=1
	current.min_eye_m=minf(current.min_eye_m,view.eye_dist)
	# Route drivers may deliberately reverse yaw in a single input. Exclude such moves from the auto-turn statistic.
	if last_d.is_finite() and absf(angle_difference(g.p.yaw,last_yaw))<.03:
		var deg=rad_to_deg(last_aim.angle_to(view.visual_dir))
		if deg>current.worst_deg:
			current.worst_deg=deg
			current.peak_step=g.s.tick
		current.max_rel_m=maxf(current.max_rel_m,delta.distance_to(last_d))
	last_d=delta
	last_yaw=g.p.yaw
	last_aim=view.visual_dir
func end_path(success):
	current.pass=success and current.hidden==0 and current.hero_culled==0
	if current.turn_check:
		current.pass=current.pass and current.worst_deg<8. and current.tight==0
	if not current.pass:fails+=1
	print("PASS " if current.pass else "FAIL ",current.route," samples ",current.samples," blocked ",current.hidden,
		" near ",current.tight," deg ",snappedf(current.worst_deg,.01)," ",current.obstructions)
	samples.append(current)
func run_checks():
	var label="镜头巡检"
	out=ProjectSettings.globalize_path("res://../验收")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.substr(6)
		if arg.begins_with("--label="):label=arg.substr(8)
	g=Sim.new()
	root.add_child(g)
	view=preload("res://view/stage.gd").new()
	root.add_child(view)
	view.g=g
	view.cam=Camera3D.new()
	view.add_child(view.cam)
	controls=preload("res://tests/live.gd").new()
	for i in range(1,18):
		g.setup(i)
		tic=0
		notes=[]
		attempts=[]
		begin_path("%02d "%i+Sim.Routes.LIST[i][0])
		play(i)
		end_path(g.s.complete)
	for hz in [60,120]:
		render_delta=1./hz
		for i in [1,2,6]:
			g.setup(i)
			if i==6:g.people.start_field(100)
			g.s.cart.t=-100.
			begin_path("基准 %02d  镜头步长 1/%d 秒"%[i,hz],true)
			var began=g.s.tick
			for k in range(540):
				var input=controls.profile_input(i,k)
				if not input is Dictionary or input.is_empty():break
				step(input)
			end_path(current.samples==540 and g.s.tick>began)
	var f=FileAccess.open(out+"/日志/"+label+".json",FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"build":g.BUILD,"samples":samples,"failures":fails},"\t"))
		f.close()
	else:fails+=1
	print("CAMERA  ",samples.size()-fails," / ",samples.size()," paths")
	view.free()
	g.free()
	controls.free()
	quit(1 if fails else 0)
