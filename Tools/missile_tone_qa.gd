extends SceneTree
var errors=[]
var sim
var dog
var tone

func _initialize():call_deferred("run")

func verify(ok,label):
 if not ok:errors.append(label)

func step(n):
 for i in n:sim._process(1./60.)

func capture_sample(path):
 var tap=AudioEffectCapture.new()
 tap.buffer_length=8.
 AudioServer.add_bus()
 var id=AudioServer.bus_count-1
 AudioServer.set_bus_name(id,"Tone QA")
 AudioServer.add_bus_effect(id,tap)
 tone.bus="Tone QA"
 var start=Time.get_ticks_msec()
 var now=0.
 while now<4.:
  await process_frame
  now=(Time.get_ticks_msec()-start)*.001
  dog.player.lock_time=dog.LOCK*clampf((now-.15)/1.65,0.,1.)
  tone.sync_cue(now<3.75,dog.player,dog.foe,dog.LOCK,false)
 var count=tap.get_frames_available()
 print("Captured frames ",count)
 verify(count>AudioServer.get_mix_rate()*3.8,"mixer output")
 if count:
  var samples=tap.get_buffer(count)
  var data=PackedByteArray()
  data.resize(2*count)
  var peaks=[0.,0.,0.,0.]
  for i in count:
   var sec=float(i)/AudioServer.get_mix_rate()
   var index=0 if sec<1.55 else 1 if sec<2.4 else 2 if sec<3.92 else 3
   peaks[index]=maxf(peaks[index],absf(samples[i].x))
   data.encode_s16(i*2,roundi(32767.*samples[i].x))
  print("Peaks ",peaks)
  verify(peaks[0]>.04 and peaks[1]>peaks[0] and peaks[2]>.06 and peaks[3]<.001,"search / ready / sustain / silence")
  var wave=AudioStreamWAV.new()
  wave.format=AudioStreamWAV.FORMAT_16_BITS
  wave.mix_rate=int(AudioServer.get_mix_rate())
  wave.data=data
  verify(wave.save_to_wav(path)==OK,"write preview")
 tone.bus="Master"
 AudioServer.remove_bus(id)
 dog.player.lock_time=0.

func run():
 sim=load("res://Main.tscn").instantiate()
 root.add_child(sim)
 sim.set_process(false)
 sim.sound=true
 sim.action("mode3")
 sim.action("rank0")
 sim.launch()
 if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
 dog=sim.dog
 tone=dog.missile_tone
 var path=OS.get_environment("SKY_TONE_PREVIEW")
 if path!="":await capture_sample(path)
 var p=dog.player
 p.yaw=.27
 step(13)
 var pitch=tone.pitch_scale
 verify(tone.phase==tone.SEEKING and tone.playing,"seeking")
 step(44)
 verify(tone.pitch_scale>pitch and tone.phase==tone.SEEKING,"rising")
 step(54)
 verify(tone.phase==tone.READY and tone.playing and tone.stream==tone.ready_tone,"locked")
 var held=sim.reel.duration()
 dog.handle_key(KEY_G)
 step(2)
 verify(tone.phase==tone.READY and tone.playing,"independent gun cue")
 sim.action("pause")
 verify(not tone.playing,"pause")
 sim.action("resume")
 step(1)
 verify(tone.phase==tone.READY,"resume")
 sim.action("sound")
 step(1)
 verify(not tone.playing,"mute")
 sim.action("sound")
 step(1)
 dog.request_missile()
 step(1)
 verify(not tone.playing,"stop on accepted shot")
 # Keep the target centered through reload to isolate the availability gate.
 for i in 130:
  var delta=dog.foe.pos-p.pos
  p.yaw=atan2(delta.x,-delta.z)
  step(1)
 verify(p.cooldown>0. and p.lock_time>=dog.LOCK and not tone.playing,"no false ready during reload")
 p.cooldown=0.
 step(1)
 verify(tone.phase==tone.READY,"available again")
 dog.handle_key(KEY_R)
 step(1)
 verify(not tone.playing,"disarmed")
 dog.handle_key(KEY_R)
 step(5)
 verify(tone.phase==tone.SEEKING,"reacquired")
 p.yaw+=PI
 step(1)
 verify(not tone.playing,"lost")
 sim.finish("QA")
 verify(sim.reel.start(true),"replay")
 sim.reel.seek(held)
 sim._process(0.)
 verify(tone.phase==tone.READY,"recorded lock")
 sim.reel.paused=true
 sim._process(0.)
 verify(not tone.playing,"paused replay")
 sim.reel.leave()
 sim.hangar()
 verify(not tone.playing,"hangar")
 print("Missile tone QA ",errors)
 if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
 sim.queue_free()
 for i in 5:await process_frame
 quit(0 if errors.is_empty() else 1)
