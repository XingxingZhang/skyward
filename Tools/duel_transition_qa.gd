extends SceneTree
# Run in a fresh process per measurement with --disable-vsync and -- --test.
# The frame after spawn includes the first actual draw of the incoming wave.
func _initialize():call_deferred("run")

func run():
 if DisplayServer.get_name()=="headless" or "--test" not in OS.get_cmdline_user_args():
  push_error("Use a graphical Godot instance and pass -- --test")
  quit(1)
  return
 var sim=load("res://Main.tscn").instantiate()
 root.add_child(sim)
 sim.set_process(false)
 sim.sound=false
 sim.runway_start=true
 sim.mode=2
 sim.choose(6)
 sim.quality=1
 sim.apply_quality()
 for i in 8:await process_frame
 sim.launch()
 for i in 8:await process_frame
 var ok=sim.world.sun.shadow_enabled and sim.game.targets.is_empty()
 sim.thrust=1.
 # Skip the straight roll, then render the climb and handoff frame by frame.
 for i in 256:sim._process(.025)
 sim.stick=Vector2(0,1)
 for i in 38:sim._process(.025)
 sim.stick=Vector2.ZERO
 var air=0
 var previous=Time.get_ticks_usec()
 var frames=[]
 var handoff=-1
 for i in 360:
  await process_frame
  var before=Time.get_ticks_usec()
  sim._process(1./60.)
  var after=Time.get_ticks_usec()
  frames.append(Vector2(after-previous,after-before)*.001)
  previous=after
  if sim.departing():
   ok=ok and sim.game.targets.is_empty()
  else:
   if air==0:handoff=i
   air+=1
   if air>=12:break
 ok=ok and air==12 and sim.game.targets.size()==3 and sim.game.wave==1
 if handoff>=0:
  for i in range(maxi(0,handoff-4),mini(frames.size(),handoff+7)):
   print("handoff %+d: frame %.2f ms, logic %.2f ms"%[i-handoff,frames[i].x,frames[i].y])
 print("Runway duel transition OK: ",ok)
 sim.queue_free()
 await process_frame
 await process_frame
 quit(0 if ok else 1)
