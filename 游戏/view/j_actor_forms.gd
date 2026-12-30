extends RefCounted
## A component is a solid loft, a swept strand, or a draped panel. Build the
## indexed vertex streams only once. Every joint is instanced by actors.gd.
const Sheet=preload("res://view/j_actor_swatch.gd")
const W=Color.WHITE
const BRASS=Color("d7a757")
const EDGE=Color("f3d89a")
const HIDE=Color("664736")
const BLACK=Color("201d1c")
const EBONY=Color("302827")
const SKIN=Color("ce9270")
const SILVER=Color("e1e6e9")
const RED=Color("ab2420")
const JADE=Color("31b491")
const BLUE=Color("42c2c1")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const O=Vector3.ZERO
const V=Vector3.ONE
const I=Basis.IDENTITY
var verts=PackedVector3Array()
var norms=PackedVector3Array()
var ink=PackedColorArray()
var uv=PackedVector2Array()
var uv2=PackedVector2Array()
var idx=PackedInt32Array()
var mid_idx=PackedInt32Array()
var mid_keys={}
var rects=Sheet.positions()
var material
var atlas
var lib
var xf=Transform3D.IDENTITY
var nverts=0
var ntris=0
func install(bank):
	lib=bank
	var img=Image.new()
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/j_actor_surface.png"))!=OK:
		push_error("J actor surface unavailable")
		img=Image.create(Sheet.SIZE,Sheet.SIZE,false,Image.FORMAT_RGBA8)
		img.fill(W)
	img.generate_mipmaps()
	atlas=ImageTexture.create_from_image(img)
	var shader=Shader.new()
	shader.code="""shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D swatches : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 dye;
void vertex(){
	dye = mix(COLOR.rgb/12.92,pow((COLOR.rgb+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),COLOR.rgb));
}
void fragment(){
	vec3 tex=texture(swatches,UV).rgb;
	float intensity=clamp(dot(tex,vec3(.27,.64,.09)) * 7.45, .32, 1.9);
	ALBEDO=mix(tex*1.18,vec3(intensity),UV2.x)*dye;
	METALLIC=UV2.y;
	ROUGHNESS=.82-.54*UV2.y;
	SPECULAR=.28+.21*UV2.y;
}"""
	material=ShaderMaterial.new()
	material.shader=shader
	material.set_shader_parameter("swatches",atlas)
	make_faces()
	hair()
	hats()
	clothing()
	limbs()
	arms()
	accessories()
	crowd()
	lib["j_atlas"]=atlas
	lib["j_mid_keys"]=mid_keys
func store(kind):
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=norms
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=uv2
	arrays[Mesh.ARRAY_COLOR]=ink
	arrays[Mesh.ARRAY_INDEX]=idx
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	m.surface_set_material(0,material)
	lib["j_"+kind]=m
	# The middle distance keeps the same seams, textures and bone locations.
	# Skip tiny components so LOD switches do not double every draw call.
	if idx.size()>1500 and mid_idx.size()*2<idx.size() and kind not in ["face_hero","back","silk","scarf","jian"]:
		arrays[Mesh.ARRAY_INDEX]=mid_idx
		var mid=ArrayMesh.new()
		mid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mid.surface_set_material(0,material)
		lib["jm_"+kind]=mid
		mid_keys[kind]="jm_"+kind
	nverts+=verts.size()
	ntris+=idx.size()/3
	verts=PackedVector3Array()
	norms=PackedVector3Array()
	ink=PackedColorArray()
	uv=PackedVector2Array()
	uv2=PackedVector2Array()
	idx=PackedInt32Array()
	mid_idx=PackedInt32Array()
	xf=Transform3D.IDENTITY
func st(key,u,v):
	if key=="":return Vector2(.5,.9)
	var r:Rect2=rects[key]
	return (r.position+Vector2(1.5,1.5)+(r.size-Vector2(3.,3.))*Vector2(clampf(u,0.,1.),clampf(v,0.,1.)))/float(Sheet.SIZE)
func add(p:Vector3,key:String,u:float,v:float,c:Color,dye:float=0.,metal:float=0.):
	verts.append(xf*p)
	norms.append(U)
	ink.append(c)
	uv.append(st(key,u,v))
	uv2.append(Vector2(dye,metal))
func grid(first:int,cols:int,rows:int,loop=true,invert=false):
	var w=cols+1
	var hstep=3 if cols>=18 else 2 if cols>=8 else 1
	var vstep=4 if rows>=22 else 2 if rows>=6 else 1
	for j in range(0,rows,vstep):
		for i in range(0,cols,hstep):
			var k=first+j*w+i
			var di=mini(hstep,cols-i)
			var dj=mini(vstep,rows-j)*w
			mid_idx.append(k)
			mid_idx.append(k+(dj if invert else di))
			mid_idx.append(k+(di if invert else dj))
			mid_idx.append(k+di+dj)
			mid_idx.append(k+(di if invert else dj))
			mid_idx.append(k+(dj if invert else di))
	for j in range(rows+1):
		for i in range(w):
			var k=first+j*w+i
			var left=k+cols-1 if loop and i==0 else (k-1 if i else k)
			var right=k-cols+1 if loop and i==cols else (k+1 if i<cols else k)
			var dx=verts[right]-verts[left]
			var dy=verts[k+w if j<rows else k]-verts[k-w if j else k]
			var normal=dy.cross(dx)
			if normal.length_squared()<.00000000000001:normal=U
			norms[k]=normal.normalized()*(-1. if invert else 1.)
			if i<cols and j<rows:
				idx.append(k)
				idx.append(k+w if invert else k+1)
				idx.append(k+1 if invert else k+w)
				idx.append(k+w+1)
				idx.append(k+1 if invert else k+w)
				idx.append(k+w if invert else k+1)
# profile rows: y, horizontal half-width, sagittal radius, optional sagittal
# offset and lateral offset. Always order rows from bottom to top.
func loft(rows:Array,tex="",c=W,n=18,fold=.0,dye=.0,metal=.0,skew=.0):
	var first=verts.size()
	var h=maxf(rows[-1][0]-rows[0][0],.0001)
	for r in range(rows.size()):
		var k=rows[r]
		var v=float(k[0]-rows[0][0])/h
		for i in range(n+1):
			var a=TAU*i/n-PI
			var ripple=sin(a*7.+v*.8)+.4*sin(a*11.-1.8*v)+.46*cos(5.*a-1.75*v)
			var rr=1.+ripple*fold
			var width=float(k[1])
			var p=Vector3(sin(a)*width*rr,k[0]+sin(a+v*.6)*skew,-cos(a)*float(k[2])*rr)
			if k.size()>=4:p.z+=k[3]
			if k.size()>=5:p.x+=k[4]
			var shade=clampf(.95+ripple*fold*.9,.65,1.08)
			add(p,tex,.5+.5*sin(a),1.-v,c*shade,dye,metal)
	grid(first,n,rows.size()-1)
func bead(p:Vector3,s:Vector3,c:Color,tex="",metal=.0,n=12):
	var old=xf
	xf=xf*Transform3D(I,p)
	var rows=[]
	for i in range(9):
		var a=(i/8.-.5)*(PI-.031)
		rows.append([sin(a)*s.y,cos(a)*s.x,cos(a)*s.z])
	loft(rows,tex,c,n,0.,0.,metal)
	xf=old
func tube(points:Array,widths:Array,c:Color,tex="",metal=.0,n=7,squash=1.):
	var first=verts.size()
	var ref=Z
	for j in range(points.size()):
		var dir=(points[mini(j+1,points.size()-1)]-points[maxi(j-1,0)]).normalized()
		if absf(dir.dot(ref))>.973:ref=X if absf(dir.x)<.8 else U
		var side=dir.cross(ref).normalized()
		ref=side.cross(dir).normalized()
		for i in range(n+1):
			var a=TAU*i/n
			var p=points[j]+(side*sin(a)-ref*cos(a)*squash)*widths[j]
			add(p,tex,.5+.5*sin(a),j/float(points.size()-1),c,0.,metal)
	grid(first,n,points.size()-1)
func line(a,b,r,c,metal=.0,n=9):
	tube([a,b],[r,r],c,"",metal,n)
func ring(y,rx,rz,w,c,metal=.0,tilt=.0):
	var path=[]
	var widths=[]
	for i in range(25):
		var a=i*TAU/24.
		path.append(Vector3(sin(a)*rx,y+sin(a+.4)*tilt,-cos(a)*rz))
		widths.append(w)
	tube(path,widths,c,"",metal,5)
func make_faces():
	for key in ["hero","qing","master","inn","patient","witness","porter","river","healer","trader","vendor","runner","escort","guild","straw","masked","captain","marshal","jailer","guard","soldier","arrow","flag"]:
		var lady=key in ["qing","inn","vendor","guild","healer"]
		var jaw=.86 if lady else (1.09 if key in ["captain","guard","jailer"] else 1.)
		# Modelled cheekbone, brow, nose bridge, nostril, mouth and chin.
		var rings=[
			[-.126,.022*jaw,-.078,-.047,.998,0.],
			[-.116,.043*jaw,-.094,-.012,.953,.003],
			[-.099,.062*jaw,-.094,.042,.892,.002],
			[-.087,.069*jaw,-.094,.058,.854,.001],
			[-.078,.073*jaw,-.097,.071,.817,.006],
			[-.070,.076*jaw,-.098,.076,.780,.002],
			[-.062,.078,-.095,.083,.743,.003],
			[-.053,.081,-.096,.090,.708,.013],
			[-.045,.083,-.097,.094,.683,.022],
			[-.034,.087,-.098,.097,.635,.021],
			[-.022,.088,-.097,.101,.586,.014],
			[-.008,.087,-.093,.106,.520,.011],
			[.006,.086,-.092,.111,.468,.009],
			[.021,.087,-.098,.115,.408,.007],
			[.041,.086,-.099,.117,.326,.001],
			[.067,.084,-.097,.112,.218,.0],
			[.090,.076,-.087,.105,.13,.0],
			[.118,.057,-.053,.081,.06,.0],
			[.133,.015,-.012,.038,.01,.0]]
		# Duplicate temple verts. Adjacent UV islands must never interpolate
		# across the other faces, leather and fabric in the atlas.
		var sides=18 if key=="hero" else 12
		for side in [0,1]:
			var start=verts.size()
			for row in rings:
				for i in range(sides+1):
					var a=PI*(i/float(sides)-.5+side)
					face_sample(row,key,a,side==0)
			grid(start,sides,rings.size()-1,false)
		for s in [-1.,1.]:
			bead(Vector3(s*.087,-.014,.004),Vector3(.011,.032,.021),W,"skin",0.,8)
			bead(Vector3(s*.095,-.012,.002),Vector3(.005,.017,.012),Color("b87957"),"",0.,6)
		store("face_"+key)
func face_sample(row,key,a,front):
	var co=cos(a)
	var x=sin(a)*row[1]
	var z=lerpf((row[3]+row[2])*.5,row[2] if co>=0. else row[3],absf(co))
	if co>.0:
		z-=row[5]*exp(-x*x*4100.)
		z+=.006*exp(-pow((absf(x)-.039)*49.,2)-pow((row[0]-.004)*89.,2))
		z-=.0045*exp(-pow((absf(x)-.046)*48.,2)-pow((row[0]+.031)*69.,2))
	var f=smoothstep(-.27,.37,co)
	var u=.5+sin(a)*(.443-.08*pow(absf(sin(a)),3.))*clampf(row[1]/.082,.4,1.)
	if key in ["inn","witness","vendor","trader","river","healer","master"]:
		# Single oblique portraits have an offset nose. Put it back on the
		# sculpted ridge and keep the outline within the portrait's cheeks.
		var offset={"inn":.14,"witness":.09,"vendor":-.091,"trader":-.069,"river":-.033,"healer":.036,"master":.045}[key]
		u=.5+(u-.5)*.83+offset*(.52+.48*pow(cos(a),2.))
	var tx=key if front else "skin"
	var value=lerpf(.79,1.,f)
	var shade=Color(value,value,value)
	if key=="masked" and row[0]<-.017 and co<.4:shade=Color("211e22")
	add(Vector3(x,row[0],z),tx,u,row[4],shade)
func hair():
	# Dark hair drawn into a high knot, asymmetric loose locks and spun bun.
	var rings=[[-.079,.069,.057,.040],[-.042,.087,.083,.034],[.012,.094,.102,.024],[.074,.101,.116,.013],[.113,.087,.099,.021],[.144,.049,.054,.035],[.151,.009,.012,.038]]
	for j in range(rings.size()):
		var r=rings[j]
		for i in range(33):
			var a=TAU*i/32.-PI
			var fore=pow(maxf(.0,cos(a)),.74)
			var p=Vector3(sin(a)*r[1],r[0],r[3]-cos(a)*r[2])
			p.y+=fore*(.15 if j==0 else .119 if j==1 else .072 if j==2 else .014 if j==3 else 0.)
			if j<=2:p.z-=fore*(.097 if j==0 else .050 if j==1 else .014)
			add(p,"hair",.5+.5*sin(a*3.),1.-float(j)/6.,W)
	grid(0,32,rings.size()-1)
	for i in range(22):
		var a=TAU*i/22.
		var f=pow(maxf(0.,cos(a)),.72)
		var x=sin(a)
		var z=-cos(a)
		tube([Vector3(x*.084,-.047+f*.121,z*.089+.012),Vector3(x*.096,.041+f*.053,z*.114+.015),Vector3(x*.084,.104+f*.023,z*.104+.019),Vector3(x*.022,.144,z*.027+.042)],[.003,.014,.015,.012],W,"hair",0.,6)
	store("hair")
	bead(Vector3(.002,.178,.04),Vector3(.059,.051,.057),W,"hair",0.,18)
	for k in range(7):
		var a=k*TAU/7.
		tube([Vector3(sin(a)*.033,.142,cos(a)*.034+.043),Vector3(sin(a)*.057,.176,cos(a)*.053+.046),Vector3(sin(a+.64)*.046,.208,cos(a+.64)*.047+.049),Vector3(.0,.226,.045)],[.013,.012,.010,.009],W,"hair",0.,6)
	for s in [-1.,1.]:
		tube([Vector3(s*.053,.111,-.063),Vector3(s*.086,.072,-.070),Vector3(s*.084,.033,-.078),Vector3(s*.073,-.043,-.074),Vector3(s*.097,-.070,-.082)],[.015,.011,.006,.003,.0005],W,"hair")
		tube([Vector3(s*.085,.076,-.053),Vector3(s*.110,.051,-.054),Vector3(s*.116,.001,-.032),Vector3(s*.105,-.018,-.041)],[.008,.003,.0015,.0005],EBONY)
		for j in range(4):
			tube([Vector3(s*.019,.153,.072),Vector3(s*(.058+.008*j),.164-.011*j,.122),Vector3(s*(.096+.02*j),.137-.025*j,.147+.01*j),Vector3(s*(.111+.014*j),.126-.03*j,.205+.007*j)],[.006,.004,.002,.0006],EBONY)
	xf.origin=Vector3(.0,.0,.043)
	ring(.145,.041,.041,.009,HIDE)
	store("bun")
	for s in [-1.,1.]:
		tube([Vector3(s*.055,.061,.092),Vector3(s*.065,-.12,.13),Vector3(s*.046,-.244,.164),Vector3(s*.062,-.415,.18)],[.065,.045,.034,.006],W,"hair")
	line(Vector3(-.139,.144,.043),Vector3(.132,.144,.043),.006,BRASS,.69)
	bead(Vector3(.135,.144,.043),Vector3(.015,.012,.012),JADE,"",.33)
	store("pins")
	for k in range(7):
		var i=k-3.
		tube([Vector3(.014*i,-.066,-.084),Vector3(.011*i,-.108,-.104),Vector3(.009*i,-.158,-.10),Vector3(.004*i,-.23+.014*sin(k*4.),-.089)],[.009,.014,.009,.001],Color("b9ada0"))
	store("beard")
func hats():
	loft([[.061,.11,.122],[.071,.13,.144],[.116,.101,.119],[.149,.083,.091],[.175,.006,.009]],"link",W,20,0.,0.,.56)
	ring(.07,.134,.145,.008,BRASS,.68)
	loft([[.046,.197,.196],[.054,.183,.188],[.093,.11,.119]],"",Color("62554a"),24,0.,0.,.6)
	for k in range(8):
		var a=k*TAU/8.
		var p=Vector3(sin(a),0,cos(a))
		tube([p*.104+U*.08,p*.10+U*.118,p*.04+U*.166],[.003,.004,.002],BRASS,"",.61)
	store("helm")
	tube([Vector3(0,.156,0),Vector3(0,.208,0),Vector3(.012,.232,.064),Vector3(.024,.188,.127),Vector3(.01,.069,.197)],[.019,.028,.036,.032,.009],W,"red")
	line(U*.168,U*.207,.024,BRASS,.63)
	store("plume")
	loft([[.035,.099,.117],[.059,.109,.118],[.109,.114,.121],[.118,.116,.125],[.141,.105,.119],[.173,.116,.098],[.192,.107,.093],[.196,.001,.001]],"robe",W,20,.018,0.,0.,.012)
	ring(.077,.108,.119,.009,BLACK)
	store("clothcap")
	loft([[.029,.282,.275],[.035,.281,.274],[.054,.247,.237],[.112,.147,.147],[.149,.055,.05],[.163,.016,.016]],"strawhat",W,32,.009)
	ring(.033,.281,.276,.006,HIDE)
	for i in range(18):
		var a=TAU*i/18.
		var p=Vector3(sin(a),0,cos(a))
		tube([U*.033+p*.274,U*.112+p*.147,U*.16+p*.024],[.005,.004,.002],Color("b79262"),"",0.,5)
	for s in [-1.,1.]:
		line(Vector3(s*.103,.099,-.009),Vector3(s*.047,-.112,-.053),.0034,HIDE)
	store("strawhat")
	loft([[-.141,.072,.078,-.018],[-.077,.101,.106,-.013],[-.039,.099,.113,-.006],[-.019,.091,.111,-.009]],"weave",W,18,.02,0.,0.,.004)
	loft([[.029,.099,.117,.003],[.037,.105,.119,.004],[.05,.101,.122,.009],[.069,.106,.117],[.09,.103,.114],[.121,.084,.094],[.14,.009,.009]],"weave",W,20,.026,0.,0.,.009)
	store("mask")
func clothing():
	# The lower neck merges into the trapezius. Its upper half sits inside
	# the sculpted jaw, so a tilted head cannot expose a cut cylinder.
	loft([[-.64,.104,.078],[-.51,.102,.082],[-.395,.077,.071],[-.322,.061,.061,.003],[-.218,.056,.058,.009],[-.086,.052,.056,.011],[.095,.054,.062,.01],[.221,.062,.071,.008],[.393,.068,.067,.012]],"skin",W,16)
	store("neck")
	loft([[-.08,.186,.135],[.026,.169,.128],[.124,.155,.123],[.159,.169,.128],[.203,.171,.125],[.249,.182,.118],[.303,.196,.132],[.384,.209,.144,-.005],[.444,.211,.138],[.492,.227,.131,.005],[.53,.194,.105],[.56,.109,.086],[.565,.055,.071]],"linen",W,30,.033,1.,0.,.009)
	loft([[.493,.124,.098],[.548,.118,.103],[.575,.093,.091],[.589,.087,.085],[.59,.062,.063]],"linen",W,22,.011,1.,.0,-.012)
	store("body")
	# Cross collars fold over each other and tuck under the sash.
	for s in [-1.,1.]:
		tube([Vector3(s*.072,.566,.064),Vector3(s*.098,.577,.006),Vector3(s*.079,.558,-.075),Vector3(s*.078,.502,-.125),Vector3(s*.045,.426,-.148),Vector3(-s*.014,.349,-.151),Vector3(-s*.134,.218,-.098),Vector3(-s*.15,.15,-.03)],[.017,.026,.026,.036,.035,.033,.031,.018],W,"satin",0.,7,.36)
	store("lapel")
	loft([[.063,.175,.137],[.077,.184,.142],[.097,.178,.136],[.122,.185,.136],[.134,.173,.133],[.149,.179,.139],[.158,.17,.127]],"belt",W,28,.013,0.,0.,.013)
	ring(.093,.178,.135,.009,HIDE,0.,-.017)
	ring(.14,.178,.141,.005,Color("a48c70"),0.,.014)
	bead(Vector3(-.086,.086,-.129),Vector3(.042,.032,.027),W,"belt")
	store("sash")
	# Loose split length of the off-white silk belt. Origin is the knot at
	# the waist. It catches a different wind to the heavier scarlet scarf.
	for side in [1.,-1.]:
		var first=verts.size()
		for j in range(17):
			var v=j/16.
			for i in range(7):
				var u=i/6.
				var fray=sin(24.*u)*.022+cos(u*13.)*.018
				var x=v*(-.113+.082*side)+(.071+.007*sin(v*5.))*(2.*u-1.)
				var y=-v*(.428+.061*side)+(u*.018+fray)*pow(v,4)
				var z=(.286+.027*side)*sin(v*1.81)+.009*sin(11.*u+v*2.)+.018*cos(v*9.)
				add(Vector3(x,y,z),"belt",v,u,W*(.84+.14*sin(12.*u+v*2.)))
		grid(first,6,16,false)
	store("streamer")
	# Small leather belt purse with rounded flap and raised clasp.
	xf=Transform3D(Basis(Z,.14)*Basis(U,.91),Vector3(-.194,.03,-.056))
	loft([[-.085,.047,.022],[-.074,.074,.041],[.012,.078,.044],[.044,.076,.037],[.073,.061,.027],[.075,.012,.002]],"bag",W,16)
	loft([[-.007,.066,.039],[.012,.081,.047],[.065,.074,.041],[.076,.068,.036]],"arm",W,16)
	tube([Vector3(-.06,.005,-.029),Vector3(0,-.009,-.046),Vector3(.069,.009,-.031)],[.002,.001,.002],BRASS)
	line(Vector3(0,.059,-.041),Vector3(0,-.043,-.048),.008,HIDE)
	bead(Vector3(0,-.011,-.052),Vector3(.011,.013,.005),BRASS,"",.68)
	store("bag")
	for k in range(3):
		var y=.486+k*.038
		loft([[y,.122,.125],[y+.014,.173,.147],[y+.033,.184-k*.01,.15],[y+.047,.17-k*.01,.14],[y+.065,.113,.123]],"red",W,32,.019,0.,0.,-.018 if k%2 else .014)
		tube([Vector3(.132,.59-k*.027,-.085),Vector3(.046,.558-k*.027,-.155),Vector3(-.068,.518-k*.018,-.14),Vector3(-.17,.51-k*.007,-.037)],[.021,.027,.028,.017],W,"red",0.,9)
	bead(Vector3(-.104,.539,.118),Vector3(.078,.072,.068),W,"red",0.,11)
	store("scarf")
	# Three sewn panels rotate separately, allowing knees and wind to push
	# the lower garment during high kicks and flight.
	for key in ["skirt","rear","tabard"]:
		var n=28
		var jmax=12
		var breadth=1.82 if key=="rear" else 1.45 if key=="skirt" else .36
		var mid=PI if key=="rear" else .84 if key=="skirt" else .0
		for j in range(jmax+1):
			var v=1.-float(j)/jmax
			for i in range(n+1):
				var u=float(i)/n
				var a=mid+(u*2.-1.)*breadth
				var flare=pow(v,1.21)
				var ripple=sin(u*31.+v*1.76)+.47*sin(u*53.-v*.51)
				var wr=.009*ripple*(1.+.95*v)
				var width=.185+.144*flare+wr+sin(v*PI)*.021
				var depth=.144+.099*flare+wr
				var tip=.049*sin(4.*u)+.021*cos(u*8.)+.011*sin(131.*u)
				var len=.54 if key=="rear" else .432 if key=="skirt" else .615
				var p=Vector3(width*sin(a),.099-v*len+pow(v,3.)*tip,-depth*cos(a))
				if key=="rear":p.z+=.123*flare
				if key=="tabard":p.z-=.021
				add(p,"linen" if key!="tabard" else "satin",u,v,W*(.87+ripple*.105),1. if key!="tabard" else .0)
		grid(0,n,jmax,false)
		store(key)
	# Studded cuirass with overlapping lamellae and arched shoulder guards.
	loft([[.11,.188,.143],[.205,.194,.143],[.287,.205,.147],[.348,.221,.159],[.455,.225,.15],[.505,.224,.125],[.549,.114,.104]],"metal",W,24,.006,0.,0.0,.003)
	for y in [.175,.268,.36,.453]:
		ring(y,.188+.04*(y-.175)/.28,.153,.005,HIDE,.31)
	store("armour")
	for i in range(3):
		var y=.04-i*.054
		loft([[y-.085,.133,.155],[y-.067,.131,.159],[y-.016,.118,.139],[y+.028,.091,.097],[y+.05,.025,.038]],"link",W,14,.0,.0,.31)
		ring(y-.076,.129,.154,.008,BRASS,.51)
	store("pauldron")
func limbs():
	# Bone envelopes span y=-0.5 to y=0.5 with enough overlap to hide joints.
	loft([[-.69,.025,.027],[-.60,.077,.072],[-.505,.097,.094],[-.347,.097,.084],[-.223,.104,.09],[-.01,.104,.094],[.15,.108,.091],[.33,.107,.099],[.477,.096,.093],[.59,.075,.082],[.69,.033,.051],[.72,.005,.005]],"linen",W,18,.052,1.,0.,.028)
	store("sleeve")
	loft([[-.56,.048,.045],[-.48,.073,.065],[-.36,.081,.079],[-.2,.082,.076],[.24,.066,.065],[.425,.054,.052],[.51,.044,.047]],"skin",W,12)
	store("forearm")
	loft([[-.607,.085,.079],[-.573,.101,.1],[-.48,.108,.102],[-.4,.095,.09],[-.31,.105,.1],[-.262,.093,.086],[-.199,.099,.089],[-.155,.088,.076]],"linen",W,18,.037,1.,0.,.032)
	store("cuff")
	loft([[-.084,.084,.078],[-.036,.081,.076],[.16,.071,.069],[.38,.061,.06],[.444,.058,.057],[.462,.052,.055]],"arm",W,16,.008,0.,.03)
	for k in range(5):
		var r=.086-k*.0063
		ring(-.052+k*.114,r,r-.003,.0064,HIDE,0.,.068 if k%2 else -.051)
		bead(Vector3(r,-.044+k*.116,.002),Vector3(.0045,.014,.006),BRASS,"",.52,6)
	store("vamb")
	loft([[-.607,.039,.064],[-.53,.114,.116],[-.38,.117,.127],[-.1,.123,.112],[.115,.124,.115],[.22,.133,.109],[.35,.12,.124],[.425,.126,.118],[.521,.096,.093],[.58,.079,.078],[.62,.012,.013]],"linen",W,20,.047,1.,0.,.022)
	store("thigh")
	loft([[-.64,.054,.064],[-.53,.084,.084],[-.457,.098,.096],[-.334,.101,.099],[-.22,.094,.082],[-.15,.093,.085],[.081,.071,.071],[.43,.061,.06],[.55,.052,.053]],"linen",W,18,.046,1.,0.,.034)
	store("calf")
	loft([[-.242,.101,.101],[-.224,.098,.093],[-.122,.095,.096],[.049,.087,.079],[.138,.076,.074],[.265,.063,.069],[.334,.067,.069],[.406,.072,.071],[.546,.064,.066]],"bind",W,14,.016)
	for k in range(6):
		var r=.104-.008*minf(k,4.)
		ring(-.19+k*.121,r,r*.963,.0068,HIDE,.0,-.066 if k%2 else .058)
	store("shin")
	loft([[-.088,.068,.139,-.057],[-.08,.071,.147,-.058],[-.064,.072,.15,-.057],[-.06,.065,.14,-.057]],"",Color("a0886c"),16)
	loft([[-.066,.072,.145,-.054],[-.043,.074,.142,-.056],[-.022,.072,.131,-.053],[.004,.069,.098,-.024],[.051,.067,.074],[.092,.064,.065],[.098,.018,.035]],"shoe",W,18,.013)
	xf.origin=Vector3(0,-.055,-.058)
	ring(0,.071,.147,.004,BLACK)
	store("boot")
	# Open hand has five tapered digits. The fist wraps around the weapon.
	for held in [true,false]:
		bead(Vector3(.0,.018,0.),Vector3(.052,.061,.035),W,"skin")
		for i in range(4):
			var x=(i-1.5)*.021
			var h=[.12,.149,.16,.143][i]
			if held:tube([Vector3(x,.031,-.004),Vector3(x,.066,-.006),Vector3(x,.071,.023),Vector3(x,.054,.04),Vector3(x,.026,.035)],[.012,.014,.013,.012,.008],W,"skin")
			else:tube([Vector3(x,.055,-.003),Vector3(x*1.14,h*.67,-.004),Vector3(x*1.36,h*.87,.002),Vector3(x*1.55,h,.008)],[.013,.011,.010,.006],W,"skin")
		tube([Vector3(-.035,.003,.006),Vector3(-.054,.041,.017),Vector3(-.069,.068,.027) if not held else Vector3(-.027,.064,.047),Vector3(-.077,.078,.036) if not held else Vector3(-.012,.059,.044)],[.022,.019,.015,.009],W,"skin")
		store("grip" if held else "hand")
func arms():
	# The weapons' longitudinal axis is Y. The tip position agrees with the
	# 1.191 metre attack sweep. Two bevels and a blue inset meet at the spine.
	for dao in [false,true]:
		var length=1.191
		var n=15
		for j in range(n+1):
			var t=float(j)/n
			var y=lerpf(.086,length,t)
			var w=(.033-.015*t) if not dao else (.031+.017*t)
			if j==n:w=.0004
			if j==n-1:w*=.69
			var bend=(.158*t*t*t-.023*t) if dao else 0.
			for k in range(9):
				var xx=[-1.,-.71,0.,.71,1.,.71,0.,-.71,-1.][k]
				var z=[0.,-.65,-1.,-.65,0.,.65,1.,.65,0.][k]
				var v=(xx+1.)*.5
				add(Vector3(bend+w*xx,y,z*w*.228),"blade" if not dao else "",t,v,W if absf(xx)==1. or not dao else Color("8092a5"),.0,.55)
		grid(0,8,n)
		if not dao:
			for s in [-1.,1.]:
				line(Vector3(.030*s,.101,.0),Vector3(.018*s,1.102,.0),.0036,SILVER,.75)
				tube([Vector3(.017*s,.136,0.),Vector3(.041*s,.141,.0),Vector3(.068*s,.097,.0),Vector3(.098*s,.090,.0),Vector3(.099*s,.116,.0),Vector3(.085*s,.122,.0)],[.011,.012,.015,.011,.009,.006],BRASS,"",.64)
			for pos in [.163,.208,.251]:
				bead(Vector3(0,pos,-.008),Vector3(.01,.012,.005),EDGE,"",.54,6)
				bead(Vector3(0,pos,.008),Vector3(.01,.012,.005),EDGE,"",.54,6)
		line(U*-.145,U*.10,.022,BLACK)
		loft([[-.154,.026,.026],[.089,.026,.026]],"wrap",W,12)
		for k in range(10):ring(-.129+k*.022,.026,.026,.003,EBONY,0.,.007)
		bead(U*-.15,Vector3(.034,.025,.034),BRASS,"",.61)
		bead(U*.093,Vector3(.088 if not dao else .072,.019,.042),BRASS,"",.58)
		if not dao:
			bead(U*.103,Vector3(.051,.043,.036),BRASS,"",.66)
			bead(U*.103,Vector3(.028,.029,.041),JADE,"",.29,6)
			tube([U*-.13,Vector3(.018,-.197,.015),Vector3(.112,-.26,.029)],[.004,.004,.006],BLUE)
		store("dao" if dao else "jian")
	# Diagonal scabbard and visible back hilt, attached to the thorax.
	var a=Vector3(-.27,-.127,.197)
	var b=Vector3(.219,.56,.17)
	var dir=(b-a).normalized()
	var right=dir.cross(Z).normalized()
	var f=Basis(right,dir,right.cross(dir))
	tube([a,b],[.036,.045],W,"scabbard",.27,14,.68)
	for t in [.034,.275,.805,.976]:
		var p=a.lerp(b,t)
		tube([p-dir*.018,p+dir*.018],[.043,.044],BRASS,"",.68,12,.76)
		if t>.18 and t<.86:
			tube([p-dir*.012,p+dir*.012],[.044,.045],HIDE,"",.11,12,.8)
			bead(p+Z*.03,Vector3(.007,.007,.006),EDGE,"",.56,6)
	tube([a-dir*.021,a+dir*.042],[.012,.043],BRASS,"",.55,12,.8)
	line(a+dir*.045+right*.031+Z*.012,b+right*.04+Z*.012,.0028,BRASS,.67)
	xf=Transform3D(f,b)
	loft([[.0,.047,.037],[.055,.04,.031],[.058,.079,.047],[.076,.082,.046],[.091,.032,.026]],"",BRASS,16,0.,0.,.63)
	loft([[.09,.023,.023],[.281,.021,.021]],"wrap",W,15)
	for j in range(8):ring(.102+j*.023,.023,.023,.0029,BLACK,0.,.007)
	bead(U*.281,Vector3(.031,.023,.031),BRASS,"",.71)
	store("back")
	for i in range(9):
		var theta=i*TAU/9.
		var off=Vector3(sin(theta),0,cos(theta))
		tube([O,-U*.052,-U*.084+off*.007,-U*.183+off*.016,-U*(.212+.009*sin(i*7.))+off*.022],[.0026,.0028,.005,.005,.002],RED,"",0.,5)
	bead(U*-.061,Vector3(.015,.021,.015),RED)
	ring(-.078,.008,.008,.003,BRASS,.56)
	store("silk")
	# A forged boss, concentric cane and a hammered rim on the shield.
	var r=.431
	loft([[-.069,r*.98,r*.98],[-.041,r,r],[.0,r,r],[.058,.3,.3],[.086,.09,.09],[.086,.002,.002]],"strawhat",W,34)
	for j in range(8):
		var radius=.095+.045*j
		ring(.089-.082*pow(radius/r,2.),radius,radius,.007,HIDE,.0)
	ring(.004,r,r,.018,BRASS,.58)
	bead(U*.085,Vector3(.108,.063,.108),BRASS,"",.72)
	for j in range(12):
		var v=Vector3(cos(j*TAU/12.),.0,sin(j*TAU/12.))
		line(v*.12+U*.092,v*.41+U*.021,.006,HIDE)
		bead(v*.4+U*.036,Vector3(.014,.009,.014),EDGE,"",.44,6)
	store("shield")
	loft([[-.73,.013,.013],[-.717,.031,.031],[-.69,.023,.023],[1.544,.021,.021],[1.596,.03,.03],[1.615,.017,.017]],"",Color("76452d"),11)
	loft([[1.59,.025,.019],[1.65,.046,.015],[1.72,.052,.019],[1.86,.034,.014],[2.08,.001,.001]],"",SILVER,8,0.,.0,.73)
	for y in [-.71,.13,1.55,1.588]:ring(y,.025,.025,.006,BRASS,.65)
	for s in [-1.,1.]:tube([U*1.56,U*1.49+X*.04*s,U*1.32+X*.059*s],[.019,.034,.002],RED)
	store("spear")
	# Recurved horn bow, leather bindings, raised horn nocks. The live
	# string and arrow are stretched between these points by the pose.
	loft([[-.131,.021,.023],[.131,.021,.023]],"wrap",W,12)
	for s in [-1.,1.]:
		var p=[Vector3(0,.093*s,0),Vector3(0,.195*s,-.017),Vector3(0,.31*s,-.001),Vector3(0,.431*s,.035),Vector3(0,.53*s,.107),Vector3(0,.596*s,.187),Vector3(0,.678*s,.243),Vector3(0,.718*s,.217)]
		tube(p,[.018,.022,.026,.026,.019,.017,.015,.011],Color("6a3820"),"",0.,9,.74)
		tube([p[4],p[5],p[6],p[7]],[.021,.018,.017,.012],BLACK,"",0.,8,.8)
		for index in [2,4,6]:
			var limb=p[index].direction_to(p[index+1])
			tube([p[index]-limb*.016,p[index]+limb*.016],[.029 if index==2 else .023,.029 if index==2 else .023],BRASS,"",.61,9,.86)
		for index in range(3):
			ring((.09+.013*index)*s,.023,.025,.003,BRASS,.51)
	store("bow")
	loft([[.0,.008,.008],[.86,.009,.009]],"",Color("75533a"),7)
	loft([[.813,.008,.008],[.83,.024,.008],[.91,.0005,.0005]],"",SILVER,7,.0,.0,.6)
	loft([[.009,.023,.005],[.096,.021,.005],[.145,.009,.006]],"",Color("d9b996"),8)
	store("arrow")
func accessories():
	# X-shaped harness on both sides of the torso.
	for s in [-1.,1.]:
		for f in [-1.,1.]:
			tube([Vector3(-s*.151,.147,f*.081),Vector3(-s*.113,.198,f*.116),Vector3(0,.32,f*.151),Vector3(s*.111,.455,f*.134),Vector3(s*.164,.525,f*.072),Vector3(s*.154,.54,.0)],[.025,.025,.022,.022,.022,.022],W,"arm",0.,8,.255)
	for f in [-1.,1.]:
		var p=Vector3(.0,.316,f*.162)
		for i in range(4):
			line(p+.037*(X*cos(i*PI/2.)+U*sin(i*PI/2.)),p+.037*(X*cos((i+1)*PI/2.)+U*sin((i+1)*PI/2.)),.0045,BRASS,.58)
	store("harness")
func crowd():
	# One inexpensive shape for a moving figure beyond the near-detail ring.
	for guard in [false,true]:
		loft([[.16,.245,.21],[.754,.192,.14],[.949,.173,.14],[1.29,.225,.138],[1.378,.16,.111],[1.412,.077,.068]],"linen",W,12,.027,1.)
		for s in [-1.,1.]:
			tube([Vector3(.176*s,1.313,.0),Vector3(.257*s,1.142,.01),Vector3(.313*s,.941,-.11)],[.105,.095,.072],W,"linen",0.,7)
		store("far_army" if guard else "far_robe")
		loft([[1.425,.059,.09],[1.515,.088,.095],[1.658,.091,.101]],"",SKIN,8)
		loft([[1.587,.109,.105],[1.67,.093,.102],[1.72,.048,.051],[1.766,.024,.029]],"",BLACK,9)
		if guard:
			loft([[1.58,.214,.221],[1.61,.211,.199],[1.725,.046,.052]],"",Color("423d37"),9,.0,.0,.32)
		for side in [-1.,1.]:
			tube([Vector3(.111*side,.226,.0),Vector3(.114*side,.086,.0),Vector3(.122*side,.061,-.132)],[.071,.068,.052],EBONY,"",0.,6)
		loft([[.919,.188,.145],[1.008,.186,.148]],"",Color("584339"),10)
		store("far_guard" if guard else "far_head")
