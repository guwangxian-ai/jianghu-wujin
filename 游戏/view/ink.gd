extends Node3D
## An instanced sketchbook of unit primitives. The town is baked once, actors share streaming batches.
const SNOW=Color("faf8f3")
const WHITE=Color("e8e6e1")
const PLASTER=Color("dedbd6")
const STONE=Color("c6c4c2")
const PAVE=Color("d4d1cf")
const SOFT=Color("aaa9aa")
const HAZE=Color("a0a3ad")
const TILE=Color("62626b")
const SLATE=Color("52535e")
const GRAPH=Color("343843")
const INK=Color("242933")
const WOOD=Color("9e9183")
const PALE=Color("c9bdb1")
const GOLD=Color("eab253")
const HONEY=Color("fbce74")
const CYAN=Color("50e7e2")
const INDIGO=Color("335779")
const SAGE=Color("499488")
const RED=Color("d82a30")
const WINE=Color("942e39")
const NAVY=Color("28374a")
const BROWN=Color("765542")
const UP=Vector3.UP
const ID=Basis.IDENTITY
var library={}
var buckets={}
var dynamic=true
var per_chunk=false
var stamp=0
var xf=Transform3D.IDENTITY
var clip=0.
var shadow=true
var crowd_detail=false
const CROWD_MESH={"ball":"low","round":"low","skirt":"far_skirt","taper":"far_taper","cap":"far_cap","post":"far_post","rod":"far_rod"}
func _init(bank=null,bake=false):
	per_chunk=bake
	dynamic=not bake
	if bank!=null:library=bank
	else:build_meshes()
func build_meshes():
	var matte=StandardMaterial3D.new()
	matte.vertex_color_use_as_albedo=true
	matte.vertex_color_is_srgb=true
	matte.roughness=.86
	matte.metallic_specular=.24
	library.base=matte
	var dark=matte.duplicate()
	dark.roughness=.48
	dark.metallic=.11
	library.glaze=dark
	var shine=matte.duplicate()
	shine.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	library.shine=shine
	for key in ["box","tile","mark"]:
		var m=BoxMesh.new()
		m.size=Vector3.ONE
		m.material=dark if key=="tile" else (shine if key=="mark" else matte)
		library[key]=m
	for key in ["ball","round","low","bead"]:
		var m=SphereMesh.new()
		m.radius=.5
		m.height=1.
		m.radial_segments={"ball":16,"round":30,"low":9,"bead":12}[key]
		m.rings={"ball":8,"round":15,"low":4,"bead":6}[key]
		m.material=shine if key=="bead" else matte
		library[key]=m
	for key in ["rod","post","taper","skirt","cone","cap","peak","trunk","disc"]:
		var m=CylinderMesh.new()
		m.top_radius={"rod":.5,"post":.5,"taper":.34,"skirt":.314,"cone":.0,"cap":.112,"peak":.072,"trunk":.29,"disc":.5}[key]
		m.bottom_radius=.5
		m.height=1.
		m.radial_segments={"rod":10,"post":22,"taper":16,"skirt":22,"cone":16,"cap":20,"peak":8,"trunk":8,"disc":22}[key]
		m.rings=1
		m.material=shine if key=="disc" else matte
		library[key]=m
	var hoop=TorusMesh.new()
	hoop.inner_radius=.36
	hoop.outer_radius=.5
	hoop.ring_segments=6
	hoop.rings=20
	hoop.material=matte
	library.hoop=hoop
	var ring=hoop.duplicate()
	ring.material=shine
	ring.inner_radius=.462
	library.ring=ring
	preload("res://view/j_surfaces.gd").install(library)
func begin():
	stamp+=1
	xf=Transform3D.IDENTITY
	for e in buckets.values():e[1]=0
func origin(pos:Vector3,rot=0.,scale=1.):
	xf=Transform3D(Basis(UP,rot).scaled_local(Vector3.ONE*scale),pos)
func reset():
	xf=Transform3D.IDENTITY
func append(kind:String,pos:Vector3,sz:Vector3,tint:Color,basis:Basis=ID):
	if sz.x<=.00001 or sz.y<=.00001 or sz.z<=.00001:return
	if crowd_detail:kind=CROWD_MESH.get(kind,kind)
	var t=xf*Transform3D(basis.scaled_local(sz),pos)
	var k=kind
	if per_chunk:k=kind+":"+str(floori(t.origin.x/53.))+":"+str(floori(t.origin.z/53.))
	if not buckets.has(k):
		var inst=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=library[kind]
		inst.multimesh=mm
		if not shadow or kind in ["mark","bead","disc","ring"]:inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var far=clip
		if per_chunk and far<=0.:
			far=255. if kind in ["j_hip","j_outer","j_gable","j_eaves","j_crown","j_pine","j_peach","j_willow","lime","masonry","trunk","karst"] or "roof" in kind else 153.
			if kind in ["bead","hoop","disc","ring","j_meadow"]:far=91.
		if far>0.:
			inst.visibility_range_end=far
			inst.visibility_range_end_margin=5.
		add_child(inst)
		buckets[k]=[mm,0,[],[],inst]
	var bucket=buckets[k]
	var i=bucket[1]
	bucket[1]+=1
	if i>=bucket[2].size():
		bucket[2].append(t)
		bucket[3].append(tint)
	else:
		bucket[2][i]=t
		bucket[3][i]=tint
func flush():
	for e in buckets.values():
		var mm:MultiMesh=e[0]
		var count:int=e[1]
		if mm.instance_count<count:
			mm.instance_count=nearest_po2(maxi(count,8)) if dynamic else count
		if mm.visible_instance_count!=count:mm.visible_instance_count=count
		var transforms:Array=e[2]
		var colors:Array=e[3]
		for i in range(count):
			mm.set_instance_transform(i,transforms[i])
			mm.set_instance_color(i,colors[i])
		if not dynamic:
			e[2].clear()
			e[3].clear()
func box(x,y,z,w,h,d,tint:Color,basis=ID,key="box"):
	append(key,Vector3(x,y,z),Vector3(w,h,d),tint,basis)
func cube(pos:Vector3,sz:Vector3,tint:Color,basis=ID,key="box"):
	append(key,pos,sz,tint,basis)
func ball(pos:Vector3,sz:Vector3,tint:Color,basis=ID,key="ball"):
	append(key,pos,sz,tint,basis)
func orb(pos:Vector3,d:float,tint:Color,key="ball"):
	append(key,pos,Vector3.ONE*d,tint)
func cyl(pos:Vector3,w:float,h:float,tint:Color,basis=ID,key="rod"):
	append(key,pos,Vector3(w,h,w),tint,basis)
func beam(a:Vector3,b:Vector3,w:float,tint:Color,key="rod",d=-1.):
	var v=b-a
	if v.length_squared()<.0000001:return
	var e=v.normalized()
	var x=e.cross(Vector3.BACK if absf(e.z)<.99 else Vector3.RIGHT).normalized()
	var axis=Basis(x,e,x.cross(e))
	append(key,(a+b)*.5,Vector3(w,v.length(),d if d>0 else w),tint,axis)
func panel(a,b,width,depth,color,key="box"):
	beam(a,b,width,color,key,depth)
func roof(x,y,z,w,d,rise,color=TILE,marker=false,outer=false):
	preload("res://view/j_arch_mesh.gd").install(library)
	var kind="j_outer" if outer else ("j_gable" if w>6.0 else "j_eaves")
	append(kind,Vector3(x,y,z),Vector3(w,maxf(rise,.13),d),color)
	if marker:box(x,y+.03,z+d*.5-.07,minf(w*.65,4.25),.036,.1,HONEY,ID,"mark")
func flag(pos,scale,tint):
	if not library.has("jp_flag"):preload("res://view/j_prop_mesh.gd").new().hardware(library)
	cyl(pos+UP*1.85*scale,.064*scale,3.7*scale,Color("553321"))
	cyl(pos+UP*3.73*scale,.136*scale,.256*scale,GOLD,ID,"cap")
	for y in [2.11,3.35,3.54]:
		cyl(pos+UP*y*scale,.087*scale,.062*scale,Color("ce9745"))
	beam(pos+Vector3(-.12,3.44,0)*scale,pos+Vector3(1.06,3.44,0)*scale,.054*scale,BROWN)
	append("jp_flag",pos,Vector3.ONE*scale,tint.lightened(.1))
	append("jp_thread",pos,Vector3.ONE*scale,Color.WHITE)
func wheel(pos,size,roll,axis=Vector3.RIGHT):
	if not library.has("jp_rim"):preload("res://view/j_prop_mesh.gd").new().hardware(library)
	var b=Basis(Vector3.BACK,-PI*.5) if axis==Vector3.RIGHT else Basis(Vector3.RIGHT,PI*.5)
	append("jp_rim",pos,Vector3.ONE*size,Color.WHITE,b*Basis(UP,-roll))
func crate(pos,size,base=PALE):
	if not library.has("jp_chest"):preload("res://view/j_prop_mesh.gd").new().hardware(library)
	append("jp_chest",pos,size,base.lightened(.35))
