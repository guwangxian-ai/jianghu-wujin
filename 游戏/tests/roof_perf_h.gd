extends SceneTree
## Extra triage for the late L2 on the rain route. Never writes into the game slots.
const Scene=preload("res://main.tscn")
func _init():
	call_deferred("verify_roof")
func verify_roof():
	var out=ProjectSettings.globalize_path("res://../验收/H版")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.substr(6)
	Engine.max_fps=120
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var app=Scene.instantiate()
	app.capture_mouse=false
	root.add_child(app)
	app.in_test=true
	app.set_physics_process(false)
	var g=app.game
	var data=JSON.parse_string(FileAccess.get_file_as_string(out+"/回放/win_19_2.json"))
	var log_file=FileAccess.open(out+"/性能/雨夜腿法重放.csv",FileAccess.WRITE)
	log_file.store_line("pass,input,tick,ms,move,hitstop")
	var errors=0
	await process_frame
	for repeat in range(1,4):
		app.start(19,false,2)
		for i in range(6):await process_frame
		var lines=PackedStringArray()
		var costs=[]
		var input=0
		var target=0.
		var tick=0
		var peak=0.
		var when=0
		var prev=Time.get_ticks_usec()
		for raw in data:
			if raw.get("axis") is Array:raw.axis=Vector2(raw.axis[0],raw.axis[1])
			g.step(raw)
			input+=1
			await process_frame
			var cur=Time.get_ticks_usec()
			var ms=(cur-prev)*.001
			prev=cur
			costs.append(ms)
			if ms>peak:
				peak=ms
				when=input
			if input==531:
				target=ms
				tick=g.s.tick
			lines.append("%d,%d,%d,%.3f,%s,%.4f"%[repeat,input,g.s.tick,ms,g.p.h_move,g.frame_pause])
		log_file.store_string("\n".join(lines)+"\n")
		costs.sort()
		var same=g.s.complete and tick==514 and g.s.h_trace.any(func(e):return e.tick==514 and e.move=="L2" and e.result=="直击")
		if not same:errors+=1
		print("ROOF ",repeat," same ",same," frames ",input," target_ms ",target," p95 ",costs[ceili(.95*input)-1]," max ",peak," at ",when)
	log_file.close()
	print("ROOF_PERF 3, errors ",errors)
	app.finish(1 if errors else 0)
