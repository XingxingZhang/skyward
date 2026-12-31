extends RefCounted
# The AI supplies controls to the same Jet.step as the player.
var think=0.
var pressure=0.
var escape=0.
var side=1.
var command=Vector3.ZERO
var power=.6
var brake=false
var danger_time=0.
var counter=0.
var chain=false
var last_move=0
var rng=RandomNumberGenerator.new()

func spawn(level,jet,pos):
 side=1. if rng.randf()>.5 else -1.
 if level==0:
  jet.pos=pos+Vector3(269,34,-740)
  jet.speed=223.
  jet.yaw=-.11
 elif level==2:
  var bearing=side*rng.randf_range(.48,1.82)
  jet.pos=pos+Vector3(sin(bearing),0,-cos(bearing))*rng.randf_range(2350.,3600.)
  jet.pos.y+=rng.randf_range(-480.,480.)
  jet.yaw=PI+bearing+side*rng.randf_range(-.75,.75)
 jet.previous=jet.pos

func defend(d,dist,delta,danger):
 var jet=d.foe
 var level=d.level
 var close=dist<570. and d.player.speed>jet.speed+13.
 side=1. if delta.dot(jet.basis().x)>0. else -1.
 if absf(delta.dot(jet.basis().x))<70. and rng.randf()<.5:side=-side
 d.evasion=[10.,7.6,4.3][level]+rng.randf_range(0.,1.5)
 pressure=0.
 if level==0:
  escape=2.5
  return
 var id=1
 if close:id=5
 elif not danger and delta.y>280.:id=3
 elif not danger and delta.y< -270.:id=4
 elif dist<850.:id=2
 elif level==2 and jet.speed>225.:id=3 if rng.randf()<.5 else 4
 if jet.begin(id,side,d.clearance(jet))!="":jet.begin(1,side,d.clearance(jet))
 last_move=jet.move
 chain=level==2 and jet.move==2
 counter=0.

func step(d,dt):
 var jet=d.foe
 var level=d.level
 var p=d.player
 var delta=p.pos-jet.pos
 var distance=delta.length()
 var aspect=jet.forward().dot(delta.normalized())
 var pursued=d.tail.stage>=d.tail.BEHIND and aspect<-.5
 var danger=false
 for shot in d.sim.game.shots:
  if not shot.hostile and not shot.gun and shot.guided and shot.o.position.distance_to(jet.pos)<1450.:danger=true
 danger_time=danger_time+dt if danger else 0.
 if danger_time>[2.35,.89,.48][level] and jet.flares and jet.flare_time<=0.:d.flare(jet)
 pressure=pressure+dt if pursued else maxf(0.,pressure-dt*2.)
 d.evasion=maxf(0.,d.evasion-dt)
 escape=maxf(0.,escape-dt)
 counter=maxf(0.,counter-dt)
 think-=dt
 var time=d.sim.elapsed
 var training=level==0 and time<10.
 if not jet.move and not training:
  if chain:
   chain=false
   if aspect<.32 and jet.begin(1,-side,d.clearance(jet))=="":last_move=1
  elif last_move:
   last_move=0
   counter=4.5
   think=0.
   d.evasion=maxf(d.evasion,2.6)
  elif d.evasion<=0. and (danger_time>[1.4,.46,.21][level] or pressure>[4.6,2.35,1.05][level]):
   defend(d,distance,delta,danger)
   think=0.
 if think<=0.:
  think=[.55,.24,.095][level]
  brake=false
  var desired=d.lead(jet,p)-jet.pos
  var limit=[.56,.86,1.][level]
  var offset=jet.basis().x
  if jet.move:
   d.tactic="规避 · "+jet.MOVES[jet.move]
   power=1.
   brake=jet.move==5 and jet.speed>200.
  elif jet.speed<156.:
   d.tactic="恢复速度"
   desired.y=-distance*.26
   power=1.34
  elif training or escape>0. or (level==0 and pursued):
   d.tactic="缓转" if escape<=0. else "摆脱"
   var bend=.38*side if escape>0. else .115*sin(time*.74)
   desired=jet.forward()+offset*bend
   desired.y=.04*sin(time*.62)
   power=.54 if training else .64
  elif aspect<.3:
   d.tactic="反咬" if counter>0. else "转向追击"
   power=.88 if jet.speed<240. else .60
   if level>0:desired=delta+p.velocity()*(.72 if level==1 else 1.35)
  elif distance>1500.:
   d.tactic="迎头接敌" if p.forward().dot(jet.forward())<-.5 else "追击"
   power=.61 if d.tactic=="迎头接敌" else [1.04,1.24,1.38][level]
  else:
   d.tactic="咬尾" if d.threat.steady else "拦截"
   power=clampf(.61+(p.speed-jet.speed)*.009+(distance-630.)*.0006,.24,1.2)
   brake=distance<420. and jet.speed>p.speed+8.
   if level>0 and not d.threat.steady and aspect<.94 and distance>520.:
    desired=delta-p.forward()*minf(320.,distance*.32)
   if distance<480. and p.forward().dot(jet.forward())<-.55:desired+=offset*350.
  var heading=atan2(desired.x,-desired.z)
  var error=wrapf(heading-jet.yaw,-PI,PI)
  var pitch=asin(clampf(desired.normalized().y,-1.,1.))
  command=Vector3(clampf(error*1.75,-limit,limit),clampf((pitch+1.9*(pitch-jet.pitch))/1.16,-limit,limit),clampf(error*2.,-limit,limit))
 var height=d.clearance(jet)
 var ahead=jet.pos+jet.velocity()*2.6
 if minf(height,ahead.y-d.floor_at(ahead))<400.:
  if jet.move:jet.cancel()
  chain=false
  command=Vector3(0.,1.,0.)
  power=1.22
  brake=false
  think=0.
  d.tactic="拉起"
 jet.step(dt,command.x,command.y,command.z,power,brake,height)
