extends SceneTree
var s
var failures=[]
var path
var gpu
func _initialize():call_deferred("run")
func check(ok,msg):
 if not ok:
  failures.append(msg)
  print("FAILED ",msg)
func ticks(n):
 for i in n:s._process(.01)
func snap(label):
 if not gpu:return
 s.ui.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(path+"/"+label+".png")
func run():
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.victory.medal_mask=31
 s.runway_start=false
 s.sound=false
 s.mode=0
 path=OS.get_environment("SKY_CAPTURE")
 gpu=DisplayServer.get_name()!="headless"
 for i in [3,0,1,6,7,8,2,4,5]:
  s.choose(i)
  var cap=6 if i==2 else 4
  var internal=i not in [2,4,5]
  check((s.bay!=null)==internal and s.crew.size()==cap,"layout "+str(i))
  if internal:
   s.action("bay")
   ticks(32)
   check(s.bay.amount==1. and s.bay.tokens.all(func(t):return t.visible),"preview")
  s.launch()
  check(not s.examining and s.game.ammo==cap and s.view==2,"launch")
  s.game.key(KEY_L)
  ticks(9)
  if internal:
   check(s.game.ammo==cap and s.game.shots.is_empty() and s.bay.amount>0.,"queued")
   var previous=s.bay.amount
   s.action("pause")
   ticks(12)
   check(s.bay.amount==previous,"pause")
   s.action("resume")
   s.game.key(KEY_L)
   ticks(16)
   check(s.bay.amount==1. and s.game.shots.size()==1 and s.game.ammo==cap-1,"release")
   check(s.game.shots[0].visual.light.modulate.a==0.,"delayed glow")
   check(s.crew.all(func(o):return not o.visible),"hidden")
   check(s.bay.tokens.filter(func(o):return o.visible).size()==cap-1,"inventory")
   ticks(23)
   check(s.game.shots[0].visual.light.modulate.a>.6 and s.view==2,"glow")
  else:
   check(s.game.shots.size()==1 and s.game.ammo==cap-1,"external")
   check(s.crew.filter(func(o):return o.visible).size()==cap-1,"external displayed")
  ticks(80)
  if internal:check(s.bay.amount==0. and not s.bay.requested,"auto close")
  for j in cap-1:
   s.game.key(KEY_L)
   ticks(38)
  check(s.game.ammo==0,"rapid "+str(i))
  ticks(540)
  check(s.game.ammo==cap and not s.game.pending,"refill")
  if internal:
   s.game.key(KEY_L)
   ticks(7)
   s.launch()
   ticks(54)
   check(s.game.ammo==cap and not s.game.pending and s.bay.amount==0.,"reset")
  s.hangar()
  print("Checked ",s.names[i]," / ",cap)
 s.choose(3)
 s.mode=2
 s.launch()
 s.set_view(0)
 ticks(120)
 s.game.key(KEY_J)
 s.game.key(KEY_K)
 ticks(155)
 check(s.game.count==1,"locked")
 s.finish("测试结算")
 var r=s.reel
 check(r.active,"highlight")
 if r.active:
  var found=false
  for j in 83:
   r.update(.05)
   if r.active:
    check(s.crew.all(func(o):return not r.lead.get_node(str(o.name)).visible),"replay outside")
    if r.copy_bay.amount>.95 and not found:
     found=true
     await snap("replay")
    if r.flying_art[0].visible and j%3==0:await snap("release"+str(j))
  check(found,"recorded open")
  r.leave()
 s.hangar()
 s.choose(3)
 s.mode=0
 s.launch()
 s.game.key(KEY_J)
 s.game.key(KEY_K)
 ticks(10)
 for j in 3:s.game.key(KEY_J)
 ticks(100)
 check(s.game.ammo==4 and s.game.shots.is_empty() and s.bay.amount==0.,"cancel on disappeared target")
 print("BAY QA ",failures)
 s.queue_free()
 await process_frame
 await process_frame
 quit(0 if failures.is_empty() else 1)
