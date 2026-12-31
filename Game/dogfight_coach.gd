extends RefCounted
# Store the active lesson with each recorded HUD. Only success retires a lesson.
var learned={}
var current=""
var since=0.
var hint=""
var recent_input=0.
var previous_pad=false

func assist(d,dt,stick):
 var p=d.player
 var v=d.foe.pos-p.pos
 if stick.length()>.11:recent_input=1.3
 else:recent_input=maxf(0.,recent_input-dt)
 if not d.assist or d.level==2 or p.move or recent_input<=0. or d.clearance(p)<350. or p.speed<135.:return stick
 var local=Basis(Vector3.UP,p.yaw)*v.normalized()
 if local.z>-.42 or v.length()<160.:return stick
 var aim=Vector2(atan2(local.x,-local.z),asin(clampf(local.y,-1.,1.))-p.pitch)
 var trim=Vector2(aim.x*2.1,(p.pitch+aim.y*1.85)/1.16).limit_length()
 var weight=[.56,.19,0.][d.level]*minf(1.,recent_input*2.)
 for axis in 2:
  # Never oppose a deliberate control input or take over the throttle.
  if stick[axis]*trim[axis]>=0. and absf(trim[axis])>absf(stick[axis]):
   stick[axis]=lerpf(stick[axis],trim[axis],weight)
 return stick

func choose(d,pad):
 var a=d.player
 var b=d.foe
 var t=d.tail
 var v=b.pos-a.pos
 var dist=v.length()
 var dir=Basis(Vector3.UP,a.yaw)*v.normalized()
 var elevation=asin(clampf(dir.y,-1.,1.))-a.pitch
 var time=d.sim.elapsed
 var offscreen=not d.sim.camera.is_position_in_frustum(b.pos)
 if recent_input>0.:learned.fly=true
 if d.tracking>.4:learned.look=true
 if a.rounds<320:learned.gun=true
 if a.missiles<d.sim.crew.size():learned.missile=true
 if d.level==2 or d.outcome!="" or d.clearance(a)<260. or a.speed<130.:return ["",""]
 if d.incoming!=null:
  if a.flares and a.flare_time<=0. and d.incoming.distance_to(a.pos)<1550.:
   return ["danger","按 B 释放干扰弹" if pad else "按 X 释放干扰弹"]
  return ["danger","改变方向，避开来袭导弹"]
 if a.move:return ["",""]
 if d.threat.steady:return ["break","按 LB 或 RB 急转摆脱" if pad else "按 1 急转摆脱追击"]
 if offscreen and d.tracking<.2 and not learned.has("look"):
  return ["look","按住视图键找到敌机" if pad else "按住空格找到敌机"]
 if d.level==0 and time<4. and not learned.has("fly") and not t.steady:
  return ["fly","推动左摇杆，跟上目标框" if pad else "移动鼠标，跟上前方目标框"]
 if (dist<410. and t.closing>15. or dist<750. and t.closing>85.) and dir.z<0.:
  return ["slow","按住 LT 减速，别冲过头" if pad else "轻按 Ctrl 减速，别冲过头"]
 if t.steady and t.streak<1.65 and not learned.has("hold"):return ["hold","咬住了！稳住方向，保持距离"]
 if t.streak>=1.65:learned.hold=true
 if t.steady and a.lock_time>=d.LOCK and a.cooldown<=0. and not learned.has("missile"):
  return ["missile","已锁定，按 A 发射导弹" if pad else "已锁定，点右键发射导弹"]
 if t.steady and dist<1050. and a.rounds and not learned.has("gun") and a.forward().dot(v.normalized())>.975:
  return ["gun","十字对准黄圈，按下右摇杆开火" if pad else "十字对准黄圈，按住左键开火"]
 if d.level==1:return ["",""]
 if dir.z>-.94 or absf(dir.x)>.105 or absf(elevation)>.13:
  if absf(elevation)>absf(dir.x) and dir.z<-.45:
   var up=elevation>0.
   if pad:return ["pitch","左摇杆向下拉" if up!=d.sim.pc.invert else "左摇杆向上推"]
   return ["pitch","鼠标上移或按 ↓ 抬头" if up else "鼠标下移或按 ↑ 低头"]
  if dir.x<0.:return ["left","左摇杆向左转" if pad else "向左移动鼠标或按 A 左转"]
  return ["right","左摇杆向右转" if pad else "向右移动鼠标或按 D 右转"]
 if dist>950. and t.closing<5. and d.sim.thrust<.95:
  return ["fast","按 RT 加速跟上" if pad else "按 W 加速跟上"]
 if not a.armed and a.missiles>0:return ["arm","按 X 开启自动锁定" if pad else "按 R 开启自动锁定"]
 if t.stage==t.BEHIND and not learned.has("hold"):return ["aim","将机头十字移进目标框，稳住方向"]
 return ["",""]

func update(d):
 var pad=d.sim.pc.active
 var next=choose(d,pad)
 var time=d.sim.elapsed
 if current!=next[0] or pad!=previous_pad or next[1]!=hint:
  if pad==previous_pad and current in ["left","right","pitch"] and next[0] in ["left","right","pitch"] and time-since<.38:return
  previous_pad=pad
  since=time
  current=next[0]
  hint=next[1]
