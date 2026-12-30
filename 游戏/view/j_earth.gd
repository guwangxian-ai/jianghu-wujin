extends RefCounted
const Surface=preload("res://view/j_surfaces.gd")
const Region=preload("res://world/j_region.gd")
const WATER="""shader_type spatial;
render_mode cull_disabled;
uniform float sim_time=0.;
uniform float storm=0.;
uniform float day=1.;
uniform sampler2D atmosphere : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 world;
float hash(vec2 p){return fract(sin(dot(p,vec2(32.71,14.231)))*48663.13);}
float ripple(vec2 p){
	vec2 i=floor(p), f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y+=.038*sin(world.x*1.34+world.z*.74+sim_time*1.4)+.026*cos(world.z*1.71+sim_time*1.32);
}
void fragment(){
	vec2 p=world.xz;
	float t=sim_time*.86;
	float a=ripple(p*vec2(1.2,3.2)+vec2(t*.76,t*.36))-.5;
	float b=ripple(p*vec2(5.,2.)+vec2(-t*.65,t*.82))-.5;
	float c=ripple(p*vec2(9.,12.)+vec2(t,-t))-.5;
	vec3 up=normalize(vec3(a+.34*c,4.5-1.6*storm,b+.4*c));
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
	vec3 r=reflect(-eye,up);
	float f=pow(1.-clamp(dot(up,eye),.0,1.),3.);
	float h=max(0.,r.y);
	vec2 uv=vec2(fract(atan(r.z,r.x)*.15915494+.697),.932-asin(min(h,1.))*.73);
	vec3 sky=textureLod(atmosphere,uv,2.).rgb;
	float glint=pow(max(0.,dot(r,normalize(vec3(.88,.21,-.43)))),165.);
	vec3 base=mix(vec3(.015,.052,.056),vec3(.081,.153,.146),ripple(p*.53+a))*(.5+day*.5);
	vec3 tint=mix(vec3(.24,.35,.54),vec3(1.),day);
	NORMAL=normalize(mat3(VIEW_MATRIX)*up);
	ALBEDO=base*(.55+a*.19);
	EMISSION=tint*(sky*(.058+.31*f)*(1.-storm*.67)*(.24+day*.84)+vec3(1.,.66,.28)*glint*(day*1.5)*(1.-storm));
	ROUGHNESS=.21;
	SPECULAR=.28;
	METALLIC=.31;
}"""
const LEAF="""shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D atlas:source_color,filter_linear_mipmap,repeat_disable;
uniform float wet=0.;
uniform float snow=0.;
uniform float day=1.;
varying float pale;
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float wind=sin(1.38*TIME+w.x*.61+w.z*.44)+.49*sin(2.01*TIME+w.z*.96);
	VERTEX.x+=.036*wind*UV.y;
	pale=.5+.5*sin(w.x*.6+w.z*.7+w.y*.84);
}
void fragment(){
	vec4 tex=texture(atlas,UV);
	ALPHA=tex.a*smoothstep(.95,2.64,length(VERTEX));
	ALPHA_SCISSOR_THRESHOLD=.39;
	ALBEDO=mix(tex.rgb*COLOR.rgb*(.89+pale*.32)*(1.-wet*.23),vec3(.83,.9,.97),snow*.68);
	ROUGHNESS=.88-wet*.21;
	SPECULAR=.08;
	EMISSION=ALBEDO*(.045+.093*day);
	NORMAL=normalize(NORMAL*.28+mat3(VIEW_MATRIX)*vec3(0.,1.,0.));
}"""
static func shader(code):
	var mat=ShaderMaterial.new()
	var program=Shader.new()
	program.code=code
	mat.shader=program
	return mat
static func add_mesh(parent,mesh):
	var inst=MeshInstance3D.new()
	inst.mesh=mesh
	parent.add_child(inst)
	return inst
static func build(t):
	var lib=t.library
	t.water=Node3D.new()
	t.add_child(t.water)
	t.water_material=shader(WATER)
	t.water_material.set_shader_parameter("atmosphere",lib.sky_panorama)
	var xs=range(-328,481,4)
	var ns=range(-284,445,4)
	for a in t.plan.RECTS:
		var plane=PlaneMesh.new()
		plane.size=a.size+Vector2(.06,.06)
		plane.subdivide_width=ceili(a.size.x*.67)
		plane.subdivide_depth=ceili(a.size.y*.67)
		plane.material=t.water_material
		var w=add_mesh(t.water,plane)
		w.position=Vector3(a.get_center().x,0.,-a.get_center().y)
		w.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		xs.append_array([int(a.position.x),int(a.end.x)])
		ns.append_array([int(a.position.y),int(a.end.y)])
	for i in [-214,-92,26,150,269]:xs.append_array([i-3,i+3])
	for j in [-115,40,126,225]:ns.append_array([j-3,j+3])
	xs.append_array([-61,215])
	ns.append_array([-60,185])
	landscape(t,coords(xs),coords(ns))
	var mat=shader(LEAF)
	mat.set_shader_parameter("atlas",Surface.texture(Surface.image("leaves")))
	lib.j_mats.append(mat)
	for key in ["j_crown","j_peach","j_pine","j_willow","j_reed","j_meadow","j_tea"]:
		lib[key]=canopy(mat,key)
	banks(t)
	# Granite ribs above the ford soften the silhouette of the climbable terraces.
	var crag=SphereMesh.new()
	crag.radius=.5
	crag.height=1.
	crag.radial_segments=11
	crag.rings=6
	crag.material=lib.karst.material
	lib["j_crag"]=crag
	for i in 17:
		var x=81.75+fmod(i*3.83,10.7)
		var ht=9.6+3.8*absf(sin(i*4.77))
		t.ball(Vector3(x,ht*.44,-135.24),Vector3(2.83,ht*1.10,1.79),Color("aaa994"),Basis(Vector3.BACK,cos(i)*.073),"j_crag")
		if i%3==0:t.append("j_tea",Vector3(x,ht*.92,-134.73),Vector3(1.95,1.61,1.14),Color("a0b974"))
	ranges(t)
static func coords(input):
	var d={}
	for x in input:d[x]=true
	var keys=d.keys()
	keys.sort()
	return keys
static func landscape(t,xs,ns):
	var mesh=ArrayMesh.new()
	var verts=PackedVector3Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	var tris=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
	var stride=xs.size()
	for j in ns.size():
		var n=float(ns[j])
		for i in stride:
			var x=float(xs[i])
			var alt=Region.relief(x,n)
			verts.push_back(Vector3(x,alt,-n))
			normals.push_back(Vector3(Region.relief(x-.5,n)-Region.relief(x+.5,n),1.,Region.relief(x,n+.5)-Region.relief(x,n-.5)).normalized())
			var shade=.959+.025*sin(x*.21+n*.31)+.014*cos(x*.41-n*.09)
			colors.push_back(Color(shade,shade,shade,1.))
			if not i or not j:continue
			var mx=.5*(x+xs[i-1])
			var mn=.5*(n+ns[j-1])
			if t.plan.is_river(Vector3(mx,0,-mn)):continue
			var kind=0
			var city=mx> -61. and mx<215. and mn> -60. and mn<185.
			var road=abs(mn-40.)<3. or abs(mn-126.)<3. or abs(mn-225.)<3. or abs(mx-26.)<3. or abs(mx-150.)<3.
			road=road or (abs(mx+92.)<3. or abs(mx-269.)<3. or abs(mn+115.)<3. or (abs(mx+214.)<3. and mn<100.))
			if city and (mn<100. or (mx>80. and mx<164. and mn>132.) or abs(mx-60.)<16.):kind=1
			elif road:kind=2
			var v=j*stride+i
			tris[kind].append_array(PackedInt32Array([v-stride-1,v-1,v-stride,v-stride,v-1,v]))
	for k in 3:
		var ar=[]
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX]=verts
		ar[Mesh.ARRAY_NORMAL]=normals
		ar[Mesh.ARRAY_COLOR]=colors
		ar[Mesh.ARRAY_INDEX]=tris[k]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
		mesh.surface_set_material(k,t.library[["grass","cobble","clay"][k]].material)
	add_mesh(t,mesh).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
static func canopy(mat,key):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	var rng=RandomNumberGenerator.new()
	rng.seed=72
	var count={"j_crown":36,"j_peach":32,"j_pine":32,"j_willow":38,"j_reed":12,"j_meadow":11,"j_tea":18}[key]
	for i in count:
		var a=i*2.4
		var axis=Vector3(sin(a),0,cos(a))
		var side=axis.cross(Vector3.UP)
		var amount=float(i)/count
		var c=axis*(1.57*sqrt(amount))+Vector3.UP*(5.66-1.95*amount+rng.randf_range(-.4,.39))
		var w=2.07
		var h=1.98
		var tilt=rng.randf_range(-.66,1.19)
		var q=3 if key=="j_peach" else 0
		if key=="j_pine":
			q=1
			c=axis*(.17+1.27*amount)+Vector3.UP*(7.-4.1*amount)
			w=1.07+1.35*amount
			h=1.23+1.08*amount
			tilt=-.74+rng.randf_range(-.48,.49)
		elif key=="j_willow" and i>12:
			q=2
			c=axis*(1.8+.36*sin(a*2.))+Vector3.UP*(3.41+rng.randf_range(-.52,.51))
			w=1.86
			h=3.85
			tilt=-.23
		elif key in ["j_reed","j_meadow","j_tea"]:
			q=0 if key=="j_tea" else 1
			h=rng.randf_range(.34,.82)
			w=rng.randf_range(.42,.92)
			c=axis*(amount*.61)+Vector3.UP*h*.29
			tilt=.39
			if key=="j_tea":c.y+=.38
		var right=side*w*.5
		var top=(Vector3.UP*cos(tilt)+axis*sin(tilt))*h*.5
		var base=Vector2(q%2,q>>1)*.5
		for uv in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
			st.set_uv(base+uv*.496+Vector2(.002,.002))
			st.set_normal((Vector3.UP+.45*axis).normalized())
			st.add_vertex(c+right*(uv.x*2.-1.)+top*(1.-uv.y*2.))
	return st.commit()
static func interior(x,n):
	for a in [[-214,53],[269,63],[-87,-97],[8,260],[271,-101]]:
		if absf(x-a[0])<7. and absf(n-a[1])<5.:return true
	return false
static func banks(t):
	var rand=RandomNumberGenerator.new()
	rand.seed=23355
	for a in t.plan.RECTS:
		for side in [-1.,1.]:
			for axis in 2:
				var across=Vector2(side,0) if axis==0 else Vector2(0,side)
				var length=a.size.y if axis==0 else a.size.x
				for i in int(length):
					var p=a.get_center()+across*a.size*.5+Vector2(abs(across.y),abs(across.x))*(i-length*.5+.5)
					if t.plan.is_river(Vector3(p.x+across.x*.2,0.,-p.y-across.y*.2)):continue
					var d=Vector3(across.x,0,-across.y)
					var pt=Vector3(p.x,-.71,-p.y)
					var basis=Basis(Vector3.UP,0. if axis==0 else PI*.5)
					var built=(p.y>=-73. and p.y<203.)
					t.cube(pt+d*.178,Vector3(.42,1.4,1.005),Color("c8c5b9"),basis,"masonry" if built else "karst")
					if built:
						t.cube(pt+d*.154+Vector3.UP*.68,Vector3(.51,.085,.992),Color("c3c1bd"),basis,"masonry")
						if axis==0 and i%14==4 and p.y<130. and (p.y<8. or p.y>54. or i==88):
							t.origin(pt+d*1.75+Vector3.UP*.71,i*.63,.93)
							tree(t,"j_willow")
							t.reset()
					elif rand.randf()<.53 and t.plan.ground(pt,1.)[1]=="water":
						t.append("j_reed",pt+Vector3.UP*.21-d*.22,Vector3(.65,2.47,.65),Color("d4c586"),basis)
	for x in range(-252,-145,4):
		for n in range(-3,87,2):
			if (n>14 and n<74 and x< -187) or abs(n-40)<5:continue
			if interior(x,n):continue
			t.append("j_tea",Vector3(x,Region.relief(x,n),-n),Vector3(1.91,1.52,2.6),Color("b0db70"))
	for k in 5800:
		var x=rand.randf_range(-283.,435.)
		var n=rand.randf_range(-239.,399.)
		if x> -61 and x<215 and n> -60 and n<185:continue
		if abs(n-40)<4 or abs(n-126)<4 or abs(n-225)<4 or abs(x-150)<4 or abs(x-26)<4:continue
		var v=Vector3(x,Region.relief(x,n),-n)
		if not t.plan.is_river(v) and not interior(x,n) and t.plan.ground(v,v.y+14.)[0]<=v.y+.1:
			t.append("j_meadow",v,Vector3(1.37,.87,1.37),Color("b2bd84"),Basis(Vector3.UP,x))
	for k in 530:
		# Scrub around the far bank and in the deep pass.
		var north=k<205
		var x=rand.randf_range(95.,206.) if north else rand.randf_range(90.,280.)
		var n=rand.randf_range(310.,439.) if north else rand.randf_range(-236.,-100.)
		if north and (absf(x-150.)<7. or absf(n-358.)<4.):continue
		if not north and (absf(n+115.)<4.5 or x<201. and n> -214.):continue
		var v=Vector3(x,Region.relief(x,n),-n)
		if t.plan.is_river(v) or t.plan.ground(v,v.y+14.)[0]>v.y+.2:continue
		t.origin(v,k*2.4,rand.randf_range(.68,2.1))
		tree(t,"j_pine" if north or k%3 else "j_crown")
		t.reset()
	# Reeds and rocky outcrops break up the low edge of the lake.
	for ar in Region.LAKE:
		for side in [-1.,1.]:
			for i in int(ar.size.y):
				var x=ar.get_center().x+side*ar.size.x*.5
				var n=ar.position.y+i
				t.ball(Vector3(x+side*1.1,-.22,-n),Vector3(rand.randf_range(2.7,5.),rand.randf_range(.68,1.45),2.44),Color("777264"),Basis(Vector3.UP,i),"low")
const HILLS="""shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D geology:source_color,filter_linear_mipmap,repeat_enable;
uniform float wet=0.;
uniform float snow=0.;
uniform float day=1.;
varying vec3 pos;
void vertex(){
	pos=VERTEX;
}
void fragment(){
	vec2 q=vec2(pos.x*.59+pos.z*.73,pos.y+.29*pos.x-.17*pos.z);
	vec3 rock=texture(geology,q*.023).rgb;
	float tree=texture(geology,q*.072).g;
	float wash=texture(geology,q*.006).r;
	float high=smoothstep(48.,168.,pos.y);
	vec3 shade=mix(vec3(.025,.064,.048),vec3(.094,.115,.161),high);
	vec3 forest=shade*(.6+tree*1.5+wash*2.)+rock*.15;
	forest+=vec3(.09,.074,.061)*smoothstep(48.,78.,pos.y)*wash;
	forest=mix(forest,vec3(.53,.61,.72),snow*smoothstep(30.,130.,pos.y+tree*43.));
	ALBEDO=forest*(.21+day*.79)*(1.-wet*.27);
}"""
static func ranges(t):
	# Continuous erosion bands around the basin. Each ridge has its own profile.
	var terrain=FastNoiseLite.new()
	terrain.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	terrain.frequency=.0057
	terrain.seed=827
	terrain.fractal_octaves=5
	var ridge=shader(HILLS)
	ridge.set_shader_parameter("geology",t.library.karst.material.get_shader_parameter("tex"))
	t.library.j_mats.append(ridge)
	for layer in 3:
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(ridge)
		var sections=[]
		for i in 826:
			var a=TAU*i/826.
			var right=Vector2(cos(a),sin(a))
			var points=[]
			for j in 10:
				var radius=(.865+layer*.18+j*.025+sin(a*7.+layer)*.018)
				var unit=right*radius
				unit=unit/pow(pow(absf(right.x),5.)+pow(absf(right.y),5.),.2)
				var x=74.+unit.x*527.
				var z=-80.+unit.y*468.
				var v=terrain.get_noise_2d(x,z)
				var k=terrain.get_noise_2d(x*2.3,z*2.3)
				var raw=(v*.35+.54+k*.13+terrain.get_noise_2d(x*7.,z*7.)*.055)*(.48+layer*.31)
				var base=sin(clampf(j*.215,0.,1.6))
				var h=-18.+(146.*raw+18.+terrain.get_noise_2d(x*17.,z*17.)*4.)*base
				points.append(Vector3(x,h,z))
			sections.append(points)
		for i in 826:
			var v=sections[i]
			var w=sections[(i+1)%826]
			for j in 9:
				st.set_color(Color("475d57").lerp(Color("9ca9a1"),.077*j))
				for pt in [v[j],w[j],v[j+1],v[j+1],w[j],w[j+1]]:st.add_vertex(pt)
		st.generate_normals()
		add_mesh(t,st.commit()).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
static func tree(t,key):
	var pine=key=="j_pine"
	var color=Color("665246")
	var h=6.76 if pine else 4.18
	t.beam(Vector3(0,-.16,0),Vector3(.21,h*.62,-.06),.42,color,"trunk")
	t.beam(Vector3(.21,h*.58,-.06),Vector3(-.06,h,.06),.28,color,"trunk")
	for i in (6 if pine else 5):
		var v=Vector3(sin(i*2.4),0.,cos(i*2.4))
		var start=Vector3(.157,h*(.46+.081*i),0.)
		t.beam(start,start+v*(1.19-i*.088)+Vector3.UP*(.51 if pine else 1.34),.154-i*.014,color,"trunk")
	var tint=Color("7e9d76") if pine else Color("bad59c")
	if key=="j_peach":tint=Color("ffecf3")
	t.append(key,Vector3.ZERO,Vector3.ONE,tint)
static func prop(t,type,a):
	match type:
		"tree":tree(t,"j_peach" if fposmod(a[1].x*3.73+a[1].z,5.)<1.17 else "j_crown")
		"pine":tree(t,"j_pine")
		"bamboo":
			for i in 3:
				var off=Vector3(.32*sin(i*2.4),0,.3*cos(i*2.4))
				t.beam(off,off*2.+Vector3.UP*(5.+i*.7),.109,Color("64753d"))
			t.append("j_pine",Vector3.UP*1.3,Vector3(.54,.83,.62),Color("699353"))
		"waterfall":
			if not t.library.has("j_stream"):
				var vane=QuadMesh.new()
				vane.material=shader("""shader_type spatial;
render_mode cull_disabled;
void fragment(){
	vec2 st=UV*vec2(102.,17.);
	float line=.5+.5*sin(st.x+sin(st.y-TIME*9.))*.6+.18*sin(st.x*4.+st.y-TIME*13.);
	float foam=smoothstep(.81,1.,UV.y+line*.08);
	ALBEDO=mix(vec3(.23,.49,.54),vec3(.83,.94,.99),line+foam);
	ROUGHNESS=.18;
	ALPHA=.51+line*.38+foam*.5;
}""")
				t.library.j_stream=vane
			for i in 5:
				t.append("j_stream",Vector3(-.12-i*.13,6.8,0),Vector3(5.7-i*.71,14.55,1),Color.WHITE,Basis(Vector3.UP,-PI*.5))
			for i in 15:t.ball(Vector3(-.6+.24*sin(i*2),-.35,i*.4-2.7),Vector3(1.7,.37,.94),Color("dddfe7"))
