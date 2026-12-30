extends ShaderMaterial
var last=Vector3.INF
func _init():
	var program=Shader.new()
	program.code="""shader_type sky;
uniform sampler2D panorama : source_color,filter_linear_mipmap,repeat_enable;
uniform float daylight=1.;
uniform float veil=.0;
uniform float drift=0.;
float spot(vec2 v){return fract(sin(dot(v,vec2(31.2,64.2)))*23747.47);}
void sky(){
	vec3 d=EYEDIR;
	float h=clamp(d.y,-.09,1.);
	float a=atan(d.z,d.x)*.15915494;
	float u=fract(a+.697+drift);
	float v=clamp(.929-asin(h)*.84,.024,.999);
	vec3 cloud=texture(panorama,vec2(u,v)).rgb;
	cloud=mix(cloud,texture(panorama,vec2(1.-u,v)).rgb,.5*(1.-smoothstep(0.,.068,min(u,1.-u))));
	float lum=dot(cloud,vec3(.31,.60,.09));
	vec3 moon=normalize(vec3(.88,.162,-.43));
	float dist=distance(d,moon);
	vec3 night=vec3(.072,.132,.263)*(.38+lum*.87);
	vec3 sun=cloud*vec3(1.19,1.09,1.02);
	sun=mix(sun,vec3(.49,.69,1.)*(lum+.15),smoothstep(.35,.85,h)*.67);
	vec3 col=mix(night,sun,daylight);
	col=mix(col,mix(vec3(.08,.12,.22),vec3(.51,.57,.65),daylight)*(.32+lum),veil*.9);
	vec2 cell=vec2(a*6.283,asin(h))*64.;
	float star=smoothstep(.962,.995,spot(floor(cell)))*(1.-smoothstep(.04,.096,length(fract(cell)-.5)))*smoothstep(.04,.32,h)*(1.-daylight);
	float halo=.19*exp(-7.*dist)+.51*exp(-19.*dist);
	col+=mix(vec3(.72,.82,1.),vec3(1.,.77,.43),daylight)*((1.-smoothstep(.018,.021,dist))*2.8+halo+star)*(1.-veil*.92);
	COLOR=mix(col,mix(vec3(.029,.046,.086),vec3(.165,.31,.54),daylight),smoothstep(.71,.99,h));
}"""
	shader=program
func apply(dusk,cover,time):
	var snap=Vector3(snappedf(dusk,.02),snappedf(cover,.02),snappedf(time,1.2))
	if last==snap:return
	last=snap
	set_shader_parameter("daylight",dusk)
	set_shader_parameter("veil",cover)
	set_shader_parameter("drift",.019*sin(snap.z*.014))
