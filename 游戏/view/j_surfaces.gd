extends RefCounted
## Use real-world dimensions on instanced geometry so close-up walls and long streets
## share a texel scale. The raw scans are also usable from an unimported zip pack.
static func image(path:String)->Image:
	var im=Image.new()
	var err=im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/"+path+".png"))
	if err!=OK:
		push_error("不能读取材质 "+path)
		im=Image.create(16,16,false,Image.FORMAT_RGBA8)
		im.fill(Color.WHITE)
	return im

static func texture(im:Image,quarter=-1,trim=0):
	if quarter>=0:
		var w=im.get_width()>>1
		var h=im.get_height()>>1
		im=im.get_region(Rect2i((quarter%2)*w+trim,(quarter>>1)*h+trim,w-2*trim,h-2*trim))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

const SURFACE="""shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wet=0.0;
uniform float snow=0.0;
uniform float day=1.0;
uniform int mode=0;
uniform float size=2.0;
varying vec3 wp;
varying vec3 wn;
varying vec2 tc;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	vec3 sc=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 localpos=VERTEX*sc;
	vec3 a=abs(NORMAL);
	tc=(a.y>0.65?localpos.xz:(a.x>.65?localpos.zy:localpos.xy));
	if(mode==2&&a.y<0.65&&sc.y>max(sc.x,sc.z))tc=tc.yx;
	if(mode==0||mode==1||mode>=4)tc=abs(wn.y)>.65?wp.xz:(abs(wn.x)>.65?wp.zy:wp.xy);
	tc/=size;
}
float grid(float v,float thick){return 1.-smoothstep(thick,thick+min(.2,fwidth(v)*.65),abs(fract(v+.5)-.5));}
void fragment(){
	vec3 tint=pow(max(COLOR.rgb,vec3(0.01)),vec3(2.2));
	vec3 col=texture(tex,tc).rgb;
	float relief=dot(col,vec3(.3,.58,.12));
	float r=.76;
	float rain=wet;
	if(mode==0){
		col*=.87+tint*.21;
		col*=mix(.48,1.,smoothstep(.0,1.15,wp.y+relief*.2));
	} else if(mode==1){col*=.75+tint*.49;r=.81;}
	else if(mode==2||mode==3){
		col=col*vec3(.88,.82,.78)*(.47+1.82*tint);
		r=.62;
	} else if(mode==8){
		vec2 q=UV;
		float rim=min(min(q.x,q.y),min(1.-q.x,1.-q.y));
		float bars=max(grid(q.x*6.,.052),grid(q.y*3.,.032));
		bars=max(bars,1.-smoothstep(.04,.047,rim));
		bars=max(bars,(grid(q.y*12.,.095))*(1.-step(.20,min(q.y,1.-q.y))));
		vec3 light=mix(vec3(.92,.39,.085),vec3(.52,.34,.17),day)*(.7+.3*q.y);
		col=mix(light,vec3(.088,.032,.014),bars);
		EMISSION=light*(1.-bars)*(1.52-1.24*day);
		rain=0.;
	} else {
		r=.48;
		float puddles=smoothstep(.02,.38,texture(tex,tc*.144).g);
		rain=mix(.18+wet*.68,.42+wet*.55,puddles);
		if(mode==4){
			col*=.9+tint*.44;
		} else {
			r=.84;
			rain=wet*.45;
			col*=tint;
		}
	}
	float cover=snow*smoothstep(.6,.98,wn.y);
	float shade=clamp(1.-rain*.32,.5,1.);
	ALBEDO=mix(col*shade,vec3(.79,.85,.92)*(0.85+relief*.27),cover);
	ROUGHNESS=mix(max(.12,r-rain*.36),.78,cover);
	SPECULAR=.36+.21*rain;
	METALLIC=.05+.12*rain;
	// A bounded surface gradient avoids shimmering seams at grazing angles.
	if(mode!=8 && length(VERTEX)<40.){
		vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
		vec3 a=cross(dy,NORMAL),b=cross(NORMAL,dx);
		float den=dot(dx,a);
		vec3 n=sign(den)*(dFdx(relief)*a+dFdy(relief)*b)/max(abs(den),0.000001);
		NORMAL=normalize(NORMAL-clamp(n,-vec3(18.),vec3(18.))*(mode==4?.016:.007)*(1.-smoothstep(12.,40.,length(VERTEX))));
	}
}"""
static func install(lib):
	var shader=Shader.new()
	shader.code=SURFACE
	var walls=image("stonewood")
	var floor_img=image("ground")
	var types=["lime","masonry","timber","plank","cobble","grass","clay","karst","lattice"]
	var scales=[2.4,2.1,1.6,1.62,2.7,3.8,5.3,6.5,1.]
	var mats=[]
	for i in range(types.size()):
		var m=ShaderMaterial.new()
		m.shader=shader
		m.set_shader_parameter("mode",i)
		m.set_shader_parameter("size",scales[i])
		if i<8:m.set_shader_parameter("tex",texture(walls if i<4 else floor_img,i%4,2))
		else:m.set_shader_parameter("tex",mats[2].get_shader_parameter("tex"))
		var mesh=BoxMesh.new()
		mesh.size=Vector3.ONE
		mesh.material=m
		lib[types[i]]=mesh
		mats.append(m)
	lib["j_mats"]=mats
	lib["sky_panorama"]=texture(image("sky"))
static func weather(lib,wet,snow,day):
	var stamp=Vector3(snappedf(wet,.03),snow,snappedf(day,.03))
	if lib.get("j_weather",Vector3.INF)==stamp:return
	lib.j_weather=stamp
	for mat in lib.j_mats:
		mat.set_shader_parameter("wet",wet)
		mat.set_shader_parameter("snow",snow)
		mat.set_shader_parameter("day",day)
