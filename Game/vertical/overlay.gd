extends RefCounted
const Chart=preload("res://vertical/chart.png")
const Route=preload("res://vertical/route.gd")
const GREEN=Color("91ffb4")
const GOLD=Color("ffbe54")
const RED=Color("ff6758")
const INK=Color("051324ee")
const ICE=Color("75eeff")
const FG=Color("f4fbff")
const SOFT=Color("a7c6d6")

static func timer(time):
 var n=maxi(0,ceili(time*100.-.00001))
 return "%02d:%02d.%02d"%[n/6000,(n/100)%60,n%100]
static func diamond(ui,p,r,c):
 for sign_x in [-1,1]:
  for sign_y in [-1,1]:
   ui.seg(p+Vector2(sign_x*r,0),p+Vector2(0,sign_y*r),c,2.5)
static func route_point(box,d):
 return box.position+Vector2(box.size.x*d/25000.,box.size.y*(.5-Route.at(d).x/5920.))
static func chart(ui,box,progress):
 ui.draw_texture_rect(Chart,box,false)
 for i in 12:
  var x=box.position.x+i*box.size.x/12.
  ui.seg(Vector2(x,box.position.y),Vector2(x,box.end.y),Color("8fcbea24"))
 for j in 5:
  var y=box.position.y+j*box.size.y/5.
  ui.seg(Vector2(box.position.x,y),Vector2(box.end.x,y),Color("8fcbea20"))
 for j in range(1,201):
  var a=route_point(box,(j-1)*125.)
  var b=route_point(box,j*125.)
  ui.seg(a,b,Color("4cfbff38"),9.)
  ui.seg(a,b,ICE if j*125<progress else Color("91bfce"),2.7)
 for i in 5:
  var at=route_point(box,[720.,3500.,11100.,18800.,22400.][i])
  var side=1 if i%2 else -1
  var off=Vector2(0,side*52.)
  ui.seg(at,at+off,Color("99deebac"))
  ui.draw_circle(at,6,INK)
  diamond(ui,at,9,GOLD)
  ui.txt(["离舰","入谷","翠松桥","冰脊","星环"][i],at.x+(14 if i==0 else 0),at.y+off.y+side*14+5,16,FG,.5,1)
 var dot=route_point(box,progress)
 ui.draw_colored_polygon(PackedVector2Array([dot+Vector2(15,0),dot+Vector2(-10,9),dot+Vector2(-5,0),dot+Vector2(-10,-9)]),GREEN)
 ui.draw_rect(box,Color("9bdef756"),false,1.)

static func brief(ui):
 var s=ui.sim
 var m=s.mission
 var x=ui.w*.5-538
 var y=ui.h*.5-354
 ui.draw_rect(Rect2(0,0,ui.w,ui.h),Color("030b16cc"))
 ui.panel(Rect2(x,y,1076,708),Color("081727fc"),Color("6397ad"),16)
 ui.draw_rect(Rect2(x+40,y+33,5,63),GOLD)
 ui.txt("战役  01    /    OPERATION  VERTICAL",x+63,y+45,16,GOLD,0,1)
 ui.txt("绝境穿越",x+60,y+97,40,FG,0,1)
 ui.txt("暗影峡谷     /     "+s.names[s.selected]+"     /     "+s.styles[s.style],x+1034,y+47,18,SOFT,1,1)
 ui.txt(timer(m.SECONDS[m.difficulty]),x+1034,y+99,38,GREEN,1,2)
 chart(ui,Rect2(x+41,y+126,994,225),fposmod(Time.get_ticks_msec()*1.91,24900.))
 ui.txt("从海雾号弹射起飞，在限高内穿越翠松桥。翻过冰脊，俯冲穿环，再拉升撤离。",x+42,y+388,20,FG,0,1)
 for i in 3:
  ui.button("level_"+str(i),m.LEVELS[i]+"     "+["03:30","02:30","02:30"][i],Rect2(x+42+i*336,y+411,320,50),m.difficulty==i,false,18)
 ui.txt(["全程引导与高度辅助 · 可从检查点重试","航向辅助 · 手动控制高度 · 可从检查点重试","弱航向辅助 · 无引导环 · 失败后从航母重新出发"][m.difficulty],x+43,y+494,17,ICE,0,1)
 ui.txt("入谷后开始计时，实际可用 %d 秒。下方向键抬头，上方向键俯冲，A / D 转向。"%int(m.SECONDS[m.difficulty]/m.RATE),x+42,y+529,17,SOFT)
 for i in 5:
  var won=(m.medals&(1<<i))!=0
  ui.insignia(Vector2(x+55+i*198,y+574),12,GOLD if won else Color("385873"))
  ui.txt(m.TITLES[i],x+76+i*198,y+581,16,GOLD if won else SOFT,0,1)
 ui.button("cancel_brief","返回选机    Esc",Rect2(x+42,y+614,238,58),false,false,18)
 ui.button("start","登上甲板     Enter",Rect2(x+301,y+614,733,58),false,true,22)

static func dialog(ui):
 var m=ui.sim.mission
 var pause=ui.sim.dialog=="pause"
 var x=ui.w*.5-302.
 var y=ui.h*.5-292.
 ui.draw_rect(Rect2(0,0,ui.w,ui.h),Color("01070e96"))
 ui.panel(Rect2(x,y,604,584),INK,Color("82b5cc"),16)
 ui.txt("OPERATION  VERTICAL    /    "+m.LEVELS[m.difficulty],x+41,y+47,16,ICE,0,1)
 ui.txt("任务暂停" if pause else ui.sim.result,x+39,y+103,32,GOLD if pause or m.cleared else RED,0,1)
 ui.txt("暗影峡谷    /    "+ui.sim.names[ui.sim.selected]+"    /    "+m.STAGES[m.phase],x+41,y+147,18,SOFT)
 ui.seg(Vector2(x+40,y+170),Vector2(x+564,y+170),ui.line)
 ui.txt("剩余时间     "+timer(m.time_left),x+40,y+209,20,GREEN,0,1)
 ui.txt("进度   %d %%"%mini(100,int(m.d/m.EXIT*100)),x+564,y+209,17,SOFT,1)
 if pause:
  ui.txt("W / S   变速      A / D   横向      ↓ 抬头     ↑ 俯冲",x+42,y+254,17,FG)
  ui.txt("C   切换视角      Shift   加速      R   重试",x+42,y+294,17,FG)
  ui.button("resume","继续飞行    Esc",Rect2(x+40,y+333,524,56),false,true,20)
 else:
  var hint="本局获得   "+" · ".join(m.earned) if m.earned.size()>0 else "飞入星环后立刻拉升，直至穿出山谷。"
  if m.cleared and m.earned.is_empty():hint="标准难度最佳   %.2f 秒"%m.best if m.best>0 else "已完成撤离"
  ui.txt(hint,x+40,y+251,16,FG)
  if ui.sim.reel.available():
   ui.button("recording","完整录像   F",Rect2(x+40,y+279,301,49),true)
   ui.button("export_full","导出完整录像",Rect2(x+353,y+279,211,49))
  if not ui.sim.reel.clips.is_empty():
   ui.button("replay","精彩瞬间   H",Rect2(x+40,y+341,301,49))
   ui.button("export_clips","导出精彩瞬间",Rect2(x+353,y+341,211,49))
 var retry=m.difficulty<2 and not m.checkpoint.is_empty() and not m.cleared
 ui.button("retry_vertical","从检查点重试    R" if retry else "重新出发    R",Rect2(x+40,y+412,524,55),false,not pause,18)
 ui.button("back","返回机库",Rect2(x+40,y+486,249,54))
 ui.button("start","从航母出发",Rect2(x+305,y+486,259,54))

static func flight(ui,f,cam):
 if f.is_empty():return
 var w=ui.w
 var h=ui.h
 var cx=w*.5
 var m=ui.sim.mission
 if f.stage==0 or f.reverse:
  ui.draw_rect(Rect2(0,0,w,68),Color("030b14"))
  ui.draw_rect(Rect2(0,h-77,w,77),Color("030b14"))
  ui.txt("海雾号   /   CV–07     ·     暗影峡谷",45,44,21,FG,0,1)
  ui.txt("V E R T I C A L    /    0 1",w-49,43,17,ICE,1,1)
  ui.txt("弹射加速" if f.reverse and f.stage==1 else "甲板待命",48,h-30,24,GOLD,0,1)
  if f.stage==0:ui.button("cast","跳过开场    Enter" if f.intro<0 else "弹射起飞    W",Rect2(w-322,h-65,274,53),false,true,20)
  return
 if f.stage==7:
  ui.draw_rect(Rect2(0,0,w,71),INK)
  ui.draw_rect(Rect2(0,h-82,w,82),INK)
  ui.txt("绝境穿越     /     E X F I L",50,46,20,FG,0,1)
  ui.txt("星环已关闭   ·   正在撤离" if f.burst<2.1 else "任务完成     /     MISSION COMPLETE",cx,h-36,26,GOLD,.5,1)
  return
 var c=RED if f.timer<30 else GOLD if f.timer<60 else GREEN
 ui.fade(0,213,Color("030d1ce8"),Color("04132900"))
 ui.fade(h-169,h,Color("04132200"),Color("000912d6"))
 ui.panel(Rect2(cx-133,24,266,86),Color("030c10ec"),Color(c,.56),8)
 ui.txt(timer(f.timer),cx,63,39,c,.5,2)
 ui.txt("入谷开始计时" if f.stage==1 else "任 务 倒 计 时",cx,95,15,c,.5,1)
 ui.txt("绝境穿越    /    "+ui.sim.names[ui.sim.selected],46,55,22,FG,0,1)
 ui.txt("%02d   ·   "%f.stage+m.STAGES[f.stage],45,93,23,GOLD,0,1)
 if not ui.recorded_hud:ui.button("pause","暂停   Esc",Rect2(w-178,28,132,47))
 if not ui.recorded_hud:ui.button("view",ui.sim.views[f.view]+"   C",Rect2(w-353,28,164,47))
 var limit=f.stage in [2,3]
 var aiming=Vector2(cx,h*.49)
 var target_d=minf(24500.,f.d+385.)
 if f.stage==3:target_d=minf(target_d,m.BRIDGE)
 if f.stage==5:target_d=minf(target_d,m.CORE)
 if f.d>=m.ENTRY-750 and f.d<24200 and f.difficulty!=2:
  var p=m.path_at(target_d)
  if not cam.is_position_behind(p):
   var pos=cam.unproject_position(p)
   pos=pos.clamp(Vector2(120,177),Vector2(w-120,h-147))
   diamond(ui,pos,22,ICE)
   ui.draw_circle(pos,3,ICE)
   ui.seg(aiming.lerp(pos,.26),aiming.lerp(pos,.83),Color("93fdf78f"))
 if f.view<4:
  for side in [-1,1]:
   ui.seg(aiming+Vector2(46*side,0),aiming+Vector2(12*side,0),GREEN,2.4)
   var x=cx+side*w*.302
   ui.panel(Rect2(x-61,aiming.y-19,122,40),Color("04151cbd"),Color(GREEN,.58),4)
   ui.txt("%04d"%int(f.speed*3.6 if side<0 else f.pos.y),x,aiming.y+9,23,GREEN,.5,1)
   ui.txt("KM/H" if side<0 else "ALT   M",x,aiming.y-33,15,GREEN,.5,1)
  ui.draw_arc(aiming,8,0,TAU,32,GREEN,2.)
 var status="跟随青色菱形" if f.difficulty!=2 else "保持在谷内"
 if f.stage==1:status="离舰成功   ·   即将进入峡谷"
 if f.stage==3:status="穿过中央桥洞   ·   保持在两列青灯之间"
 if f.d>17700:status="↓   拉升越过冰脊"
 if f.d>20020:status="↑   俯冲穿过金色星环"
 if f.linked:status="↓   立即拉升    /    越过出口"
 if f.d>=17700 and f.difficulty!=2:
  var dy=m.height_goal(f.d+160.)-f.pos.y
  if absf(dy)<66:status="保持高度   ·   松开方向键"
  elif dy<0:status="↑  压低机头    /    俯冲穿环" if f.stage==5 else "↑  降低高度"
  elif f.stage==5:status="↓  抬头修正"
  else:status="↓  立即拉升    /    越过出口" if f.linked else "↓  拉升越过冰脊"
 if f.difficulty==0 and f.d>17700 and not f.linked:status+="    ·    辅助中"
 if limit:
  ui.txt("限高  %d m"%int(f.cap),w-46,116,19,RED if f.alarm>0 else FG,1,1)
  ui.draw_rect(Rect2(w-258,132,212,5),Color("527084"))
  ui.draw_rect(Rect2(w-258,132,212*clampf(f.pos.y/f.cap,0.,1.),5),RED if f.alarm>0 else GREEN)
  if f.alarm>0.:
   status="警戒带超限   ·   立即下降"
   ui.draw_rect(Rect2(4,4,w-8,h-8),Color(1.,.21,.09,.6+.25*sin(f.clock*16)),false,9)
   ui.draw_rect(Rect2(cx-160,182,320*minf(f.alarm,1.),7),RED)
 if f.stage==5 and f.d>20900:
  var core=m.path_at(m.CORE)-Vector3.UP*26
  if not cam.is_position_behind(core):diamond(ui,cam.unproject_position(core),35,GOLD)
 if f.stage in [4,5,6] and f.difficulty!=2:
  var target=m.height_goal(f.d+160.)
  ui.txt("引导高度    %d m"%int(target),w-48,119,19,ICE,1,1)
 if f.timer<15 and f.stage>1:ui.txt("巡逻队接近",cx,205,19,RED,.5,1)
 if f.gray>.12:ui.txt("过载   %.1f G"%f.g,cx,h*.335,30,GOLD,.5,2)
 if f.note.begins_with("检查点"):ui.txt(f.note,cx,202,18,ICE,.5,1)
 ui.panel(Rect2(cx-285,121,570,46),Color("031420cb"),ui.line,8)
 ui.txt(status,cx,151,20,RED if f.alarm>0. else FG,.5,1)
 ui.txt("推力  %d %%"%int(f.thrust*100),44,h-56,18,FG,0,1)
 ui.txt("A / D  转向     ↓  抬头     ↑  俯冲     Shift  加速",cx,h-53,17,FG,.5,1)
 ui.txt(m.LEVELS[f.difficulty]+"     /     %.0f %%"%(f.d/m.EXIT*100),w-45,h-56,17,FG,1,1)
 ui.draw_rect(Rect2(45,h-30,w-90,4),Color("6a869994"))
 ui.draw_rect(Rect2(45,h-30,(w-90)*f.d/m.EXIT,4),ICE)
 for at in [m.ENTRY,m.BRIDGE,20350.,m.CORE,m.EXIT]:
  ui.draw_circle(Vector2(45+(w-90)*at/m.EXIT,h-28),6,GOLD if at<=f.d else FG)
