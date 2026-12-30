extends RefCounted
## No executable objects in saves. Serialize the simulation only, write then verify before rotating a backup.
const FORMAT=3
const Sim=preload("res://core/game.gd")
const OLD_HEADER=0x4A485755
const HEADER=0x4A485732
static var shape={}
static var solids=0
const SAVE_KEYS=["s","p","people","log","rng","build"]
const SLOTS=["journey.sav","practice.sav"]
var folder="user://"
var error=""
var last_slot=0
func _init(base="user://"):
	folder=base
	if not folder.ends_with("/"):folder+="/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
func abs_path(name):return ProjectSettings.globalize_path(folder+name)
func read_blob(name):
	var path=folder+name
	if not FileAccess.file_exists(path):return {}
	var f=FileAccess.open(path,FileAccess.READ)
	if not f:return {}
	if f.get_length()<10 or f.get_length()>33554432:return {}
	var header=f.get_32()
	if header not in [HEADER,OLD_HEADER]:return {}
	var length=f.get_32()
	if length!=f.get_length()-(12 if header==HEADER else 8):return {}
	var bytes=f.get_buffer(length)
	if header==HEADER and f.get_32()!=(hash(bytes)&0xffffffff):return {}
	f.close()
	var value=bytes_to_var(bytes)
	return value if typeof(value)==TYPE_DICTIONARY else {}
func ensure_schema():
	if not shape.is_empty():return
	var blank=Sim.new()
	blank.setup(0)
	shape=blank.snapshot()
	solids=blank.land.blocks.size()
	blank.free()
func compatible(d,template):
	if typeof(d)!=TYPE_DICTIONARY:return false
	for key in template:
		if not d.has(key):return false
		var k=typeof(template[key])
		var n=typeof(d[key])
		if k!=n and not (k in [TYPE_INT,TYPE_FLOAT] and n in [TYPE_INT,TYPE_FLOAT]):return false
		if n==TYPE_FLOAT and not is_finite(d[key]):return false
	return true
func later_version(data):
	var version=data.get("version",0)
	return typeof(version)==TYPE_INT and version>FORMAT
func valid(d):
	if typeof(d)!=TYPE_DICTIONARY or d.is_empty():return false
	if d.get("version",-1)!=FORMAT:return false
	for k in SAVE_KEYS:
		if not d.has(k):return false
	if typeof(d.s)!=TYPE_DICTIONARY or typeof(d.p)!=TYPE_DICTIONARY or typeof(d.people)!=TYPE_DICTIONARY:return false
	if d.build!=Sim.BUILD:return false
	ensure_schema()
	if not compatible(d,shape) or not compatible(d.p,shape.p) or not compatible(d.s,shape.s):return false
	if d.s.sights.size()>8:return false
	var seen_sights={}
	for id in d.s.sights:
		if typeof(id)!=TYPE_STRING or id in seen_sights:return false
		for place in preload("res://world/j_region.gd").STOPS:
			if place[1]==id:seen_sights[id]=true
		if not seen_sights.has(id):return false
	if d.frame_pause<0 or d.frame_pause>1.:return false
	for k in ["scene","act","tick","drill","soldiers"]:
		if typeof(d.s[k])!=TYPE_INT:return false
	var school=d.p.get("school_h")
	if typeof(school)!=TYPE_INT or school not in [0,1,2] or d.p.get("skill")!=3-school or d.p.get("flight")!=school+1:return false
	if d.p.get("schools")!=[0,2,2,2,1]:return false
	for key in ["inner","tech","form","edge"]:
		if d.p.get(key)!=1:return false
	if d.s.get("drill",-1) not in range(8) or (d.s.drill!=0 and d.s.scene!=21) or (d.s.get("practice_full",false) and d.s.scene not in [18,19,20,22]):return false
	var move=d.p.get("h_move","")
	if typeof(move)!=TYPE_STRING or (move!="" and (not move.begins_with(["S","P","L"][school]) or move.substr(1).to_int() not in range(1,21))):return false
	if typeof(d.s.get("inn_shift"))!=TYPE_DICTIONARY or typeof(d.s.get("squads"))!=TYPE_ARRAY:return false
	for key in d.s.inn_shift:
		var val=d.s.inn_shift[key]
		if typeof(key)!=TYPE_INT or key not in range(8) or typeof(val)!=TYPE_VECTOR3 or not val.is_finite() or val.length()>1.51:return false
	if d.s.squads.size()>10:return false
	for morale in d.s.squads:
		if typeof(morale) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(morale) or morale<0 or morale>100:return false
	if typeof(d.s.inn_ruin)!=TYPE_DICTIONARY:return false
	for k in d.s.inn_ruin:
		if typeof(k)!=TYPE_INT or k not in range(Sim.Atlas.INN_WOOD.size()) or not compatible(d.s.inn_ruin[k],{"dir":Vector3.ZERO,"time":0.}) or not d.s.inn_ruin[k].dir.is_finite():return false
	if d.s.act not in [0,18,19,20,21] or (d.s.act!=0 and d.s.act!=(19 if d.s.scene==22 else d.s.scene)) or d.s.beat not in range(4):return false
	if d.p.h_frame<0 or d.p.h_length<0 or d.p.qi<0 or d.p.qi>100.01 or d.p.poise<0 or d.p.poise>60.01:return false
	if d.p.lock!="" and not d.people.has(d.p.lock):return false
	if d.p.rage<0. or d.p.rage>200. or d.p.targets.size()>5 or not d.p.dodge_from.is_finite():return false
	for id in d.p.targets:
		if typeof(id)!=TYPE_STRING or not d.people.has(id):return false
	if not d.p.wall_origin.is_finite() or not d.p.ledge.is_finite() or not d.p.wall_norm.is_finite():return false
	if d.p.flight not in [1,2,3] or d.p.inner not in range(1,6) or d.p.tech not in range(1,10) or d.p.form not in range(1,5) or d.p.edge not in range(1,5):return false
	if d.p.schools.size()!=5 or d.p.queued_taps not in range(3):return false
	for slot in range(1,5):
		var number=d.p.schools[slot]
		if typeof(number)!=TYPE_INT or number<1 or number>Sim.Fight.BOOK[slot].size():return false
	if d.s.volley.size()>4:return false
	for shot in d.s.volley:
		if not compatible(shot,{"origin":Vector3.ZERO,"dir":Vector3.ZERO,"kind":"","ticks":0,"hits":[]}):return false
		if shot.kind not in ["dragon","ray","darts","blades","cyclone"] or not shot.origin.is_finite() or not shot.dir.is_finite() or typeof(shot.ticks)!=TYPE_INT or shot.ticks not in range(100):return false
		for id in shot.hits:
			if typeof(id)!=TYPE_STRING or not d.people.has(id):return false
	if d.s.arrows.size()>18:return false
	for bolt in d.s.arrows:
		if not compatible(bolt,{"pos":Vector3.ZERO,"vel":Vector3.ZERO,"ttl":0.,"target":"","origin":""}):return false
		if not bolt.pos.is_finite() or not bolt.vel.is_finite() or not d.people.has(bolt.origin) or (bolt.target!="hero" and not d.people.has(bolt.target)):return false
	if d.s.duel_round not in range(4) or d.s.wave not in [1,2]:return false
	if d.s.quick_fight and d.s.scene!=8:return false
	if d.s.brawl not in range(3) or (d.s.brawl_engaged and d.s.brawl!=1):return false
	for key in ["cart","bag","truck","block","stats","ferry","skiff","passage"]:
		if not compatible(d.s[key],shape.s[key]):return false
	if typeof(d.log)!=TYPE_ARRAY or typeof(d.rng)!=TYPE_INT or typeof(d.get("pin",""))!=TYPE_STRING:return false
	if d.s.cart.nodes.size()<2 or d.s.cart.node<1 or d.s.cart.node>d.s.cart.nodes.size():return false
	if d.s.cart.node==d.s.cart.nodes.size() and not d.s.cart.arrived:return false
	for q in d.s.cart.nodes:
		if typeof(q)!=TYPE_VECTOR3 or not q.is_finite():return false
	if not d.s.cart.pos.is_finite() or not d.s.truck.pos.is_finite() or not d.p.vel.is_finite():return false
	if d.p.wall< -1 or d.p.wall>=solids or d.p.under< -2 or d.p.under>=solids:return false
	if d.s.phase not in range(4) or d.s.season not in range(4) or d.s.heat not in range(6) or d.s.warrant not in range(6):return false
	if d.s.climate not in range(7) or d.s.next_climate not in range(7) or d.s.bamboo.size()!=3:return false
	if d.s.tour not in range(5) or d.s.run_pad not in range(5) or d.s.ghost.size()>620 or d.s.run_trace.size()>620:return false
	if d.s.has("roof_run"):
		var run=d.s.roof_run
		if not compatible(run,{"dry":-1.,"wet":-1.,"from":Vector3.ZERO,"testing":false,"until":0,"tile":-1}):return false
		if not run.from.is_finite() or run.until not in [0,1680,6600] or run.tile< -1 or run.tile>=solids:return false
	if d.s.aid_trip<0 or d.s.aid_trip>d.s.journey+1 or (d.s.ending!="" and d.s.brother!="safe"):return false
	if d.s.passage.on and d.s.passage.who not in ["hero","porter","doctor"]:return false
	if d.p.load not in ["","brother","grain"] or d.p.skill not in [1,2,3,4]:return false
	if (d.p.load=="brother")!=(d.s.brother=="back") or (d.p.load=="grain")!=(d.s.grain=="hero"):return false
	if (d.s.packet=="hero")!=d.s.medicine:return false
	for row in d.log:
		if typeof(row)!=TYPE_ARRAY or row.size()<3 or typeof(row[0])!=TYPE_INT:return false
	for id in d.s.charges:
		if not d.s.cases.has(id):return false
	for id in d.s.pending:
		if not d.s.cases.has(id):return false
	for id in d.s.deals:
		var deal=d.s.deals[id]
		if typeof(deal)!=TYPE_DICTIONARY or not deal.has_all(["result","who","amount","title","tick"]):return false
		if typeof(id)!=TYPE_INT or id<1 or id>d.s.journey:return false
	var b=d.s.bag
	if typeof(b)!=TYPE_DICTIONARY:return false
	for key in ["id","v","pos","vel","status","owner","local","safe"]:
		if not b.has(key):return false
	if b.id!=d.s.journey or b.v<0 or d.s.cash<0 or d.s.scene<0 or d.s.scene>=Sim.Routes.LIST.size():return false
	if not b.status in ["sealed","hand","truck","ground","float","air","done"]:return false
	if (b.status=="sealed" and b.owner!="cart") or (b.status=="truck" and b.owner!="truck"):return false
	if b.status=="hand" and b.owner not in ["hero","esc1","esc2","thief"]:return false
	if b.status in ["ground","float","air","done"] and b.owner!="":return false
	if (b.status=="done")!=d.s.deals.has(b.id) and d.s.scene!=1:return false
	if typeof(d.p.get("pos"))!=TYPE_VECTOR3 or not d.p.pos.is_finite() or not b.pos.is_finite() or not b.vel.is_finite():return false
	if not d.p.has("energy") or not d.p.has("yaw") or not d.p.has("load"):return false
	if d.s.soldiers<1 or d.s.soldiers>100 or d.people.size()>215:return false
	for id in shape.people:
		if not d.people.has(id):return false
	for i in range(d.s.soldiers):
		if not d.people.has("troop"+str(i)):return false
	for id in d.people:
		var a=d.people[id]
		var exemplar=shape.people.get(id,shape.people.troop0)
		if not compatible(a,exemplar) or a.id!=id or a.role!=exemplar.role:return false
		if a.has("launch") and not compatible(a,{"launch":0.,"lift_speed":0.}):return false
		if a.has("impact") and (typeof(a.impact)!=TYPE_VECTOR3 or not a.impact.is_finite()):return false
		if not a.pos.is_finite() or not a.home.is_finite() or not a.face.is_finite():return false
		if a.target!="" and a.target!="hero" and not d.people.has(a.target):return false
		if a.report!="" and not d.s.cases.has(a.report):return false
		if a.has("isle_exit") and (typeof(a.isle_exit)!=TYPE_INT or a.isle_exit not in [-1,0,1]):return false
		if a.has("swimming") and typeof(a.swimming)!=TYPE_BOOL:return false
		if a.to_guard!="" and not d.people.has(a.to_guard):return false
	return Sim.Fight.valid_h(d)
func write_blob(name,value,check=false):
	var tmp=name+".pending"
	var path=folder+tmp
	var f=FileAccess.open(path,FileAccess.WRITE)
	if not f:
		error="无法写入存档目录"
		return false
	var bytes=var_to_bytes(value)
	f.store_32(HEADER)
	f.store_32(bytes.size())
	f.store_buffer(bytes)
	f.store_32(hash(bytes)&0xffffffff)
	f.flush()
	f.close()
	var test=read_blob(tmp)
	if test.is_empty() or (check and not valid(test)):
		error="写后校验失败，原进度已保留"
		return false
	if FileAccess.file_exists(folder+name):
		var cur=read_blob(name)
		if check and later_version(cur):
			error="现有存档来自较新版本，已保留"
			return false
		if not check or valid(cur):
			if DirAccess.copy_absolute(abs_path(name),abs_path(name+".backup"))!=OK:
				error="不能写入备份，已保留原档"
				return false
	if DirAccess.rename_absolute(abs_path(tmp),abs_path(name))!=OK:
		error="未能替换存档，原进度仍可读"
		return false
	return true
func save(game):
	error=""
	var slot=0 if game.s.scene==0 else 1
	var data=game.snapshot()
	data.saved_time=Time.get_datetime_string_from_system(false,true)
	if not valid(data):
		error="人物或银袋归属异常，未覆盖原档"
		return false
	var ok=write_blob(SLOTS[slot],data,true)
	if ok:
		game.need_save=false
		last_slot=slot
		game.record("保存","自由江湖" if slot==0 else "独立试玩")
	return ok
func load_game(slot=0,backup=false):
	error=""
	var name=SLOTS[slot]
	var suffix=".backup" if backup else ""
	var data=read_blob(name+suffix)
	if valid(data):
		last_slot=slot
		return data
	if later_version(data) and not backup:
		error="已有更新版本的存档，请选备份。"
		return {}
	if not backup:
		data=read_blob(name+".backup")
		if valid(data):
			last_slot=slot
			error="主档异常，已恢复可读备份"
			return data
	error="没有可读取的存档"
	return {}
func exists(slot=0):return FileAccess.file_exists(folder+SLOTS[slot]) or FileAccess.file_exists(folder+SLOTS[slot]+".backup")
func marks():
	var result={}
	for name in ["trials.cfg","trials.cfg.backup"]:
		var marks_found=read_blob(name)
		for key in marks_found:
			if typeof(key)==TYPE_INT and key>=1 and key<Sim.Routes.LIST.size():result[key]=Sim.Routes.LIST[key][0]
		if not result.is_empty():break
	return result
func settings():
	return read_blob("controls.cfg")
func save_settings(settings,bindings):
	return write_blob("controls.cfg",{"config":settings,"keys":bindings})
func export_trace(game):
	var x=read_blob("trace-index")
	var i=posmod(x.get("n",-1)+1,5)
	var f=FileAccess.open(folder+"trace-"+str(i)+".json",FileAccess.WRITE)
	if not f:return ""
	var data={"version":FORMAT,"build":game.BUILD,"scene":game.s.scene,"seed":game.s.seed,
		"frame":game.s.tick,"events":game.case_events,"recent_input":game.sample,"journal":game.journal,"goals":game.s.achievements}
	f.store_string(JSON.stringify(data,"\t"))
	f.close()
	write_blob("trace-index",{"n":i})
	return abs_path("trace-"+str(i)+".json")
