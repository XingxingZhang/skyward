extends Control
var sim
var channel=0
var ink=Color("57f2d4")
var pale=Color("d5faff")
var amber=Color("ffbf4b")
var font=ThemeDB.fallback_font
func txt(s,x,y,size=18,color=pale,align=0):
 var w=font.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 draw_string(font,Vector2(x-w*align,y),str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)
func seg(x,y,u,v,color=ink,w=2):
 draw_line(Vector2(x,y),Vector2(u,v),color,w,true)
func _draw():
 if not sim:return
 var p=sim.reel.hud if sim.reel.original_view else sim
 var accent=[Color("69efa6"),Color("71d8fe"),Color("ffae59")][sim.selected%3]
 draw_rect(Rect2(0,0,480,330),Color("03111a"))
 for x in range(0,481,30):seg(x,0,x,330,Color("112d38"),1)
 for y in range(0,331,30):seg(0,y,480,y,Color("112d38"),1)
 var center=Vector2(240,172)
 if channel==0:
  for i in 4:
   var pos=Vector2(68+i*115,137)
   var val=[p.thrust,p.speed/1000.,.48+.43*p.thrust,1.-fmod(p.elapsed*.001,1.)][i]
   draw_arc(pos,46,.72*PI,2.28*PI,46,Color("25424c"),8,true)
   draw_arc(pos,46,.72*PI,(.72+1.56*val)*PI,46,accent,7,true)
   var a=(.72+val*1.56)*PI
   draw_line(pos,pos+Vector2.from_angle(a)*37,pale,3,true)
   txt(["PWR","VEL","TEMP","FUEL"][i],pos.x,69,15,ink,.5)
   txt("%02d"%int(val*100),pos.x,180,26,pale,.5)
   for j in 12:
    var color=accent if j<val*12 else Color("163643")
    draw_rect(Rect2(pos.x-37,264-j*5,74,3),color)
  txt("ENGINE   /   "+sim.names[sim.selected],16,27,19,accent)
  txt("AUTO  •  NOMINAL",464,28,15,ink,1)
  txt("THRUST",20,309,17,accent)
  txt("%03d %%"%int(p.thrust*100),190,309,20,pale)
  txt("HYD    OK",458,309,18,ink,1)
 if channel==1:
  draw_set_transform(center,p.bank+p.roll_angle+p.leaf_roll)
  var y=clampf((p.pitch+p.lift)*140,-100,100)
  draw_rect(Rect2(-370,-500,740,500+y),Color("104876"))
  draw_rect(Rect2(-370,y,740,460),Color("624029"))
  for i in range(-5,6):
   var ht=y+i*29
   var w=125 if i==0 else (45 if i%2==0 else 24)
   seg(-w,ht,w,ht,pale,3 if i==0 else 1.4)
   if i%2==0:txt(-5*i,w+9,ht+5,14,pale)
  draw_set_transform(Vector2.ZERO)
  for s in [-1,1]:
   seg(240+86*s,172,240+24*s,172,amber,6)
   seg(240+24*s,172,240+9*s,186,amber,5)
  for x in [5,371]:draw_rect(Rect2(x,143,104,51),Color("03121a"))
  txt(int(p.speed*3.6),58,180,28,ink,.5)
  txt(int(p.pos.y),423,180,28,ink,.5)
  draw_rect(Rect2(0,0,480,44),Color("08212f"))
  txt("KM/H",15,30,18,pale)
  txt("HDG   %03d"%sim.heading(p.yaw),240,30,23,ink,.5)
  txt("ALT M",460,30,18,pale,1)
  txt("ATT   /   "+sim.names[sim.selected],240,310,22,pale,.5)
 if channel==2:
  for i in 3:draw_arc(center,44+i*43,0,TAU,72,Color("346674"),2,true)
  for j in 36:
   var a=TAU*j/36-p.yaw-PI*.5
   var v=Vector2.from_angle(a)
   draw_line(center+v*122,center+v*130,ink,2)
   if j%9==0:
    var q=center+v*145
    txt(["N","E","S","W"][int(j/9)],q.x,q.y+5,17,amber,.5)
  draw_colored_polygon(PackedVector2Array([center+Vector2(0,-21),center+Vector2(-13,14),center+Vector2(0,8),center+Vector2(13,14)]),pale)
  for i in sim.world.routes.size():
   var v=sim.world.routes[i]-p.pos
   var rel=Vector2(v.x,v.z).rotated(-p.yaw)*.031
   if rel.length()<122:draw_circle(center+rel,4,amber if i==sim.gate else ink)
  txt("NAV",18,30,21,ink)
  txt("UTC +8",460,30,14,accent,1)
  txt("MAP   04",12,310,16,ink)
  txt("%03d°"%sim.heading(p.yaw),461,310,19,pale,1)
 seg(0,39,480,39,Color("55c6ad"),1)

