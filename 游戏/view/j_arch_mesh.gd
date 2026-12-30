extends RefCounted
## Instanced Jiangnan roof, hip roof and hanging silk lantern. All dimensions are
## relative to the same eave, ridge and span used by the traversal collision.
var pts=PackedVector3Array()
var normals=PackedVector3Array()
var uvs=PackedVector2Array()
var kinds=PackedVector2Array()
var indices=PackedInt32Array()

static func install(bank):
	if bank.has("j_gable"):return
	var mat=ShaderMaterial.new()
	var shader=Shader.new()
	shader.code="""shader_type spatial;
uniform float wet = 0.0;
uniform float snow = 0.0;
varying float kind;
varying float depth;
void vertex(){
	kind=UV2.x;
	depth=length(MODEL_MATRIX[2].xyz);
}
float grit(vec2 p){
	vec3 s=fract(p.xyx*vec3(0.111,0.109,0.117));
	s+=dot(s,s.yzx+31.43);
	return fract((s.x+s.y)*s.z);
}
void fragment(){
	vec3 base=pow(COLOR.rgb,vec3(1.945));
	float glaze=wet;
	if(kind<0.5){
		vec2 p=vec2(UV.x,UV.y*max(depth,1.5)*1.9);
		float wrap=cos(6.283185*p.x);
		p.y+=.012*sin(p.x*19.)+.055*floor(p.x+.5);
		float cy=fract(p.y);
		float tile=grit(vec2(floor(p.x+.5),floor(p.y)));
		float fade=1.-smoothstep(.22,1.1,max(fwidth(p.x),fwidth(p.y)));
		float joint=1.-smoothstep(.00,.085,cy);
		float grain=grit(floor(p*48.))-.5;
		float lip=smoothstep(.87,.99,cy);
		float wear=grit(vec2(floor(p.x*3.),floor(p.y*7.)));
		float roll=smoothstep(-.5,.94,wrap);
		float dirt=mix(1.,(.7+tile*.42+grain*.13+wear*.07)
		    *(.87+roll*.29)*(1.-.55*joint+.27*lip),fade);
		base=base*dirt;
		base+=vec3(.028,.030,.009)*smoothstep(.76,1.,tile)*(1.-roll)*fade;
		base=mix(base,vec3(.83,.88,.93)*(.89+.12*dirt),snow*clamp(.84-wrap*.16,0.,1.));
		vec3 dx=dFdx(VERTEX);
		vec3 dy=dFdy(VERTEX);
		vec3 across=dx*dFdy(p.y)-dy*dFdx(p.y);
		across/=max(length(across),.000001);
		NORMAL=normalize(NORMAL+across*(.22*sin(6.283185*p.x))*fade);
	}else if(kind<1.5){
		base*=.62+grit(floor(UV*vec2(22.,9.)))*.3;
		base=mix(base,vec3(.8,.83,.88),.24*snow);
	}else if(kind<2.5){
		float r=length(UV);
		float flower=cos(atan(UV.y,UV.x+.0001)*8.)*.5+.5;
		base*=.45+.67*smoothstep(.2,.87,flower)*smoothstep(.09,.4,r)
			+.55*smoothstep(.76,.91,r)+.55*(1.-smoothstep(.0,.16,r));
	}else if(kind<3.5){
		base=vec3(.48,.416,.343)*(.8+.13*grit(floor(UV*vec2(66.,14.))));
		glaze=0.;
	}else if(kind<4.5){
		base=vec3(.123,.059,.027)*(.7+.36*grit(floor(UV*vec2(57.,12.))));
		glaze=0.;
	}else{
		base=vec3(.35,.19,.044);
	}
	ALBEDO=base;
	ROUGHNESS=.67-.44*glaze;
	SPECULAR=.3+.29*glaze;
	METALLIC=.035+glaze*.135;
}"""
	mat.shader=shader
	bank.j_tile_material=mat
	for shape in [["j_gable",32,false],["j_eaves",17,false],["j_hip",14,true],["j_outer",18,false]]:
		var m=new()
		m.roof_faces(shape[1],shape[2],shape[0]=="j_outer")
		bank[shape[0]]=m.mesh(mat)
	var lamp_shader=Shader.new()
	lamp_shader.code="""shader_type spatial;
uniform float day=1.;
void fragment(){
	float h=UV.y;
	float ridge=pow(abs(cos(UV.x*50.265)),14.);
	float edge=smoothstep(.11,.48,abs(h-.5));
	float rune=1.-smoothstep(.011,.019,abs(abs(h-.5)-.30));
	rune+=1.-smoothstep(.009,.016,abs(abs(h-.5)-.352));
	float silk=.94+.06*sin(h*126.);
	float strength=UV2.x;
	vec3 c=pow(COLOR.rgb,vec3(2.2));
	c=mix(c,vec3(1.,.139,.005),.39*(1.-edge));
	c=mix(c,vec3(.53,.15,.012),rune)*(.96-edge*.41);
	ALBEDO=mix(vec3(.104,.039,.012),c*(1.-ridge*.22)*silk,strength);
	ROUGHNESS=.84;
	EMISSION=c*(1.11-.86*day)*(1.-ridge*.37)*strength*(1.-edge*.75);
}"""
	var lampmat=ShaderMaterial.new()
	lampmat.shader=lamp_shader
	var lantern=new()
	lantern.paper_lamp()
	bank.j_lamp=lantern.mesh(lampmat)
	bank.j_lamp_material=lampmat
	install_screens(bank)

static func install_screens(bank):
	# Paper screens with a continuous fret band and interlocked corner details.
	# Vary a few shutters per bay so that the street lights come on unevenly.
	var shader=Shader.new()
	shader.code="""shader_type spatial;
uniform float day=1.;
varying vec2 panels;
varying float glow;
void vertex(){
	vec2 span=vec2(max(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz)),length(MODEL_MATRIX[1].xyz));
	// BoxMesh uses a 3 by 2 texture atlas. Use each panel's own face so
	// the carved border continues around all four edges of each window.
	UV=vec2(abs(NORMAL.x)>.5?VERTEX.z:VERTEX.x,VERTEX.y)+vec2(.5);
	panels=max(vec2(2.),round(span*vec2(2.7,3.25)));
	glow=COLOR.r;
}
float strip(float u,float w){
	float a=max(.001,min(.37,fwidth(u)*.52));
	return 1.-smoothstep(w-a,w+a,abs(u));
}
float edge(float u){
	return abs(fract(u+.5)-.5);
}
void fragment(){
	vec2 grid=UV*panels;
	vec2 p=min(UV,1.-UV)*panels;
	float outer=min(p.x,p.y);
	float fid=strip(outer,.165);
	fid=max(fid,strip(outer-.254,.037));
	float sash=max(strip(edge(grid.x),.044),strip(edge(grid.y),.039));
	float fret=max(strip(edge(grid.x*2.),.053),strip(edge(grid.y*2.),.053));
	float shape=abs(edge(grid.x))+abs(edge(grid.y));
	fret=max(fret,strip(shape-.48,.046));
	float rim=max(sash,max(fid,fret*(1.-step(1.,outer))));
	float shadow=smoothstep(.0,.54,min(outer,min(edge(grid.x),edge(grid.y))));
	float g=fract(52.982*fract(dot(floor(UV*vec2(373.,254.)),vec2(.06711,.00584))));
	float grain=.94+g*.09;
	float grad=smoothstep(.32,.85,UV.y);
	float light=(.63+.25*glow)*grain*(.62+.27*grad+.2*shadow);
	vec3 paper=mix(vec3(.91,.32,.053),vec3(.45,.284,.135),day)*light;
	vec3 wood=vec3(.081,.024,.011)*grain*(1.+.175*sin(UV.x*131.));
	ALBEDO=mix(paper,wood,rim);
	EMISSION=paper*(1.-rim)*(.075+1.19*(1.-day))*glow;
	ROUGHNESS=.8;
}"""
	var mat=ShaderMaterial.new()
	mat.shader=shader
	var m=BoxMesh.new()
	m.size=Vector3.ONE
	m.material=mat
	bank.j_paper=m
	bank.j_paper_material=mat

func mesh(material):
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pts
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uvs
	arrays[Mesh.ARRAY_TEX_UV2]=kinds
	arrays[Mesh.ARRAY_INDEX]=indices
	var result=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	result.surface_set_material(0,material)
	return result

func point(p,n,uv,id):
	pts.append(p)
	normals.append(n)
	uvs.append(uv)
	kinds.append(Vector2(id,0.))

func face(a:int,b:int,c:int,d:int,n:Vector3):
	if (pts[c]-pts[a]).cross(pts[b]-pts[a]).dot(n)>=0.:
		indices.append_array(PackedInt32Array([a,b,c,a,c,d]))
	else:
		indices.append_array(PackedInt32Array([a,c,b,a,d,c]))

func quad(a,b,c,d,side,id):
	var n=(c-a).cross(b-a).normalized()
	if n.length_squared()<.01:n=side
	elif n.dot(side)<0.:n=-n
	var start=pts.size()
	point(a,n,Vector2.ZERO,id)
	point(b,n,Vector2.RIGHT,id)
	point(c,n,Vector2.ONE,id)
	point(d,n,Vector2.DOWN,id)
	face(start,start+1,start+2,start+3,n)

# Main field is just below the walkable plane. Only outermost tips curl above it.
func vertex(x:float,t:float,hip,roll=0.)->Vector3:
	var e=pow(abs(x*2.),6.)
	if hip:roll*=.224+.776*smoothstep(0.,.51,t)
	if hip and t<0.:
		var radial=.465+.535*t
		return Vector3(x*radial,1.-t*.209+(.065*e+roll)*radial/.465,radial*.5)
	var h=1.-t-.29*t*(1.-t)+e*(.065+.25*t*t)+roll
	return Vector3(x*(.465+.535*t if hip else 1.),h,t*.5 if not hip else .2325+.2675*t)

func edge_beam(a,b,offset,drop):
	var down=Vector3.DOWN*drop
	quad(a-offset,b-offset,b+offset,a+offset,Vector3.UP,1.)
	for sign0 in [-1.,1.]:
		var v=offset*sign0
		quad(a+v,b+v,b+v+down,a+v+down,v.normalized(),1.)
	quad(a-offset+down,b-offset+down,b+offset+down,a+offset+down,Vector3.DOWN,4.)
	quad(b-offset,b+offset,b+offset+down,b-offset+down,(b-a).normalized(),1.)

func roof_faces(cols:int,hip:bool,outer:bool):
	var sections=4 if outer else 7
	var n=cols*(2 if outer else 4)
	var first=-3 if hip else 0
	for side in range(4 if hip else 2):
		var rot=Basis(Vector3.UP,side*PI*(.5 if hip else 1.))
		for row in range(first,sections+1):
			var v=float(row)/sections if row>=0 else row*.272
			for i in range(n+1):
				var u=float(i)/n
				var unit=u*cols
				var h=.026*cos(unit*TAU)
				var p=vertex(u-.5,v,hip,h)
				var tx=vertex(u-.499,v,hip,.026*cos((unit+.001*cols)*TAU))-vertex(u-.501,v,hip,.026*cos((unit-.001*cols)*TAU))
				var tz=vertex(u-.5,v+.001,hip,h)-p
				var norm=rot*tz.cross(tx).normalized()
				point(rot*p,norm,Vector2(unit,v),0.)
				if row>first and i>0:
					var k=pts.size()-1
					face(k-n-2,k-n-1,k,k-1,Vector3.UP)
		for s in [-1.,1.]:
			var v0=rot*vertex(s*.5,0.,hip,.08)
			if hip and s>0.:
				edge_beam(Vector3.UP*1.234,v0,rot*Vector3(.015,0.,-.015),.185)
			for j in range(sections):
				var u=(j+1.)/sections
				var v1=rot*vertex(s*.5,u,hip,.08+.055*pow(u,5.))
				var half=rot*Vector3((.02 if hip else .009),0.,-.019*s if hip else 0.)
				edge_beam(v0,v1,half,.21)
				if not hip:
					var m=rot*Vector3(.035*s,0,0)
					var a=v0-m-Vector3.UP*.13
					var b=v1-m-Vector3.UP*.13
					a.y-=.22*pow((u-1./sections),5.)
					b.y-=.22*pow(u,5.)
					quad(a,b,Vector3(b.x,-.145,b.z),Vector3(a.x,-.145,a.z),rot*Vector3.RIGHT*s,3.)
				v0=v1
			edge_beam(v0,v0+rot*Vector3(.014*s,.124,.012),rot*Vector3(.013,0,0),.124)
		# Underside and eave board. Cast shadows from both sides of the tile bed.
		for i in range(10):
			var x=i*.1-.5
			var a=rot*vertex(x,1.,hip,-.016)
			var b=rot*vertex(x+.1,1.,hip,-.016)
			var c=rot*vertex(x+.1,0.,hip,-.19)
			var d=rot*vertex(x,0.,hip,-.19)
			quad(a,b,b-Vector3.UP*.18,a-Vector3.UP*.18,rot*Vector3.BACK,4.)
			quad(a-Vector3.UP*.18,b-Vector3.UP*.18,c,d,Vector3.DOWN,4.)
		if outer:continue
		# Each semicylindrical tile ends in its own circular moulded rosette.
		var axis=rot*Vector3.BACK
		for j in range(1,cols):
			var mid=rot*vertex(float(j)/cols-.5,1.,hip,-.039)+axis*.003
			var center=pts.size()
			point(mid,axis,Vector2.ZERO,2.)
			for k in range(11):
				var uv=Vector2.from_angle(k*TAU*.1)
				var p=mid+rot*Vector3(uv.x*.35/cols,uv.y*.084,0.)
				point(p,axis,uv,2.)
				if k>0:indices.append_array(PackedInt32Array([center,center+k+1,center+k]))
	if hip:
		quad(Vector3(-.021,1.178,-.021),Vector3(.021,1.178,-.021),Vector3(.021,1.178,.021),Vector3(-.021,1.178,.021),Vector3.UP,5.)
		quad(Vector3(-.233,.817,-.233),Vector3(.233,.817,-.233),Vector3(.233,.817,.233),Vector3(-.233,.817,.233),Vector3.DOWN,4.)
	else:
		var p=Vector3(-.523,1.285,0.)
		for i in range(1,17):
			var x=i/16.-.5
			var next=Vector3(x,1.13+.066*pow(x*2.,6.),0.)
			if i==16:next=Vector3(.523,1.285,0.)
			edge_beam(p,next,Vector3.BACK*.019,.21)
			p=next

func paper_lamp():
	var levels=[[-.904,.032],[-.556,.059],[-.55,.026],[-.455,.026],[-.451,.283],[-.391,.283],[-.334,.37],[-.22,.459],[0.,.5],[.22,.459],[.334,.37],[.393,.263],[.46,.263],[.463,.018],[.84,.018]]
	for j in range(levels.size()-1):
		var p=levels[j]
		var next=levels[j+1]
		var silk=1. if j in [0,1,5,6,7,8,9,10] else 0.
		var start=pts.size()
		for i in range(17):
			var axis=Vector3(cos(i*TAU/16.),0.,sin(i*TAU/16.))
			var n=(axis*(next[0]-p[0])+Vector3.UP*(p[1]-next[1])).normalized()
			for v in [p,next]:
				point(axis*v[1]+Vector3.UP*v[0],n,Vector2(i/16.,v[0]+.5),silk)
			var k=pts.size()-1
			if k>start+1:face(k-3,k-2,k,k-1,n)
