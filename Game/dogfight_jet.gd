extends RefCounted
# Shared, deliberately simplified flight envelope. Distances are in metres.
const MOVES=["手动","急转弯","桶滚","英麦曼","破 S","剪刀机动"]
const STALL=115.
var pos:Vector3
var previous:Vector3
var yaw=0.
var pitch=0.
var bank=0.
var speed=250.
var turn=0.
var load_g=1.
var move=0
var side=1.
var progress=0.
var phase=0
var arc=0.
var hp=5
var missiles=4
var rounds=320
var flares=12
var flare_time=0.
var gun_wait=0.
var cooldown=0.
var lock_time=0.
var armed=true
var release=0.

func _init(start:Vector3,heading:float):
 pos=start
 previous=start
 yaw=heading

func readout():
 var copy=get_script().new(pos,yaw)
 for field in ["speed","pitch","bank","load_g","move","progress","hp","missiles","rounds",
   "flares","flare_time","cooldown","lock_time","armed","release"]:
  copy.set(field,get(field))
 return copy

func basis():
 return Basis.from_euler(Vector3(pitch,-yaw,bank))

func forward():
 return -basis().z

func velocity():
 return forward()*speed

func energy():
 return clampf((speed*speed+19.62*pos.y)/(360.*360.+19.62*3600.),0.,1.)

func max_rate():
 return minf(.56,85./speed)*smoothstep(72.,172.,speed)

func begin(id,direction,clearance):
 if move:return "先取消当前机动"
 if speed<(205. if id==3 else 150.):return "速度不足 · 按 Shift 加力"
 if id in [3,4] and absf(pitch)>.45:return "请先改平机头"
 if id==3 and pos.y+2.3*speed/max_rate()>8350.:return "高度过高 · 无法回旋"
 if id==4 and clearance<2.8*speed/max_rate()+350.:return "高度不足 · 禁止破 S"
 move=id
 side=direction
 arc=0.
 phase=0
 progress=0.
 return ""

func cancel():
 # Convert an inverted half-loop to an equivalent heading without teleporting.
 if absf(pitch)>PI*.5:
  pitch=signf(pitch)*PI-pitch
  yaw+=PI
  bank=wrapf(bank+PI,-PI,PI)
 move=0
 progress=0.

func step(dt,steer,nose,rudder,throttle,brake,clearance):
 previous=pos
 var rate=max_rate()
 var old_pitch=pitch
 var dy=0.
 var dp=0.
 var roll_target=-steer*1.32
 var roll_speed=3.6
 var manual=move==0
 if move and (speed<STALL or (pitch<-.16 and clearance<260.)):
  cancel()
  manual=true
  nose=1. if clearance<260. else -.65
 if manual:
  # A small pitch input holds a climb, neutral controls gently level out.
  dp=clampf(nose*1.16-pitch,-rate,rate)
  if speed<STALL:dp=minf(dp,-.32*smoothstep(0.,40.,STALL-speed))
  if pos.y>8000.:dp=minf(dp,-.3)
  dy=rate*clampf(-sin(bank)*1.04+rudder*.36,-1.,1.)
 elif move==1 or move==5:
  var direction=side*(-1. if phase%2 else 1.)
  roll_target=-direction*1.38
  dy=-sin(bank)*rate
  dp=clampf(-pitch,-.08,.08)
  var target=PI if move==1 else 1.08
  arc+=dy*dt*direction
  var legs=1 if move==1 else 4
  progress=(phase+maxf(0.,arc)/target)/legs
  if arc>=target:
   phase+=1
   arc=0.
   if phase>=legs:move=0
 elif move==2:
  # Rotate the lift vector through a full turn, bending the flight path with it.
  var omega=minf(2.45,rate*6.4)
  arc=minf(TAU,arc+omega*dt)
  roll_target=-side*arc
  dp=cos(arc)*rate*.84
  dy=side*sin(arc)*rate*.84
  progress=arc/TAU
  if arc>=TAU:move=0
 else:
  var up=move==3
  roll_target=0. if up else PI*side
  if phase==0:
   if absf(bank-roll_target)<.04:phase=1
  elif phase==1:
   dp=clampf(((PI if up else -PI)-pitch)/maxf(dt,.0001),-rate,rate)
   progress=absf(pitch)/PI*.85
  else:
   roll_target=0.
   progress=1.-.15*absf(bank)/PI
   if absf(bank)<.04:move=0
 var demand=Vector2(dy*cos(pitch),dp)
 var scale_factor=minf(1.,maxf(rate,.32 if speed<STALL else 0.)/maxf(.0001,demand.length()))
 turn=dy*scale_factor
 yaw+=turn*dt
 pitch+=dp*scale_factor*dt
 bank=move_toward(bank,roll_target,roll_speed*dt)
 if move in [3,4] and phase==1 and absf(pitch)>=PI-.0001:
  yaw+=PI
  pitch=0.
  bank=side*PI if move==3 else 0.
  phase=2
 elif manual:
  # No instant attitude change on taking over from a vertical manoeuvre.
  pitch=clampf(pitch,-PI*.5,PI*.5)
 if move==0:bank=wrapf(bank,-PI,PI)
 var acceleration=demand.length()*scale_factor*speed
 load_g=sqrt(1.+pow(acceleration/9.81,2))
 var drag=11.+.00018*speed*speed+.205*(load_g*load_g-1.)
 var power=throttle*40.+maxf(0.,throttle-1.)*36.
 speed=clampf(speed+(power-drag-9.81*sin(old_pitch)-(42. if brake else 0.))*dt,74.,485.)
 pos+=velocity()*dt
 pos.y=minf(8500.,pos.y)
 flare_time=maxf(0.,flare_time-dt)
 gun_wait=maxf(0.,gun_wait-dt)
 cooldown=maxf(0.,cooldown-dt)
