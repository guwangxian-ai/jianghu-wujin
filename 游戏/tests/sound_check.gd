extends SceneTree
## Only the game's own mixer is measured. No microphone, computer audio or files.
const Game=preload("res://core/game.gd")
const Bank=preload("res://view/audio.gd")
var g
var sound
var tap
var errors=[]
var sources={}
var samples=[]
var out=""
func _init():
	out=ProjectSettings.globalize_path("res://../验收")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):out=arg.substr(6)
	call_deferred("run")
func verify(test,topic):
	if not test:
		errors.append(topic)
		print("FAIL ",topic)
func inspect(key,wav,loop=false):
	var raw=wav.data
	var count=int(raw.size()/2.)
	var energy=0.
	var peak=0
	var clip=0
	for i in range(count):
		var value=raw.decode_s16(i*2)
		peak=maxi(peak,absi(value))
		energy+=float(value)*value
		if absi(value)>=32767:clip+=1
	var rms=sqrt(energy/maxi(1,count))/32768.
	verify(count>1000 and rms>.001 and peak>500 and wav.mix_rate==22050,key+" waveform")
	verify(clip==0,key+" overdrive")
	verify(loop==(wav.loop_mode==AudioStreamWAV.LOOP_FORWARD),key+" loop")
	if loop:verify(wav.loop_begin==0 and wav.loop_end==count,key+" loop region")
	sources[key]={"rate":wav.mix_rate,"frames":count,"loop":loop,"peak":peak,"clip":clip,"rms":rms}
func read_level(topic,seconds=.29):
	await create_timer(seconds).timeout
	var n=tap.get_frames_available()
	var frames=tap.get_buffer(n)
	var l=0.
	var r=0.
	var pk=0.
	for pair in frames:
		l+=pair.x*pair.x
		r+=pair.y*pair.y
		pk=maxf(pk,maxf(absf(pair.x),absf(pair.y)))
	var row={"test":topic,"count":n,"L":sqrt(l/maxi(n,1)),"R":sqrt(r/maxi(n,1)),"peak":pk}
	verify(n>=100 and pk<1. and is_finite(pk),topic+" mixer")
	samples.append(row)
	print("MIX ",row)
	return row
func clear_bed():
	sound.mute()
	await create_timer(.145).timeout
	tap.clear_buffer()
func run():
	g=Game.new()
	root.add_child(g)
	g.setup()
	sound=Bank.new()
	root.add_child(sound)
	tap=AudioEffectCapture.new()
	tap.buffer_length=2.
	var index=AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,tap)
	sound.build()
	for key in sound.samples:inspect(key,sound.samples[key])
	for key in ["rain","river","breeze"]:inspect(key,sound.get(key).stream,true)
	verify(sources.size()==50 and sound.voices.size()==13 and sound.long_voice is AudioStreamPlayer2D,"effect count")
	for key in ["heavy","crack","crash","dodge","ready","burst","surge","boom","slash","clash","arrow","dragon","roar","shell","nine","vortex","flash","ray","cyclone","blades"]:
		verify(sources.has(key),"战斗声源 "+key)
	g.sounds.clear()
	await clear_bed()
	for i in [-1.,1.]:
		var what="左侧脚步" if i<0 else "右侧脚步"
		sound.play("foot",g.p.pos+g.right_dir()*i*9.,g)
		var row=await read_level(what,.38)
		verify(row.peak>.001 and (row.L>row.R*1.14 if i<0 else row.R>row.L*1.14),what)
		await clear_bed()
	g.p.pos=g.at(42.,40.)
	g.sky.force(2,300.)
	sound.update(g,1.,false)
	await create_timer(.1).timeout
	tap.clear_buffer()
	var exposed=await read_level("露天雨")
	var above=sound.rain.volume_db
	g.p.pos=g.at(28.,32.)
	sound.update(g,1.,false)
	await create_timer(.1).timeout
	tap.clear_buffer()
	var inside=await read_level("檐下雨")
	verify(exposed.L>inside.L*1.6 and above>sound.rain.volume_db+8.,"雨声遮蔽")
	g.config.audio=false
	await clear_bed()
	sound.play("bell",g.p.pos,g)
	sound.update(g,1.,false)
	var quiet=await read_level("关闭声音")
	verify(quiet.peak<.0000001,"关闭声音")
	g.config.audio=true
	sound.update(g,1.,false)
	await create_timer(.12).timeout
	tap.clear_buffer()
	var enabled=await read_level("重新打开")
	verify(enabled.peak>.002,"重新打开声音")
	await clear_bed()
	sound.play("bell",g.p.pos+Vector3.RIGHT*67.,g)
	var bell=await read_level("远处镖铃")
	verify(bell.peak>.002,"镖铃可远传")
	await clear_bed()
	sound.play("foot",g.p.pos+Vector3.RIGHT*67.,g)
	var foot=await read_level("远处脚步")
	verify(foot.peak<.0005,"远处脚步剔除")
	sound.shutdown()
	verify(not sound.active and sound.samples.is_empty(),"退出")
	AudioServer.remove_bus_effect(0,index)
	await create_timer(.39).timeout
	sound.free()
	g.free()
	await process_frame
	var record={"build":Game.BUILD,"rate":AudioServer.get_mix_rate(),"engine":AudioServer.get_driver_name(),
		"sources":sources,"samples":samples,"errors":errors}
	var f=FileAccess.open(out+"/日志/声音.json",FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(record,"\t"))
		f.close()
	else:errors.append("保存失败")
	print("AUDIO ",sources.size()," sources, ",samples.size()," mixes, ",errors.size()," failed")
	quit(0 if errors.is_empty() else 1)
