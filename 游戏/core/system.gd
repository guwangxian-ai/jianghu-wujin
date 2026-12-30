extends RefCounted
## Shared access to one simulation. The root Node owns each system. No static mutable data.
var g
var p:Dictionary
var s:Dictionary
var n:Dictionary
var land
const UP=Vector3.UP
const STEP=1.0/60.0
const GRAVITY=20.
func _init(game):
	g=game
	p=g.p
	s=g.s
	n=g.n
	land=g.land
func at(x,north,h=0.):
	return Vector3(x,h,-north)
func flat(v:Vector3)->Vector3:
	return Vector3(v.x,0,v.z)
func dist(a:Vector3,b:Vector3)->float:
	return Vector2(a.x-b.x,a.z-b.z).length()
func yaw_dir(yaw:float)->Vector3:
	return Vector3(sin(yaw),0,-cos(yaw))
func info(message:String,length=3.25,style=0):
	g.notify(message,length,style)
func fx(type:String,pos:Vector3,dir=Vector3.UP):
	g.effects.append([type,pos,dir])
func sound(type:String,pos=Vector3.INF):
	g.sounds.append([type,pos])
func log_it(type:String,detail=""):
	g.record(type,str(detail))
func face(a,b):
	var d=flat(b-a.pos)
	if d.length_squared()>.001:a.face=d.normalized()
func close_to(v,r=2.3):
	return p.pos.distance_squared_to(v)<=r*r
func clear_to(v,h=1.08,other=.9):
	return land.clear(p.pos+UP*h,v+UP*other)
func spend(v,reason):
	if s.cash<v:
		info("身上还差 %d 文。去钓台收鱼或码头帮工。" % (v-s.cash))
		return false
	g.pay(-v,reason)
	return true
func ready_person(a):
	return a.active and a.down<=0. and a.hp>0.

