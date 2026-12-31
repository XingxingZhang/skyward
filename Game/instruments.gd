extends Control
# Each instrument is rendered on its own 3D display. All flight readings
# come from the current sample, including when scrubbing a recorded sortie.
var sim
var channel=0
const INK=Color("061219")
const FAINT=Color("285061")
const TEXT=Color("deeff4")
const GREEN=Color("6dffbf")
const CYAN=Color("66d9fd")
const AMBER=Color("ffc451")
const RED=Color("ff7461")
const MID=Vector2(360,222)
var font=ThemeDB.fallback_font

func txt(value,x,y,px=24,color=TEXT,align=.5):
 var strval=str(value)
 var width=font.get_string_size(strval,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 draw_string(font,Vector2(x-width*align,y),strval,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func rect(x,y,w,h,color):
 draw_rect(Rect2(x,y,w,h),color)

func line(a,b,color=TEXT,width=2.):
 draw_line(a,b,color,width,true)

func arc(center,r,lo,hi,color,weight=2.):
 draw_arc(center,r,lo,hi,72,color,weight,true)

func band(left,right):
 rect(0,0,720,49,Color("0a2632"))
 rect(0,47,720,2,FAINT)
 txt(left,19,34,26,CYAN,0)
 txt(right,700,34,25,TEXT,1)

func _draw():
 if not sim or (sim.mode==sim.DOGFIGHT and sim.state=="menu"):return
 var replay=sim.reel.original_view
 if replay and sim.reel.hud.is_empty():return
 var p=sim.reel.hud if replay else sim
 rect(0,0,720,448,INK)
 match channel:
  0:systems(p)
  1:attitude(p)
  2:scope(p)
  3:lights(p)

func systems(p):
 band("SYS   /   "+sim.names[sim.selected],"ENGINE")
 var power=maxf(p.thrust,p.boost)
 var speed=clampf(p.speed/850.,0.,1.)
 for i in 2:
  var center=Vector2(183+354*i,205)
  var v=power if i==0 else speed
  var base=PI*.77
  var sweep=PI*1.46
  arc(center,114,base,base+sweep,FAINT,9.)
  arc(center,114,base,base+sweep*v,GREEN if i==0 else CYAN,10.)
  for j in 21:
   var d=Vector2.from_angle(base+sweep*j/20.)
   line(center+d*98,center+d*(82 if j%5==0 else 91),TEXT if j%5==0 else FAINT,3.)
  var needle=Vector2.from_angle(base+sweep*v)
  line(center+needle*64,center+needle*127,AMBER,6.)
  txt(str(roundi(v*100) if i==0 else int(p.speed*3.6)),center.x,225,47)
  txt(("AB" if p.boost>.35 else "THR %") if i==0 else "KM/H",center.x,300,28,GREEN if i==0 else CYAN)
 rect(359,77,2,221,FAINT)
 rect(20,328,680,2,FAINT)
 var ammo=p.game.ammo
 var hp=p.dog.player.hp if sim.mode==sim.DOGFIGHT else p.game.hp
 if p.departure.phase!=sim.Departure.Phase.AIR:hp=5
 var gear=p.jet.get_node("Gear").visible
 for i in 3:
  var x=125+235*i
  txt(["GEAR","MSL","AIRFRAME"][i],x,370,24,CYAN)
  var value=["DOWN" if gear else "UP","%02d"%ammo if sim.mode!=1 else "--","%d %%"%(hp*20) if sim.mode in [2,sim.DOGFIGHT] else "OK"][i]
  txt(value,x,420,34,AMBER if gear and i==0 or i==2 and hp<3 else GREEN)

func attitude(p):
 # Use the airframe's actual vertical, including inverted aerobatics.
 var up=p.jet.global_basis.y
 var right=p.jet.global_basis.x
 var angle=atan2(right.y,up.y)
 var pitch_deg=rad_to_deg(asin(clampf(-p.jet.global_basis.z.y,-1.,1.)))
 var dy=pitch_deg*5.
 draw_set_transform(MID,angle)
 rect(-670,-1100,1340,1100+dy,Color("175c86"))
 rect(-670,dy,1340,1100,Color("855435"))
 for i in range(1,11):
  rect(-670,dy-16*i,1340,16,Color(.5,.87,1.,.018*(11-i)))
  rect(-670,dy+16*(i-1),1340,16,Color(1.,.79,.45,.014*(11-i)))
 line(Vector2(-620,dy),Vector2(620,dy),TEXT,4.)
 for i in range(-18,19):
  var y=dy-i*25.
  if absf(y)>210 or i==0:continue
  var span=70 if i%2==0 else 32
  line(Vector2(-span,y),Vector2(span,y),TEXT,2.5)
  if i%2==0:
   for side in [-1,1]:txt(str(abs(i)*5),side*96,y+8,22)
 draw_set_transform(Vector2.ZERO)
 for side in [-1,1]:
  for j in range(0,7):
   var d=Vector2.UP.rotated(deg_to_rad(j*10*side))
   line(MID+d*148,MID+d*(164 if j%3==0 else 156),TEXT,3.)
  var elbow=MID+Vector2(side*39,0)
  line(MID+Vector2(side*114,0),elbow,AMBER,8.)
  line(elbow,MID+Vector2(side*20,21),AMBER,8.)
  var x=93 if side<0 else 627
  rect(x-84,106,168,232,Color("061521bb"))
  for j in range(-4,5):
   var y=222+j*24
   line(Vector2(x-side*75,y),Vector2(x-side*(54 if j%2==0 else 63),y),TEXT)
  rect(x-88,187,176,71,INK)
  draw_rect(Rect2(x-87,187,174,71),GREEN,false,3.)
  txt(int(p.speed*3.6 if side<0 else p.pos.y),x,238,44,GREEN)
  txt("KM/H" if side<0 else "ALT M",x,150,24,TEXT)
 draw_circle(MID,6,AMBER)
 var pointer=Vector2.UP.rotated(angle)
 draw_colored_polygon(PackedVector2Array([MID+pointer*145,MID+pointer*125+pointer.orthogonal()*10,MID+pointer*125-pointer.orthogonal()*10]),AMBER)
 band("ATT","HDG    %03d°"%sim.heading(p.yaw))
 rect(0,391,720,57,INK)
 txt("BANK   %+d°"%roundi(rad_to_deg(angle)),18,429,27,CYAN,0)
 txt("PITCH   %+d°"%roundi(pitch_deg),700,429,27,CYAN,1)

func blip(origin,relative,yaw,radius,color,selected=false):
 var dir=Vector2(relative.x,relative.z).rotated(-yaw)
 var pos=origin+dir.limit_length(radius)*(154./radius)
 if selected:draw_rect(Rect2(pos-Vector2.ONE*16,Vector2.ONE*32),AMBER,false,3)
 draw_circle(pos,9,color)
 line(pos+Vector2(-8,-12),pos+Vector2(8,-12),color,3.)

func scope(p):
 var center=Vector2(260,250)
 var fight=sim.mode==sim.DOGFIGHT
 var nav=sim.mode==1 or sim.mode==0 and p.game.targets.is_empty()
 var radius=4000. if fight or nav else 1200.
 var contacts=0
 var nearest=INF
 band(("NAV" if nav else "TAC")+"   /   %03d°"%sim.heading(p.yaw),"RNG   %.1f KM"%(radius*.001))
 draw_circle(center,155,Color("091f26"))
 for i in [1,2,3]:arc(center,i*51.5,0.,TAU,Color("377377"),2.)
 for i in 36:
  var d=Vector2.UP.rotated(i*TAU/36.-p.yaw)
  line(center+d*154,center+d*(138 if i%3==0 else 147),CYAN,2.)
  if i%9==0:txt(["N","E","S","W"][int(i/9)],center.x+d.x*177,center.y+d.y*177+8,21,TEXT)
 for axis in [Vector2.UP,Vector2.RIGHT]:line(center-axis*154,center+axis*154,FAINT)
 for a in [-.47,.47]:line(center,center+Vector2.UP.rotated(a)*153,Color("408978"))
 for i in 20:
  var d=Vector2.UP.rotated(p.elapsed*1.6-i*.018)
  line(center,center+d*153,Color(.26,1.,.73,(20-i)*.014),3.)
 if fight:
  var delta=p.dog.foe.pos-p.pos
  if p.dog.foe.hp>0:
   nearest=delta.length()
   contacts=1
   blip(center,delta,p.yaw,radius,RED,p.dog.player.lock_time>=sim.dog.LOCK)
  if p.dog.incoming!=null:blip(center,p.dog.incoming-p.pos,p.yaw,radius,AMBER)
 elif nav:
  for i in range(sim.gate,sim.world.routes.size()):
   var delta=sim.world.routes[i]-p.pos
   if delta.length()>radius:continue
   blip(center,delta,p.yaw,radius,GREEN,i==sim.gate)
   nearest=minf(nearest,delta.length())
   contacts+=1
 else:
  for i in p.game.targets.size():
   var delta=p.game.targets[i].o.position-p.pos
   nearest=minf(nearest,delta.length())
   contacts+=1
   blip(center,delta,p.yaw,radius,RED if sim.mode==2 else GREEN,i==p.game.lock)
 draw_colored_polygon(PackedVector2Array([center+Vector2(0,-16),center+Vector2(-13,13),center+Vector2(0,8),center+Vector2(13,13)]),TEXT)
 rect(463,79,2,335,FAINT)
 var tracking=p.dog.player.lock_time>=sim.dog.LOCK if fight else p.game.lock>=0
 var status="NAV" if nav else "TRACK" if tracking else "SCAN"
 for i in 3:
  txt(["GATES" if nav else "CONTACTS","NEAREST","MODE"][i],588,119+i*105,24,CYAN)
  txt(["%02d"%contacts,"%d M"%int(nearest) if is_finite(nearest) else "----",status][i],588,167+i*105,36,GREEN if i!=1 else TEXT)

func lights(p):
 var fight=sim.mode==sim.DOGFIGHT
 var warn=p.dog.incoming!=null if fight else p.game.incoming>0.
 var lock=p.dog.player.lock_time>=sim.dog.LOCK if fight else p.game.lock>=0
 var gear=p.jet.get_node("Gear").visible
 var low=not gear and p.departure.phase==sim.Departure.Phase.AIR and p.pos.y-sim.world.floor_y(p.pos)<116
 var armed=sim.mode in [2,sim.DOGFIGHT] and p.departure.phase==sim.Departure.Phase.AIR
 var states=[gear,p.boost>.35,armed,lock,low,warn]
 for i in 6:
  var col=[GREEN,AMBER,AMBER,GREEN,RED,RED][i] if states[i] else Color("53646a")
  var x=i*120
  rect(x+4,4,112,60,Color(col,.16))
  txt(["GEAR","A/B","ARM","LOCK","PULL","MSL"][i],x+60,45,31,col)
