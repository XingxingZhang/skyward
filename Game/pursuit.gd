extends RefCounted
# A position advantage is independent of the weapon selected or the camera.
enum { CONTACT, CLOSING, BEHIND, HOLD, SHOT }
const LOCK=.85
const LABELS=["发现目标","正在追击","进入尾后","稳定咬尾","攻击机会"]
var stage=CONTACT
var progress=0.
var closing=0.
var streak=0.
var longest=0.
var lost=0.
var steady=false
var gun_ready=false

func update(dt,a,b,aim):
 var rel=b.pos-a.pos
 var distance=rel.length()
 var line=rel.normalized()
 var front=a.forward().dot(line)
 var rear=b.forward().dot(line)
 closing=(a.velocity()-b.velocity()).dot(line)
 var following=front>.62 and rear>.16 and distance<3400.
 var behind=following and rear>.67 and front>(.89 if steady else .946) and distance<1800.
 # Wider exit bounds prevent a brief wobble from retriggering the cue.
 var good=behind and distance>110. and distance<1350. and front>.973 and rear>.80 and absf(closing)<105.
 var retain=steady and behind and distance>85. and distance<1510. and front>.915 and rear>.73 and absf(closing)<140.
 progress=move_toward(progress,1. if good else 0.,dt*(.87 if good else .72 if retain else 2.8))
 if not behind:progress=0.
 var was=steady
 steady=progress>=1. or (retain and progress>.5)
 lost=1.35 if was and not steady else maxf(0.,lost-dt)
 streak=streak+dt if steady else 0.
 longest=maxf(longest,streak)
 stage=HOLD if steady else BEHIND if behind else CLOSING if following else CONTACT
 var sight=aim-a.pos
 gun_ready=a.rounds>0 and distance<1130. and sight.dot(a.forward())>0. and sight.cross(a.forward()).length()<14.
 if steady and (gun_ready or (a.missiles>0 and a.armed and a.lock_time>=LOCK and a.release<=0. and a.cooldown<=0.)):
  stage=SHOT

func snapshot():
 return {"stage":stage,"progress":progress,"closing":closing,"streak":streak,"lost":lost,"steady":steady,"gun_ready":gun_ready}
