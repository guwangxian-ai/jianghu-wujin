extends RefCounted
## Reusable, indexed profiles for the fittings, animals, and boats of Linchuan.
## Ring radius, center and tone can all vary independently along each section.
var v:=PackedVector3Array()
var n:=PackedVector3Array()
var uv:=PackedVector2Array()
var cols:=PackedColorArray()
var idx:=PackedInt32Array()
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK

func vert(p:Vector3,dir:Vector3,t:Vector2,c:Color):
	v.push_back(p)
	n.push_back(dir.normalized())
	uv.push_back(t)
	cols.push_back(c)
func patch(start:int,stride:int,reverse=false):
	var b=start+stride
	if not reverse:idx.append_array(PackedInt32Array([start,b,start+1,start+1,b,b+1]))
	else:idx.append_array(PackedInt32Array([start,start+1,b,start+1,b+1,b]))
func point(row,a:float,z_axis:bool):
	# Section format [length,radius across,radius in profile,center offset,optional tone].
	var x=cos(a)*row[1]
	var y=sin(a)*row[2]+row[3]
	return Vector3(x,y,row[0]) if z_axis else Vector3(x,row[0],y)

func loft(rows:Array,colour:Color,z_axis=false,segments=24,scale_uv=Vector2.ONE,xform=Transform3D.IDENTITY):
	var off=v.size()
	for j in range(rows.size()):
		var r=rows[j]
		var prev=rows[maxi(0,j-1)]
		var after=rows[mini(j+1,rows.size()-1)]
		for i in range(segments+1):
			var u=float(i)/segments
			var a=TAU*u
			var p=point(r,a,z_axis)
			var tangent=point(r,a+.005,z_axis)-point(r,a-.005,z_axis)
			var axial=point(after,a,z_axis)-point(prev,a,z_axis)
			var normal=tangent.cross(axial) if z_axis else axial.cross(tangent)
			if normal.length_squared()<.00000000000001:normal=Z if z_axis else UP
			var tint=r[4] if r.size()>4 else colour
			vert(xform*p,xform.basis*normal,Vector2(u,float(j)/(rows.size()-1))*scale_uv,tint)
			if i<segments and j<rows.size()-1:patch(off+j*(segments+1)+i,segments+1,not z_axis)
func prism(pos:Vector3,size:Vector3,tint:Color,rot=Basis.IDENTITY):
	for ax in [0,1,2]:
		for sign1 in [-1.,1.]:
			var x=rot[(ax+1)%3]*size[(ax+1)%3]*.5*sign1
			var y=rot[(ax+2)%3]*size[(ax+2)%3]*.5
			var normal=rot[ax]*sign1
			var c=pos+normal*size[ax]*.5
			var start=v.size()
			vert(c-x-y,normal,Vector2.ZERO,tint)
			vert(c+x-y,normal,Vector2.RIGHT,tint)
			vert(c-x+y,normal,Vector2.DOWN,tint)
			vert(c+x+y,normal,Vector2.ONE,tint)
			patch(start,2)
func mesh(mat):
	var l=[]
	l.resize(Mesh.ARRAY_MAX)
	l[Mesh.ARRAY_VERTEX]=v
	l[Mesh.ARRAY_NORMAL]=n
	l[Mesh.ARRAY_TEX_UV]=uv
	l[Mesh.ARRAY_COLOR]=cols
	l[Mesh.ARRAY_INDEX]=idx
	var result=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,l)
	result.surface_set_material(0,mat)
	v=PackedVector3Array()
	n=PackedVector3Array()
	cols=PackedColorArray()
	uv=PackedVector2Array()
	idx=PackedInt32Array()
	return result

static func materials(bank):
	if bank.has("jp_linen"):return
	# Small repeating weave. The seed is fixed so loading does not touch the simulation RNG.
	var weave=Image.create(64,64,false,Image.FORMAT_RGB8)
	var rng=RandomNumberGenerator.new()
	rng.seed=1781
	for i in range(64):
		for j in range(64):
			var a=.88+rng.randf_range(-.05,.05)+(.087 if (i+j)%4<2 else -.056)
			if i%8==0 or j%8==0:a-=.09
			weave.set_pixel(i,j,Color(a,a,a))
	weave.generate_mipmaps()
	var linen=bank.base.duplicate()
	linen.albedo_texture=ImageTexture.create_from_image(weave)
	linen.cull_mode=BaseMaterial3D.CULL_DISABLED
	linen.roughness=.87
	bank.jp_linen=linen
	var fur=bank.base.duplicate()
	fur.albedo_texture=linen.albedo_texture
	fur.roughness=.58
	fur.metallic_specular=.42
	bank.jp_fur=fur
	var bronze=bank.base.duplicate()
	bronze.metallic=.46
	bronze.roughness=.4
	bank.jp_bronze=bronze
	var pottery=bank.base.duplicate()
	pottery.roughness=.26
	pottery.metallic_specular=.51
	bank.jp_pottery=pottery
	var paper=linen.duplicate()
	paper.emission_enabled=true
	paper.emission=Color("ff5220")
	paper.emission_energy_multiplier=.42
	bank.jp_paper=paper

func flag_pt(u:float,t:float):
	var rag=.115*pow(absf(sin(u*PI*3.)),1.7)
	return Vector3(.055+u*.89+.11*t*t,3.411-t*(1.47-rag),
		t*(.147*sin(u*TAU+t*2.3)-.215*t)+.025*sin(u*TAU*4.))
func embroidery(path:Array,width:float,front:float,dye:Color):
	# Keep silk cords on the wrinkled fabric, using its surface derivatives.
	for k in range(1,path.size()):
		var a=path[k-1]
		var b=path[k]
		var side=(b-a).orthogonal().normalized()*width*.5*Vector2(1.,.65)
		var steps=maxi(1,ceili(a.distance_to(b)*31.))
		var off=v.size()
		for j in range(steps+1):
			for sign1 in [-1.,1.]:
				var p=a.lerp(b,float(j)/steps)+side*sign1
				var base=flag_pt(p.x,p.y)
				var du=flag_pt(p.x+.001,p.y)-base
				var dt=flag_pt(p.x,p.y+.001)-base
				var normal=dt.cross(du).normalized()*front
				vert(base+normal*.0115,normal,p*7.,dye)
			if j<steps:patch(off+j*2,2,front<0.)

func hardware(bank):
	materials(bank)
	if bank.has("jp_rim"):return
	var steel=Color("484240")
	var aged=Color("6c4935")
	var pin=Color("c19150")
	var gold=Color("d8ae6a")
	# Wheel around local Y, diameter one. Iron tire, wooden felloe, 14 spokes and hub.
	var rows=[
		[-.041,.412,.412,0.,aged],[-.045,.424,.424,0.,aged],[-.045,.478,.478,0.,aged],
		[-.049,.482,.482,0.,steel],[-.049,.494,.494,0.,steel],[-.043,.500,.500,0.,steel],
		[.043,.500,.500,0.,steel],[.049,.494,.494,0.,steel],[.049,.482,.482,0.,steel],
		[.045,.478,.478,0.,aged],[.045,.424,.424,0.,aged],[.041,.412,.412,0.,aged],[-.041,.412,.412,0.,aged]]
	loft(rows,aged,false,36)
	for k in range(14):
		var a=k*TAU/14.
		var radius=Basis(UP,a)
		prism(radius*X*.252,Vector3(.344,.042,.037),Color("a47a51") if k%2==0 else Color("90603c"),radius)
		for side in [-1.,1.]:
			prism(radius*X*.462+UP*.046*side,Vector3(.024,.014,.018),pin,radius)
	loft([[-.135,.001,.001,0.,pin],[-.135,.058,.058,0.,pin],[-.112,.062,.062,0.,steel],
		[-.095,.096,.096,0.,steel],[-.076,.101,.101,0.,pin],[-.057,.099,.099,0.,aged],
		[.057,.099,.099,0.,aged],[.076,.101,.101,0.,pin],[.095,.096,.096,0.,steel],
		[.112,.062,.062,0.,steel],[.135,.058,.058,0.,pin],[.135,.001,.001,0.,pin]],aged,false,20)
	bank.jp_rim=mesh(bank.jp_bronze)
	# Scalloped silk banner, gold border and a stepped seal, fitted to the crossbar.
	var nn=28
	var mm=22
	for j in range(mm+1):
		var ty=float(j)/mm
		for i in range(nn+1):
			var tx=float(i)/nn
			var pt=flag_pt(tx,ty)
			var dx=-ty*.93*cos(tx*TAU+ty*2.3)-.61*cos(tx*TAU*4.)
			var border=i in [1,nn-1] or j in [1,mm-1]
			vert(pt,Vector3(dx,-.12,1),Vector2(tx,ty)*Vector2(3.,4.5),Color("bca389") if border else Color.WHITE)
			if i<nn and j<mm:patch(j*(nn+1)+i,nn+1,true)
	bank.jp_flag=mesh(bank.jp_linen)
	# A needle-spun swallow enclosed in a roundel, with a narrow double hem.
	var centre=Vector2(.5,.436)
	var ring=[]
	for i in range(41):
		ring.append(centre+Vector2(.322*cos(i*TAU/40.),.206*sin(i*TAU/40.)))
	for front in [-1.,1.]:
		embroidery([Vector2(.054,.045),Vector2(.946,.045),Vector2(.946,.948),Vector2(.054,.948),Vector2(.054,.045)],.019,front,gold)
		embroidery(ring,.025,front,Color("efcb8f"))
		for side in [-1.,1.]:
			var outline=[Vector2(.0,-.096),Vector2(.0,.052),Vector2(.087,.117),Vector2(.043,.018),
				Vector2(.154,-.004),Vector2(.245,-.071),Vector2(.061,-.030),Vector2(.0,.029)]
			for i in range(outline.size()):outline[i]=centre+outline[i]*Vector2(side,1.)
			embroidery(outline,.035,front,Color("f4d797"))
	bank.jp_thread=mesh(bank.jp_linen)
	# Both the map and the escort wagons use iron-strapped cedar chests.
	var iron=Color("55443a")
	for side in [-1.,1.]:
		for h in range(4):
			prism(Vector3(0.,-.375+h*.25,.475*side),Vector3(.986,.242,.045),Color("bb9068") if h%2 else Color("b38862"))
			prism(Vector3(.475*side,-.375+h*.25,0.),Vector3(.044,.242,.945),Color("a87a55"))
			prism(Vector3(-.375+h*.25,.476*side,0),Vector3(.244,.044,.939),Color("c39b70"))
		for dx in [-.38,.38]:
			prism(Vector3(dx,0.,.501*side),Vector3(.086,.997,.02),iron)
			prism(Vector3(dx,.501*side,0),Vector3(.086,.023,1.01),iron)
			for y in [-.38,-.07,.22,.38]:
				prism(Vector3(dx,y,.512*side),Vector3(.026,.026,.015),pin)
		for y in [-.4,.4]:prism(Vector3(.502*side,y,0),Vector3(.028,.119,1.),aged)
		prism(Vector3(0,.178,side*.505),Vector3(.141,.118,.022),pin)
		prism(Vector3(0,.123,side*.518),Vector3(.046,.166,.026),steel)
		prism(Vector3(0,.245,side*.52),Vector3(.997,.021,.018),iron)
	bank.jp_chest=mesh(bank.base)
