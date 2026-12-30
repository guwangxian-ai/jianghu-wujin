extends Control
const W=1600.
const H=900.
const BLACK=Color("121922")
const NIGHT=Color("16212c")
const BLUE=Color("203341")
const DEEP=Color("101b24")
const GOLD=Color("e8be74")
const CREAM=Color("ffe2a3")
const PALE=Color("f5eee0")
const MUTE=Color("b7c4c9")
const FOG=Color("8696a0")
const RED=Color("ee4d41")
const JADE=Color("62decf")
const SEA=Color("407678")
const OFF=Color("7e8b90")
const INK=Color("121b23")
const LINE=Color("50606b")
const PAPER=Color("e9dfca")
const TRANSPARENT=Color(0.,0.,0.,0.)
const ALERT=Color("ff8172")
func V(x,y):return Vector2(x,y)
func R(x,y,w,h):return Rect2(x,y,w,h)
var app
var g
var stage
var guide
var font
var brush
var display
var buttons=[]
var cursor=Vector2(-1,-1)
var origin=Vector2.ZERO
var show_hud=true
var scale_ui=1.
var sz=1.
var hits=[]
var fill_cache={}
var widths={}
var color_cache={}
var labels={}
var grains=[]
func build(host,body,emphasis):
	app=host
	g=app.game
	stage=app.view
	guide=app.guide
	font=body
	brush=emphasis
	display=emphasis
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var rng=RandomNumberGenerator.new()
	rng.seed=12649
	for i in range(150):grains.append([rng.randf()*W,rng.randf()*H,rng.randf_range(.6,1.6),rng.randf()*PI])
func alpha(tint:Color,a:float):return Color(tint,a)
func width(t,fs,style=false):
	var f=brush if style else font
	return f.get_string_size(str(t),HORIZONTAL_ALIGNMENT_LEFT,-1,int(fs)).x
func txt(t,x,y,fs=22,col=PALE,align=0,style=false,shade=0,limit=-1.):
	var f=brush if style else font
	var value=str(t)
	var left=x
	if align!=0:
		var length=f.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,int(fs)).x
		left-=length*(.5 if align==1 else 1.)
	var pt=V(round(left),round(y))
	if shade>0:
		draw_string_outline(f,pt,value,HORIZONTAL_ALIGNMENT_LEFT,limit,int(fs),shade,alpha(BLACK,.89))
	draw_string(f,pt,value,HORIZONTAL_ALIGNMENT_LEFT,limit,int(fs),col)
func fit_text(t,x,y,fs,col,maxw,align=0,style=false,shade=0):
	# Multi-character keyboard bindings can be much wider than the defaults.
	var n=int(fs)
	while n>13 and width(t,n,style)>maxw:n-=1
	txt(t,x,y,n,col,align,style,shade,maxw)
func wrapped(t,x,y,fs,col,maxw,spacing=1.58,style=false):
	var line=""
	var offset=0
	var text=str(t)
	for ch in text:
		if ch=="\n" or (width(line+ch,fs,style)>maxw and line!="" and not (ch in ["。","，","！","、","？","）","」"])):
			txt(line,x,y+offset,fs,col,0,style)
			line=""
			offset+=int(fs*spacing)
		if ch!="\n":line+=ch
	if line!="":txt(line,x,y+offset,fs,col,0,style)
	return y+offset
func rect(x,y,w,h,c):
	if w>.0 and h>.0:draw_rect(R(x,y,w,h),c)
func border(x,y,w,h,c,line=1.):
	draw_rect(R(x,y,w,h),c,false,line,true)
func stroke(a,b,c=GOLD,line=1.):draw_line(a,b,c,line,true)
func poly(points,c):draw_colored_polygon(PackedVector2Array(points),c)
func circle(pt,r,c,outline=0.):
	if outline>0:draw_arc(pt,r,0.,TAU,48,c,outline,true)
	else:draw_circle(pt,r,c,true,-1.,true)
func diamond(pos,w,fill,edge=TRANSPARENT,line=1.5):
	var pts=PackedVector2Array([pos+V(0,-w),pos+V(w,0),pos+V(0,w),pos+V(-w,0)])
	if fill.a>.01:draw_colored_polygon(pts,fill)
	if edge.a>.01:
		pts.append(pts[0])
		draw_polyline(pts,edge,line,true)
func panel(x,y,w,h,bg=Color("15222eef"),edge=Color("bdab8444"),k=10.):
	var pts=PackedVector2Array([V(x+k,y),V(x+w,y),V(x+w,y+h-k),V(x+w-k,y+h),V(x,y+h),V(x,y+k)])
	draw_colored_polygon(pts,bg)
	if edge.a>.0:
		pts.append(pts[0])
		draw_polyline(pts,edge,1.25,true)
func slab(x,y,w,h,c):
	poly([V(x+7,y),V(x+w-7,y),V(x+w,y+h*.5),V(x+w-7,y+h),V(x+7,y+h),V(x,y+h*.5)],c)
func keycap(key,x,y,fs=16,highlight=false):
	var t=app.keyname(key) if key in app.keys.bindings else str(key)
	var ww=maxf(fs+9,width(t,fs)+15)
	panel(x,y-fs*.85,ww,fs+10,alpha(BLACK,.86),GOLD if highlight else alpha(MUTE,.68),4.)
	txt(t,x+ww*.5,y+3,fs,CREAM if highlight else PALE,1)
	return ww
func seal(x,y,text):
	var h=17+text.length()*22
	rect(x,y,32,h,Color("b23e31"))
	border(x+3,y+3,26,h-6,Color("f2b588"),1.1)
	for i in range(text.length()):txt(text[i],x+16,y+26+i*22,19,Color("fee7bb"),1,true)
func rule(x,y,w):
	stroke(V(x+5,y),V(x+w-5,y),alpha(GOLD,.45))
	diamond(V(x,y),3.5,GOLD)
	diamond(V(x+w,y),3.5,GOLD)
func item(id,area,active=true):
	var idx=buttons.size()
	if active:buttons.append([id,area])
	return active and ((app.keyboard and idx==app.selection) or (not app.keyboard and area.has_point(cursor)))
func button(id,label,x,y,w,h=54,accent=false,hint="",enabled=true):
	var focused=item(id,R(x,y,w,h),enabled)
	var fill=Color("344757") if focused else (Color("c89d59") if accent else Color("263949"))
	var edge=CREAM if focused else (GOLD if accent else Color("475766"))
	var main_col=CREAM if focused else (DEEP if accent else PALE)
	if not enabled:main_col=OFF;fill=Color("1b2833")
	panel(x,y,w,h,fill,edge,6.)
	if focused:diamond(V(x+14,y+h*.5),4.,GOLD)
	txt(label,x+27,y+h*.5+7,21*sz,main_col)
	if hint!="":txt(hint,x+w-20,y+h*.5+6,16,main_col if accent else MUTE,2)
func header(title,section,desc=""):
	txt(section,88,79,17,GOLD)
	txt(title,85,145,53,PALE,0,true)
	if desc!="":txt(desc,389,139,20,MUTE)
	rule(88,172,1420)
	button("back","返回",1352,72,160,57,false,"Esc")
func dim(opacity=.92):
	draw_rect(Rect2(-origin,V(W,H)+origin*2.),alpha(DEEP,opacity))
func page_bg():
	dim(.983)
	for a in grains:circle(V(a[0],a[1]),a[2],alpha(PALE,.036))
	for j in range(3):
		var outline=PackedVector2Array()
		for i in range(42):
			var xx=i*40
			outline.append(V(xx,881.-39*j-57.*sin(xx*.0085+j*.47)-33.*cos(xx*.019+1.6*j)))
		outline.append(V(1660,1060))
		outline.append(V(0,1060))
		draw_colored_polygon(outline,alpha(Color("385064"),.061))
func tip_bar(label):
	txt(label,89,851,18,MUTE)
	txt("江湖无禁   /   "+g.BUILD,1507,851,17,alpha(MUTE,.71),2)
func tag(x,y,label,tint=GOLD):
	var w=width(label,16)+24
	panel(x,y,w,30,alpha(tint,.085),alpha(tint,.46),5.)
	txt(label,x+w*.5,y+21,16,tint,1)
	return w
