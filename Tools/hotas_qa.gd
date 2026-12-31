extends SceneTree
var s
var c
var folder=""
var errors=[]
func _initialize():call_deferred("run")

func check(ok,label):
 if not ok:errors.append(label)

func step(n):
 for i in n:s._process(.016667)

func shot(name):
 if folder=="":return
 s.ui.queue_redraw()
 for i in 3:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder+"/"+name+".png")

func pose():
 return [c.trigger.rotation.x,c.release_button.position.z,c.hat_switch.rotation.y,
  c.index_finger.get_blend_shape_value(0),c.thumb.get_blend_shape_value(0),c.thumb.get_blend_shape_value(1)]

func run():
 if DisplayServer.get_name()!="headless":folder=OS.get_environment("SKY_CAPTURE")
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.sound=false
 s.runway_start=false
 s.choose(2)
 c=s.cockpit
 s.mode=2
 s.launch()
 s.set_view(2)
 step(25)
 var neutral=pose()
 check(c.throttle.has_node("ThrottleGlove"),"left hand")
 await shot("neutral")
 s.game.key(KEY_J)
 step(6)
 var select=pose()
 check(select[2]>.3 and select[5]>.98 and select[3]==0. and select[4]==0.,"target selection")
 await shot("hat")
 step(15)
 s.game.key(KEY_G)
 step(3)
 var gun=pose()
 check(gun[0]<-.4 and gun[3]>.99 and gun[1]==neutral[1],"trigger and index")
 s.reel.capture(true)
 var gun_at=s.reel.duration()
 await shot("gun")
 s.look=Vector2(.14,.39)
 s.drag=true
 s.update_flight(.0)
 await shot("angle")
 s.drag=false
 s.look=Vector2.ZERO
 for i in 3:
  step(5)
  s.game.key(KEY_G)
  step(3)
  check(pose()[3]>.99,"sustained burst")
 step(20)
 check(pose()==neutral,"release after burst")
 s.game.key(KEY_K)
 step(4)
 var missile=pose()
 check(missile[1]<neutral[1]-.01 and missile[4]>.99 and missile[3]==0. and missile[2]==0.,"missile and thumb")
 s.reel.capture(true)
 var missile_at=s.reel.duration()
 await shot("missile")
 s.game.key(KEY_G)
 step(2)
 check(pose()[3]>.4 and pose()[3]<1.,"trigger travel")
 step(2)
 check(pose()[3]>.99 and pose()[4]>.99,"independent simultaneous presses")
 await shot("both")
 step(28)
 check(pose()==neutral,"switches returned")
 s.game.ammo=0
 s.game.key(KEY_K)
 step(3)
 check(pose()==neutral,"empty rack")
 s.finish("QA")
 if s.reel.active:s.reel.leave()
 check(s.reel.start(true),"full replay")
 s.reel.seek(missile_at)
 check(pose()==missile,"missile on seek")
 await shot("replay")
 s.reel.seek(gun_at)
 check(pose()==gun,"trigger on rewind")
 s.reel.leave()
 s.hangar()
 s.choose(1)
 c=s.cockpit
 s.mode=0
 s.launch()
 s.set_view(2)
 step(10)
 check(pose()==neutral,"new aircraft reset")
 s.game.key(KEY_L)
 step(9)
 check(pose()[4]>.4 and pose()[1]==neutral[1],"reach while doors opening")
 var previous_reach=pose()[4]
 for i in 9:
  step(1)
  check(pose()[4]>=previous_reach,"no thumb snap on release")
  previous_reach=pose()[4]
 check(pose()==missile,"release from bay")
 s.hangar()
 s.mode=s.DOGFIGHT
 s.launch()
 s.set_view(2)
 step(8)
 s.dog.request_missile()
 step(4)
 check(pose()==neutral,"rejected shot")
 s.dog.foe.pos=s.dog.player.pos+Vector3.FORWARD*1260.
 s.dog.foe.yaw=0.
 s.dog.player.lock_time=s.dog.LOCK
 s.dog.request_missile()
 step(5)
 s.dog.foe.yaw=PI
 step(12)
 check(s.dog.player.missiles==4 and pose()==neutral,"cancelled launch")
 s.dog.shoot(s.dog.foe,true)
 step(2)
 check(pose()==neutral,"enemy does not animate pilot")
 s.dog.handle_key(KEY_R)
 step(6)
 check(pose()==select,"dogfight hat")
 s.dog.handle_key(KEY_R)
 step(20)
 s.dog.foe.pos=s.dog.player.pos+Vector3.FORWARD*1260.
 s.dog.foe.yaw=0.
 s.dog.foe.pitch=0.
 s.dog.player.lock_time=s.dog.LOCK
 s.dog.request_missile()
 step(18)
 check(pose()==missile and s.dog.player.missiles==3,"dogfight release")
 s.dog.handle_key(KEY_G)
 step(4)
 check(pose()[3]>.99,"dogfight gun")
 s.hangar()
 print("HOTAS checks ",errors)
 s.queue_free()
 await process_frame
 await process_frame
 quit(0 if errors.is_empty() else 1)
