extends SceneTree
const Main=preload("res://main.tscn")
var app
var out
var fail=0
func _init():call_deferred("go")
func snap(name):
	for j in 6:await process_frame
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	pic.save_jpg(out+"/"+name+".jpg",.955)
	pic.resize(480,270,Image.INTERPOLATE_LANCZOS)
	pic.save_jpg(out+"/备选/"+name+".jpg",.94)
func go():
	out=OS.get_cmdline_user_args()[-1]
	app=Main.instantiate()
	app.capture_mouse=false
	root.add_child(app)
	app.in_test=true
	app.set_physics_process(false)
	var g=app.game
	var num=0
	for idx in g.Routes.LIST.size():
		app.start(idx,false)
		if app.page!="play" or g.s.scene!=idx:fail+=1
		num+=1
		for frame in 4:await process_frame
	print("OPEN ",num," errors=",fail)
	app.start(2,false)
	app.hud.show_hud=false
	for kind in [0,1,2,3,4,5,6]:
		app.action("weather:"+str(kind))
		app.action("phase:"+str([1,1,0,0,1,1,2][kind]))
		for step in 22:g.step({})
		app.view.pose(.016,true)
		if g.s.climate!=kind:fail+=1
		print("weather ",kind," name=",g.Routes.WEATHER[kind]," rain=",g.s.rain," fog=",g.s.fog," snow=",app.view.bank.j_mats[0].get_shader_parameter("snow"))
		await snap("天候"+str(kind)+g.Routes.WEATHER[kind])
	app.start(0,false)
	app.hud.show_hud=false
	for i in [3,12,17,22,23,24,25,26,27,28,29,30,31]:
		g.setup(0)
		if not app.guide.travel(i):fail+=1
		app.play()
		for step in 18:g.step({})
		app.view.pose(.016,true)
		await snap("驿行%02d"%(i+1))
	app.start(0,false)
	app.hud.show_hud=false
	for i in [0,1,2,3]:
		g.setup(0)
		var a=[[40,31.45,1.05],[51.6,48.9,2.53],[60.,58.,3.24],[44.5,48.,.83]][i]
		var v=g.at(a[0],a[1])
		v.y=g.land.ground(v,12.)[0]
		g.p.pos=v
		g.p.yaw=a[2]
		g.p.pitch=.232
		g.p.face=g.forward()
		g.motion.sample_floor()
		g.sky.set_clock(1316.)
		app.view.pose(.016,true)
		await snap("屋顶取景"+str(i))
	print("WEATHER errors=",fail)
	app.finish(1 if fail>0 else 0)
