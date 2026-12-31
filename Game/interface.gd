extends Control
var sim
var font=SystemFont.new()
var bold=SystemFont.new()
var heavy=SystemFont.new()
var thumb=[]
var taps={}
var clean=false
var hide_reel=false
var export_camera
var recorded_hud=false
var w=1440.
var h=900.
var amber=Color("ffbc41")
var mint=Color("86ffee")
var ink=Color("081424")
var line=Color("b9d9ff58")
var muted=Color("c6d2df")
var white=Color("f4f9ff")
var dark=Color("0b182bd9")
var bars={}
var rain=[]
var ring_ticks=[]
var frames=0

func _ready():
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 for f in [font,bold,heavy]:
  f.fallbacks=[preload("res://pc/NotoSansSC.ttf")]
  f.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Segoe UI","Arial","Noto Sans CJK SC"])
 bold.font_weight=700
 heavy.font_names=PackedStringArray(["Arial Black","Arial","Microsoft YaHei UI"])
 heavy.font_weight=900
 heavy.font_italic=true
 if export_camera:
  rain=sim.ui.rain
  return
 for i in 9:thumb.append(load("res://art/thumb%d.png"%i))
 for i in 180:rain.append(Vector2(randf(),randf()))

func txt(s,x,y,px=18,color=Color.WHITE,align=0.,weight=0,shade=true):
 var f=[font,bold,heavy][weight]
 var a=str(s)
 var q=Vector2(x-align*f.get_string_size(a,HORIZONTAL_ALIGNMENT_LEFT,-1,int(px)).x,y)
 if shade:draw_string(f,q+Vector2(1,2),a,HORIZONTAL_ALIGNMENT_LEFT,-1,int(px),Color(0,.014,.05,.54))
 draw_string(f,q,a,HORIZONTAL_ALIGNMENT_LEFT,-1,int(px),color)

func seg(a,b,c,width=1.5):
 draw_line(a,b,c,width,true)

func panel(rect,color,outline=Color.TRANSPARENT,radius=9):
 var id=[color,outline,radius]
 if not bars.has(id):
  var flat=StyleBoxFlat.new()
  flat.bg_color=color
  flat.set_corner_radius_all(radius)
  if outline.a>0:
   flat.set_border_width_all(1)
   flat.border_color=outline
  bars[id]=flat
 draw_style_box(bars[id],rect)

func button(id,label,rect,selected=false,primary=false,px=16):
 if not recorded_hud:
  taps[id]=rect
  label=sim.pc.display_text(id,label)
 var hovered=not recorded_hud and not sim.pc.active and rect.has_point(get_local_mouse_position())
 panel(rect,(Color("ffd071") if hovered else amber) if primary else (Color("614827df") if selected else Color("263953e9") if hovered else dark),amber if selected or primary else line)
 txt(label,rect.get_center().x,rect.get_center().y+px*.35,px,ink if primary else amber if selected else white,.5,1,not primary)

func scrub(x):
 if not taps.has("timeline"):return
 var track=taps.timeline
 sim.reel.seek(sim.reel.duration()*(x-track.position.x)/track.size.x)

func click(pt):
 for k in taps:
  if taps[k].has_point(pt):
   if k.begins_with("pc_"):
    sim.pc.adjust(k,-1 if pt.x<taps[k].get_center().x else 1)
   elif k=="timeline":
    sim.reel.scrubbing=true
    scrub(pt.x)
   elif k=="clean":clean=not clean
   else:sim.action(k)
   return true
 return false

func fade(top,bottom,c1,c2):
 var p=PackedVector2Array([Vector2(0,top),Vector2(w,top),Vector2(w,bottom),Vector2(0,bottom)])
 draw_polygon(p,PackedColorArray([c1,c1,c2,c2]))

func _draw():
 draw_screen()
 if not sim.ready_jet or export_camera:return
 if sim.pc.save_error:txt("进度保存失败，请检查存储空间和文件权限",w*.5,h-9,16,Color("ff9c76"),.5,1)
 if sim.pc.active and sim.pc.context_name() not in ["flight","reel","parade"]:
  sim.pc.sync_focus()
  if taps.has(sim.pc.focus):
   draw_rect(taps[sim.pc.focus].grow(3.),mint,false,3.,true)

func draw_screen():
 w=size.x
 h=size.y
 taps.clear()
 if not sim.ready_jet:return
 if export_camera:
  recorded_flight()
  return
 if sim.movie.busy or sim.movie.message!="":
  export_status()
  return
 if sim.reel.active:
  if sim.reel.original_view:
   recorded_flight()
   if hide_reel or not (sim.reel.paused or sim.reel.scrubbing or sim.reel.controls_time>0.):return
  if sim.reel.full:full_replay()
  else:highlights()
  return
 if not sim.victory.active or sim.victory.t<8.:weather_overlay(sim.clock)
 if sim.state=="menu":menu()
 elif sim.victory.active:parade_ui()
 else:flight()
 if sim.dialog!="":modal()

func weather_overlay(clock):
 if sim.world.weather!=3:return
 for pt in rain:
  var q=Vector2(fposmod(pt.x-clock*.16,1.)*w,fposmod(pt.y+clock*(.88+pt.x*.32),1.)*h)
  seg(q,q+Vector2(-6,20),Color("cdeaff67"),1)

func recorded_flight():
 recorded_hud=true
 var s=sim.reel.hud
 weather_overlay(s.clock)
 flight(s,export_camera if export_camera else sim.reel.cam)
 recorded_hud=false

func menu():
 if clean:
  button("clean","退出预览   H",Rect2(w-187,42,132,42))
  return
 var l=w*.039
 var right=w-l
 fade(0,178,Color("081528c9"),Color("08152800"))
 fade(h-342,h,Color("05101c00"),Color("040b16fd"))
 var g=Color("1022358c")
 draw_polygon(PackedVector2Array([Vector2(0,0),Vector2(w*.45,0),Vector2(w*.3,h*.56),Vector2(0,h*.74)]),PackedColorArray([g,Color.TRANSPARENT,Color.TRANSPARENT,g]))
 for i in 2:
  var p=Vector2(l+i*10.,33+i*12.)
  draw_colored_polygon(PackedVector2Array([p,p+Vector2(16,0),p+Vector2(33,19),p+Vector2(48,-2),p+Vector2(59,-2),p+Vector2(32,32)]),amber)
 txt("凌 空",l+82,70,30,white,0,1)
 txt("SKYWARD  /  II",l+175,67,19,white,0,2)
 button("honors","飞行荣誉   U",Rect2(right-692,35,137,44),sim.victory.wins>0)
 button("settings","设置    F10",Rect2(right-692,89,137,40))
 button("blur","动态模糊   "+("开" if sim.motion_blur else "关")+"   O",Rect2(right-543,89,150,40),sim.motion_blur,false,15)
 button("exit","退出游戏",Rect2(right-137,89,137,40))
 button("quality","画质  "+sim.levels[sim.quality],Rect2(right-543,35,132,44))
 button("sound","音效  "+("开" if sim.sound else "关"),Rect2(right-400,35,111,44))
 button("help","操作指南",Rect2(right-278,35,130,44))
 button("full","全屏   F11",Rect2(right-137,35,137,44))
 var y=h*.17
 var id=sim.selected
 draw_rect(Rect2(l,y-13,28,4),amber)
 txt(sim.origins[id],l+41,y-5,19,white,0,1)
 txt("%02d    /    %02d"%[id+1,sim.fleet_size()],l+138,y-4,17,amber,0,1)
 txt(sim.names[id],l-4,y+110,113,white,0,2)
 txt(sim.nick[id],l,y+160,29,white,0,1)
 txt(sim.english[id],l+148,y+157,16,amber,0,2)
 if id==4:button("sweep","V    "+("机翼收拢    极速" if sim.fold else "机翼展开    拉升"),Rect2(l,y+189,201,45),sim.fold)
 if sim.bay:
  button("bay","I   "+("关闭弹舱" if sim.bay.preview else "查看弹舱"),Rect2(l,y+184,172,45),sim.examining)
  if sim.examining:
   txt("机腹视角    /    拖动旋转 · 滚轮缩放",l,y+260,15,white,0.,1)
 var by=h-264
 button("paint",sim.paints[sim.paint]+"   ›",Rect2(l,by,144,43),sim.paint!=0)
 button("map",sim.maps[sim.region]+"   ›",Rect2(l+155,by,145,43),sim.region==1)
 button("style","飞行    "+sim.styles[sim.style]+"   ›",Rect2(l+311,by,148,43),sim.style!=0)
 if sim.mode==sim.DOGFIGHT:
  var d=sim.dog
  var x=right-618
  panel(Rect2(x,by-76,618,64),Color("081629ec"),line,10)
  txt("难度   "+("Y" if sim.pc.active else "T"),x+18,by-38,16,muted,0,1)
  for i in 3:
   button("rank"+str(i),d.LEVELS[i],Rect2(x+94+i*85,by-65,77,42),i==d.level)
  seg(Vector2(x+356,by-61),Vector2(x+356,by-27),line)
  txt(["侧后方起步   ·   全程引导","迎头交汇   ·   简要提示","随机方位   ·   独立操纵"][d.level],x+487,by-38,16,mint,.5,1)
  if d.level==2:
   panel(Rect2(l+470,by,179,43),dark,line)
   txt("手动操纵",l+559,by+28,16,muted,.5,1)
  else:
   var strength=["强","轻"][d.level] if d.assist else "关"
   button("assist",("转向辅助   " if sim.pc.active else "G   转向辅助   ")+strength,Rect2(l+470,by,179,43),d.assist)
 else:button("departure","T    "+("跑道起飞" if sim.runway_start else "空中开局")+"    ⇄",Rect2(l+470,by,179,43),sim.runway_start)
 txt("右摇杆旋转  /  扳机缩放" if sim.pc.active else "拖动旋转  /  滚轮缩放",right-416,by+28,14,white,1,1)
 button("spin","自动环绕",Rect2(right-397,by,121,43),sim.auto_spin)
 button("reset","复位  0",Rect2(right-265,by,121,43))
 button("clean","纯净预览  H",Rect2(right-133,by,133,43))
 seg(Vector2(l,by+66),Vector2(right,by+66),line,1)
 var width=(right-l-368)/sim.fleet_size()
 for i in sim.fleet_size():
  var r=Rect2(l+i*width,h-171,width-10,127)
  taps["pick"+str(i)]=r
  panel(r,Color("58401fc9") if i==id else Color("273b50f1") if r.has_point(get_local_mouse_position()) else Color("182537ce"),amber if i==id else line,10)
  var mid=r.get_center().x
  var tw=minf(width-14,160.)
  draw_texture_rect(thumb[i],Rect2(mid-tw*.5,r.position.y+47-tw*.25,tw,tw*.5),false)
  txt(sim.names[i],mid,h-62,21,amber if i==id else white,.5,2)
  if i==id:draw_rect(Rect2(mid-17,h-47,34,3),amber)
 for i in sim.modes.size():
  button("mode"+str(i),sim.modes[i],Rect2(right-350+i*89,h-171,83,45),i==sim.mode,false,15)
 var start="进入跑道     ››" if sim.runway_start else "开始飞行     ››"
 if sim.mode==sim.DOGFIGHT:
  start="开始狗斗     ››"
  txt(sim.dog.LEVELS[sim.dog.level]+"    /    "+sim.names[id]+"   VS   "+("J-20" if id==6 else "F-35"),right,h-181,15,mint,1,1)
 elif sim.mode==2:txt("新手推荐     /     三波空中对战",right,h-181,15,mint,1,1)
 button("start",start,Rect2(right-350,h-115,350,71),false,true,26)

func runway_hud(s):
 var d=s.departure
 var airborne=d.phase==sim.Departure.Phase.CLIMB
 var ready=s.speed>=sim.Departure.READY
 var accent=mint if ready else amber
 var center=w*.5
 var y=h*.142
 var label="已离地   /   自动收起起落架" if airborne else "按住 ↓ 抬头起飞" if ready else "按住 W 加速滑跑"
 if not airborne and (s.braking if recorded_hud else sim.key(KEY_S)>0.):
  label="刹车中" if s.speed>0. else "已停稳   /   松开 S 并按 W"
  accent=amber
 if airborne and not s.jet.get_node("Gear").visible:label="起落架已收起   /   正在爬升"
 if sim.pc.active and not airborne:label="下拉左摇杆起飞" if ready else "按住 RT 加速滑跑"
 panel(Rect2(center-248,y-30,496,81),Color("071729df"),Color("82bdd571"),10)
 txt(label,center,y,21,accent,.5,1)
 var progress=clampf(d.height/128.,0.,1.) if airborne else clampf(s.speed/sim.Departure.READY,0.,1.)
 draw_rect(Rect2(center-219,y+14,438,5),Color("5f7083"))
 draw_rect(Rect2(center-219,y+14,438*progress,5),accent)
 txt("离地高度   %d m"%int(d.height) if airborne else "滑跑速度   %d km/h"%int(s.speed*3.6),center-218,y+40,15,white,0.,1)
 var end_color=Color("ff8568") if d.runway_left<440 and not airborne else muted
 txt("爬升辅助   %d %%"%int(progress*100) if airborne else "剩余跑道   %d m"%int(d.runway_left),center+218,y+40,15,end_color,1.,1)
 if s.view==2:
  var advice="W 加速   ·   ↓ 抬头   ·   S 刹车" if not sim.pc.active else "RT 加速   ·   下拉左摇杆抬头   ·   LT 刹车"
  if airborne:advice="松开操纵，保持平稳爬升"
  txt(advice,center,y+83,16,white,.5,1)
  if not airborne and absf(s.pos.x)>15.:
   txt("偏离中心线  ·  按 "+("A 向左" if s.pos.x>0 else "D 向右"),center,h*.29,21,Color("ff9966"),.5,1)
  return
 var steps=["滑跑","抬头","爬升"]
 var step=2 if airborne else 1 if ready else 0
 for i in 3:
  var x=center-136+i*136
  var col=mint if i<step else amber if step==i else muted
  panel(Rect2(x-62,h-121,124,37),dark,col if i==step else line,6)
  txt(("✓" if i<step else "0"+str(i+1))+"   "+steps[i],x,h-96,15,col,.5,1)
 var hint="松开 ↓ 保持平稳爬升     C 切换视角" if airborne else "W 加速      S 刹车      A / D 调整方向      ↓ 抬头      C 视角"
 if sim.pc.active:hint="RT 加速    LT 刹车    左摇杆操纵    Y 切换视角"
 panel(Rect2(center-305,h-75,610,43),dark,line,7)
 txt(hint,center,h-47,17,white,.5,1)
 txt("推力  %d %%"%int(s.thrust*100),46,h-65,17,white,0.,1)
 for i in 20:draw_rect(Rect2(46+i*9,h-48,6,13),amber if i<20*s.thrust else line)
 txt(sim.views[s.view]+"   /   RWY 36",w-45,h-45,18,white,1,1)
 if not airborne and absf(s.pos.x)>15.:
  txt("偏离中心线  ·  按 "+("A 向左" if s.pos.x>0 else "D 向右"),center,h*.27,21,Color("ff9966"),.5,1)

func flight(s=sim,cam=sim.camera):
 var on_runway=s.departure.phase!=sim.Departure.Phase.AIR
 var c=size*.5
 if s.stunt and s.view not in [2,3]:
  var k=s.slow
  draw_rect(Rect2(0,0,w,h*.077*k),ink)
  draw_rect(Rect2(0,h*(1.-.077*k),w,h*.077*k),ink)
  draw_rect(Rect2(0,h*(1.-.077*k),w*s.stunt_t,3),amber)
  txt("S L O W    M O T I O N      /      %.2f ×"%s.time_scale,w*.05,h*.76,19,amber,0,1)
  txt("FALLING LEAF" if s.stunt=="落叶飘" else "COBRA",w*.05,h*.84,67,white,0,2)
  txt(s.stunt+"机动",w*.05,h*.89,23,white,0,1)
  txt("%04d  KM/H"%int(s.speed*3.6),w*.95,h*.88,20,mint,1,1)
  if s.stunt=="落叶飘":
   for i in 72:
    var f=fposmod(i*.618+s.stunt_t*(.82+(i%5)*.14),1.)
    var a=i*2.39+s.stunt_t*3
    var x=w*(.5+(1 if i%2 else -1)*(.19+.345*fposmod(i*.732,1.))+.039*sin(a+5*f))
    var q=Vector2(x,h*(1.04-1.15*f))
    var col=Color(amber if i%3 else mint,sin(f*PI)*k*.78)
    draw_colored_polygon(PackedVector2Array([q,q+Vector2(5,6).rotated(a),q+Vector2(-1,12).rotated(a)]),col)
  if s.game.warn>0 or s.game.incoming>0:txt("敌机警报",w*.5,h*.06,18,amber,.5,1)

  return
 if s.boost>.12:
  var speed_ink=Color(.8,.95,1.,s.boost*.3)
  for i in 62:
   var theta=i*2.39996
   var ray=Vector2(cos(theta)*w,sin(theta)*h)
   var r=.26+fposmod(.618*i+s.clock*1.55,1.)*.49
   seg(c+ray*r,c+ray*(r+.047*s.boost),speed_ink,1.35)
 var cockpit=s.view==2
 var forward=s.view in [0,1,2,3]
 var col=Color("92ffb6") if cockpit else white
 fade(0,139,Color("07172aa3"),Color("07172a00"))
 fade(h-167,h,Color("07172a00"),Color("07172a98"))
 txt(sim.names[sim.selected],w*.034,54,27,white,0,2)
 txt(sim.modes[sim.mode],w*.034+139,53,17,white,0,1)
 if sim.mode==sim.DOGFIGHT:
  dogfight_ui(s,cam)
  return
 button("view",sim.views[s.view]+"  C",Rect2(w-423,22,150,43))
 button("sound","音效 "+("开" if s.sound else "关"),Rect2(w-263,22,91,43))
 button("pause","暂停  Esc",Rect2(w-162,22,118,43))
 if sim.selected==4:button("sweep","V  "+("机翼收拢" if s.fold else "机翼展开"),Rect2(w-182,79,138,41),s.fold)
 var yaw=rad_to_deg(s.yaw)
 for i in range(floori(yaw/5)-8,floori(yaw/5)+9):
  var dx=(i*5-yaw)*6
  if absf(dx)<42:continue
  seg(Vector2(c.x+dx,60),Vector2(c.x+dx,54 if i%3 else 48),white,1.5)
  if i%3==0:txt("%03d"%posmod(i*5,360),c.x+dx,40,14,white,.5,1)
 panel(Rect2(c.x-36,22,72,39),dark,line,6)
 txt("%03d°"%sim.heading(s.yaw),c.x,49,21,white,.5,1)
 draw_colored_polygon(PackedVector2Array([Vector2(c.x-5,65),Vector2(c.x,72),Vector2(c.x+5,65)]),amber)
 if on_runway:runway_hud(s)
 elif sim.mode==1:
  txt("光环   %02d / 12       "%s.gate+s.stamp(s.elapsed),c.x,102,19,amber,.5,1)
  marker(cam,s.pos,sim.world.routes[s.gate],amber,"",false)
 else:arcade_ui(s,cam)
 if forward and (not cockpit or s.look.length()<.25):
  var v=c.y-h*.04 if cockpit else c.y
  if s.view<2:v-=h*(.107 if s.view==1 else .073)/tan(deg_to_rad(cam.fov*.5))
  var q=Vector2(c.x,v)
  for side in [-1,1]:
   var x=c.x+side*(h*.132 if cockpit else w*.383)
   var value=int(s.speed*3.6 if side<0 else s.pos.y)
   var panel_rect=Rect2(x-43,v-20,86,40)
   panel(panel_rect,Color("071e269f") if cockpit else dark,col if cockpit else line,3)
   txt(value,x,v+9,22,col,.5,1)
   txt("KM/H" if side<0 else "ALT  M",x,v-29,13,col,.5,1)
   for j in range(-5,6):
    var py=v+j*12+fmod(value,20.)*.6
    seg(Vector2(x-side*49,py),Vector2(x-side*(64 if j%3==0 else 57),py),col,1.5)
   seg(q+Vector2(side*43,0),q+Vector2(side*16,0),col,2)
   seg(q+Vector2(side*16,0),q+Vector2(side*10,7),col,2)
  draw_circle(q,3,col)
  if cockpit:
   draw_set_transform(q,-s.bank-s.roll_angle-s.leaf_roll)
   for j in range(-2,3):
    var y=j*37+fmod((s.pitch+s.lift)*380,37)
    if absf(y)<12:continue
    for side in [-1,1]:seg(Vector2(side*30,y),Vector2(side*59,y),col,1)
   draw_set_transform(Vector2.ZERO)
 if on_runway:return
 if s.pos.y-sim.world.floor_y(s.pos)<116:txt("低空  ·  拉起",c.x,h*.31,25,Color("ff6656"),.5,1)
 if s.stunt:
  var by=h*.23
  panel(Rect2(c.x-134,by-26,268,42),dark,line,8)
  txt(s.stunt+"   /   慢动作  %.2f ×"%s.time_scale,c.x,by+1,17,amber,.5,1)
  draw_rect(Rect2(c.x-124,by+11,248*s.stunt_t,2),mint)
 if s.notice_time>0 and not s.stunt:txt(s.notice,c.x,h*.19,23,amber,.5,1)
 if cockpit:
  if s.elapsed<5. and sim.mode==0:
   var controls="左摇杆  操纵     RT / LT  加减速     Y  视角" if sim.pc.active else "W S  变速     A D  转向     ↓ ↑  抬头 / 低头     C  视角"
   panel(Rect2(c.x-221,129,442,35),Color("07152789"),Color.TRANSPARENT,7)
   txt(controls,c.x,153,16,white,.5,1)
  if not recorded_hud:
   button("left","Z  左滚",Rect2(32,h-49,94,34),false,false,14)
   button("right","X  右滚",Rect2(133,h-49,94,34),false,false,14)
   button("cobra","B  眼镜蛇" if s.rest[0]<=0 else "冷却  %ds"%ceili(s.rest[0]),Rect2(w-255,h-49,108,34),false,false,14)
   button("leaf","N  落叶飘" if s.rest[1]<=0 else "冷却  %ds"%ceili(s.rest[1]),Rect2(w-140,h-49,108,34),false,false,14)
  return
 button("left","Z   左滚",Rect2(44,h-152,103,45))
 button("right","X   右滚",Rect2(156,h-152,103,45))
 for i in 2:
  var cap=("B   眼镜蛇" if i==0 else "N   落叶飘") if s.rest[i]<=0 else "冷却  %ds"%ceili(s.rest[i])
  button("cobra" if i==0 else "leaf",cap,Rect2(w-183,h-148-i*54,141,45),i==0 and s.rest[i]<=0)
 txt("推力   %d %%"%int(100*s.thrust) if s.boost<.4 else "极速  /  SHIFT",45,h-63,17,white,0,1)
 for i in 20:
  draw_rect(Rect2(46+i*9,h-49,6,13),amber if i<20*maxf(s.thrust,s.boost) else line)
 txt(sim.views[s.view]+"   /   %02d"%(s.view+1),w-46,h-45,18,white,1,1)
 var hint="W S  变速     A D  转向     ↓ ↑  抬头 / 低头     右键拖动  环顾     C  视角"
 if sim.mode!=1 and s.elapsed>8:hint="J  "+("练习水晶" if sim.mode==0 else "切换锁定")+"      K  发射      L  直射      G  脉冲机炮      "+("F  护盾" if sim.mode==2 else "Shift  极速")
 if sim.pc.active:
  hint="左摇杆  操纵     RT / LT  加减速     LB / RB  横滚     Y  视角"
  if sim.mode==2 and s.elapsed>6.:hint="X  锁定     A  发射     B  护盾     按右摇杆  机炮"
 if not s.stunt:
  var y=h-42
  panel(Rect2(c.x-316,y-24,632,35),Color("07152789"),Color.TRANSPARENT,7)
  txt(hint,c.x,y,16,white,.5,1)
 if s.roll:
  draw_arc(Vector2(c.x,h*.74),27,-PI/2,s.spin_time*TAU-PI/2,42,mint,3,true)
  txt("横滚",c.x,h*.74+5,14,mint,.5,1)


func marker(cam,origin,point,color,label,bracket=true):
 var pt=cam.unproject_position(point)
 var dist=point.distance_to(origin)
 var behind=cam.is_position_behind(point)
 var lim=Rect2(62,126,w-124,h-321)
 if behind or not lim.has_point(pt):
  var v=pt-size*.5
  if behind:v=-v
  if v.length()<.1:v=Vector2.RIGHT
  var end=size*.5+v/maxf(absf(v.x)/(w*.43),absf(v.y)/(h*.26))
  var n=v.normalized()
  draw_colored_polygon(PackedVector2Array([end+n*14,end-n*9+n.orthogonal()*10,end-n*9-n.orthogonal()*10]),color)
  return
 if bracket:
  var r=clampf(22000./maxf(1,dist),22,52)
  for sx in [-1,1]:
   for sy in [-1,1]:
    var e=pt+Vector2(sx*r,sy*r)
    seg(e,e-Vector2(sx*14,0),color,2.4)
    seg(e,e-Vector2(0,sy*14),color,2.4)
  txt(label,pt.x,pt.y-r-9,16,color,.5,1)
  txt(str(int(dist))+" m",pt.x,pt.y+r+22,15,white,.5,1)
 elif dist>430:txt("%.2f km"%(dist*.001),pt.x,maxf(145,pt.y-h*132./dist-24),18,amber,.5,1)

func arcade_ui(s,cam):
 var a=s.game
 for j in a.targets.size():
  var e=a.targets[j]
  var col=mint if j==a.lock else white if a.practice else Color("ff7767")
  var caption="水晶" if a.practice else sim.names[e.model]
  if j==a.lock:caption="已选中" if a.practice else "锁定  "+caption
  marker(cam,s.pos,e.o.position,col,caption)
 panel(Rect2(44,86,215,107),Color("071627bc"),line)
 txt(("水晶  ◆  %02d"%a.count if a.refill<=0 else "补充中  %d s"%ceili(a.refill)) if a.practice else "机体   "+str(a.hp)+"  /  5",60,115,16,mint,0,1)
 txt("导弹    %02d"%a.ammo,60,148,16,white,0,1)
 if s.bay and s.bay.amount>0.:
  var state="开舱中" if s.bay.requested else "已展开" if s.bay.hold>0. else "合舱中"
  panel(Rect2(44,201,215,36),Color("071627da"),line)
  txt("内置弹舱   "+state,60,225,15,mint,0,1)
  draw_rect(Rect2(189,216,54,5),line)
  draw_rect(Rect2(189,216,54*s.bay.amount,5),amber)
 for i in sim.crew.size():
  draw_rect(Rect2(146+i*16,135,12,13),amber if i<a.ammo else line)
 txt("冷却" if a.jam else "机炮",60,177,16,white,0,1)
 draw_rect(Rect2(115,166,120,9),line)
 draw_rect(Rect2(115,166,120*a.heat,9),Color("ff5757") if a.jam else mint)
 if not a.practice:
  txt("第 %d / 3 波    击落 %d / 9"%[a.wave,a.count],w*.5,105,19,amber,.5,1)
  if a.warn>0 or a.incoming>0:
   panel(Rect2(w*.5-108,120,216,41),Color("ca3037ed") if sin(s.clock*20)>0 else Color("7e1624db"))
   txt("敌机已锁定你" if a.warn>0 else "导弹来袭",w*.5,148,19,white,.5,1)
  txt("护盾生效" if a.shield>0 else "护盾冷却  %ds"%ceili(a.cooldown) if a.cooldown>0 else "F   护盾就绪",49,262 if s.bay and s.bay.amount>0. else 219,17,mint,0,1)
  if a.shield>0:draw_rect(Rect2(6,6,w-12,h-12),mint,false,8.)

func pc_options():
 var pc=sim.pc
 var cx=w*.5
 var x=cx-487.
 var y=h*.5-318.
 panel(Rect2(x,y,974,636),Color("091829fd"),line,17)
 draw_rect(Rect2(x+40,y+38,6,29),amber)
 txt("游戏设置",x+61,y+65,30,white,0,1)
 txt("方向键调整   /   点击选项左侧减少，右侧增加",x+928,y+61,16,muted,1)
 var cap=pc.CAPS[pc.cap]
 var rows=[
  ["pc_quality","画质",sim.levels[sim.quality]],
  ["pc_full","显示模式","全屏" if sim.get_window().mode==Window.MODE_FULLSCREEN else "窗口"],
  ["pc_fps","帧率上限",str(cap)+" FPS" if cap else "不限"],
  ["pc_blur","动态模糊","开" if sim.motion_blur else "关"],
  ["pc_volume","主音量",str(pc.volume*10)+" %"],
  ["pc_dead","摇杆死区",str(pc.deadzone*5)+" %"],
  ["pc_invert","俯仰反转","开" if pc.invert else "关"]]
 for i in rows.size():
  var row=rows[i]
  var top=y+102+i*61
  txt(row[1],x+46,top+30,18,white)
  button(row[0],"‹     "+row[2]+"     ›",Rect2(x+193,top,240,46))
 seg(Vector2(x+468,y+104),Vector2(x+468,y+508),line)
 txt("手柄操作",x+508,y+132,22,amber,0,1)
 var tips=[["方向键 / A / B","菜单选择 / 确认 / 返回"],["左 / 右摇杆","飞行 / 环顾"],["RT / LT","加速 / 减速或刹车"],["LB / RB","向左 / 向右横滚"],["按左 / 右摇杆","极速 / 连续机炮"],["X / A / B / Y","锁定 / 发射 / 护盾 / 视角"],["方向键 ↑ ↓ ← →","特技 / 特技 / 收翼 / 直射"],["菜单键 / 视图键","暂停 / 跳过归航"]]
 for i in tips.size():
  var top=y+180+i*45
  txt(tips[i][0],x+508,top,15,mint,0,1)
  txt(tips[i][1],x+928,top,16,white,1)
 seg(Vector2(x+43,y+538),Vector2(x+931,y+538),line)
 txt("调整后自动保存",x+45,y+591,16,muted)
 button("dismiss","返回   "+("B" if pc.active else "Esc"),Rect2(x+644,y+557,286,54),false,true,19)

func modal():
 taps.clear()
 if sim.dialog in ["settings","confirm_exit"]:
  draw_rect(Rect2(0,0,w,h),Color("02080fbb"))
  if sim.dialog=="settings":pc_options()
  else:
   panel(Rect2(w*.5-250,h*.5-110,500,220),Color("091829fc"),line,16)
   txt("退出游戏？",w*.5,h*.5-33,27,white,.5,1)
   button("cancel_exit","取消",Rect2(w*.5-207,h*.5+15,198,54),false,true,18)
   button("quit","保存并退出",Rect2(w*.5+9,h*.5+15,198,54),false,false,18)
  return
 var s=sim
 var cx=w*.5
 var cy=h*.5
 var helper=s.dialog=="help"
 var height=692 if helper else 421
 var top=cy-height*.5
 draw_rect(Rect2(0,0,w,h),Color("040913b3"))
 panel(Rect2(cx-274,top,548,height),Color("101d2efc"),line,16)
 if s.dialog=="honors":honors();return
 var title="操作指南" if helper else "飞行暂停" if s.dialog=="pause" else s.result
 draw_rect(Rect2(cx-237,top+37,6,26),amber)
 txt(title,cx-217,top+60,29,white,0,1)
 if helper:
  var list=[["机库切换起点 / 跑道刹车","T   /   S"],["变速 / 极速","W  S   /   Shift"],["左右转向 / 微调","A  D   /   Q  E"],["抬头 / 低头 / 回平","↓   ↑   /   空格"],["左右横滚（按住连续滚）","Z   X"],["眼镜蛇 / 落叶飘","B   N"],["切换视角 / 直接选择","C    /    1 – 6"],["环顾 / 操纵","右键拖动 / 左键拖动"],["机库弹舱 / F-14 机翼","I   /   V"],["练习水晶 / 对战锁定","J"],["发射 / 直射 / 脉冲机炮","K   L   G"],["对战护盾","F"],["重飞 / 暂停","R    /    Esc"],["音效 / 全屏","M    /    F11"]]
  if s.mode==s.DOGFIGHT:
   list=[["操纵 / 左右转向","移动鼠标  /  A  D"],["抬头 / 低头 / 微调","↓   ↑   /   Q  E"],["油门 / 加力 / 减速板","W  S   /   Shift   /   Ctrl"],["机炮 / 导弹","左键 G   /   右键 K"],["切换自动锁定","R   /   J   /   Tab"],["干扰弹（导弹接近时释放）","X   /   F"],["跟踪敌机 / 回头","按住空格  /  B"],["环顾 / 缩放 / 视角","按住 C 移动鼠标 / 滚轮 / V"],["急转弯 / 桶滚","1   /   2"],["英麦曼 / 破 S / 剪刀机动","3   /   4   /   5"],["指定机动方向","按住 A 或 D 再按数字"],["中止机动","再次按数字或手动操纵"],["导弹锁定","侧后方对准 · 340–3200 米"],["暂停 / 重新飞行","Esc   /   暂停菜单"]]
   if s.pc.active:
    list=[["操纵 / 环顾","左摇杆 / 右摇杆"],["加速 / 减速","RT / LT"],["加力","按左摇杆"],["机炮 / 导弹","按右摇杆 / A"],["切换锁定 / 干扰弹","X / B"],["跟踪目标 / 视角","按住视图键 / Y"],["急转","LB / RB"],["桶滚 / 剪刀机动","方向键 ← / →"],["英麦曼 / 破 S","方向键 ↑ / ↓"],["中止机动","手动操纵或再按机动键"],["导弹锁定","侧后方对准 · 340–3200 米"],["机库切换难度","Y"],["机库转向辅助","方向键选择 / A 确认"],["暂停 / 重新飞行","菜单键 / 暂停菜单"]]
  for i in list.size():
   var y=top+104+i*35
   txt(list[i][0],cx-230,y,17,white)
   txt(list[i][1],cx+230,y,17,mint,1,1)
   seg(Vector2(cx-230,y+12),Vector2(cx+230,y+12),line,1.)
  button("dismiss","返回",Rect2(cx-232,top+608,464,54),false,true,19)
  return
 txt(s.names[s.selected]+"     /     "+s.modes[s.mode]+"     /     "+s.stamp(s.elapsed),cx-232,top+110,18,muted)
 if s.mode==2:txt("击落 %d / 9"%s.game.count,cx+233,top+110,16,mint,1)
 if s.mode==1:txt("%d / 12"%s.gate,cx+233,top+110,16,mint,1)
 var rows=[["resume","继续飞行"],["help","操作指南"],["start","重新飞行"],["back","返回机库"]] if s.dialog=="pause" else [["start","重新飞行"],["back","返回机库"]]
 if s.victory.active:rows=[["resume","继续归航"],["skip","跳过演出"],["start","再战一次"],["back","返回机库"]]
 if s.dialog=="pause":button("settings","设置",Rect2(cx+110,top+25,123,44))
 if s.dialog=="end":
  var message="最佳用时    "+s.stamp(s.best) if s.mode==1 and s.best>0 else "本次飞行结束"
  if s.mode==s.DOGFIGHT:message=s.dog.result_detail if s.dog.result_detail!="" else "注意高度 · 尝试提前拉起"
  if s.departing():message="沿中心线滑跑，提示变绿后按住 ↓ 起飞"
  if s.mode==s.DOGFIGHT and not s.reel.clips.is_empty():txt(message,cx+232,top+110,14,mint,1)
  if s.reel.available():
   button("recording","观看完整录像    F",Rect2(cx-232,top+142,300,52),true)
   button("export_full","导出完整录像",Rect2(cx+80,top+142,152,52))
  if not s.reel.clips.is_empty():
   button("replay","重看精彩瞬间    H",Rect2(cx-232,top+205,300,52))
   button("export_clips","导出精彩瞬间",Rect2(cx+80,top+205,152,52))
  else:txt(message,cx,top+234,19,amber,.5,1)
 for i in rows.size():
  button(rows[i][0],rows[i][1],Rect2(cx-232,top+142+(4-rows.size()+i)*63,464,52),false,i==0,19)



func insignia(pos,r,col):
 var points=PackedVector2Array()
 for i in 10:
  points.append(pos+Vector2.from_angle(i*PI*.2-PI*.5)*r*(1. if i%2==0 else .45))
 draw_colored_polygon(points,col)

func honors():
 var v=sim.victory
 var cx=w*.5
 var top=h*.5-295
 var count=0
 for i in 8:
  if v.roster_mask&(1<<i):count+=1
 panel(Rect2(cx-344,top,688,590),Color("0c192dfb"),line,18)
 insignia(Vector2(cx-285,top+59),24,amber)
 txt("飞行荣誉",cx-247,top+70,29,white,0,1)
 txt("胜场  %02d    /    连胜  %02d"%[v.wins,v.streak],cx+302,top+66,17,amber,1,1)
 var how=["首次赢得对战","机体完好通关","连续赢得三场对战","在夜航环境中获胜","八款基础机型各获胜一次"]
 for i in 5:
  var y=top+132+i*57
  var done=v.unlocked(i)
  seg(Vector2(cx-300,y-33),Vector2(cx+300,y-33),line,1)
  insignia(Vector2(cx-280,y-5),11,amber if done else Color("455970"))
  txt(v.TITLES[i] if i<4 or done else "神秘机型",cx-249,y,19,white,0,1)
  txt(how[i],cx-49,y,16,muted)
  txt("已获得" if done else "未解锁",cx+297,y,16,mint if done else muted,1,1)
 txt("机型胜场    %d / 8"%count,cx-297,top+417,15,muted)
 for i in 8:
  var ok=v.roster_mask&(1<<i)
  var x=cx-300+i*76
  panel(Rect2(x,top+433,69,35),Color("244138" if ok else "19293d"),mint if ok else line,6)
  txt(sim.names[i],x+34,top+456,14,mint if ok else muted,.5,1)
 button("dismiss","返回机库",Rect2(cx-300,top+496,600,55),false,true,18)

func parade_ui():
 var v=sim.victory
 var t=v.t
 var mid=w*.5
 var first=sim.view in [2,3]
 var k=smoothstep(0.,1.,t)
 var bar=h*.076*k
 fade(0,h*.31,Color("041329b5"),Color("08101a00"))
 fade(h*.67,h,Color("08101a00"),Color("030e21bf"))
 if v.summary:
  var l=w-552
  var y=(h-654)*.5
  panel(Rect2(l,y,488,654),Color("09182aed"),Color("ffca7c8d"),18)
  var x=l+244
  for i in 5:insignia(Vector2(x+(i-2)*43,y+56),17 if i!=2 else 22,amber)
  txt("空中王牌",x,y+131,47,white,.5,1)
  txt("A C E   O F   T H E   S K Y",x,y+165,17,amber,.5,2)
  seg(Vector2(l+38,y+194),Vector2(l+450,y+194),line)
  for j in 4:
   var row=y+235+39*j
   txt(["驾驶机型","击落数量","作战用时","剩余机体"][j],l+40,row,17,muted)
   txt([sim.names[sim.selected],"%d / 9"%v.score,sim.stamp(v.saved_time),"%d %%"%(v.hp*20)][j],l+248,row,20,white,1,1)
  seg(Vector2(l+280,y+215),Vector2(l+280,y+359),line)
  txt(v.rank,l+366,y+311,95,amber,.5,2)
  txt("综合评级",l+365,y+350,17,muted,.5,1)
  seg(Vector2(l+38,y+381),Vector2(l+450,y+381),line)
  txt("新获奖励" if not v.earned.is_empty() else "英雄归航",x,y+415,16,amber,.5,1)
  if v.earned.is_empty():
   txt("胜场 %02d   ·   当前连胜 %02d"%( [v.wins,v.streak] ),x,y+452,20,white,.5,1)
  else:
   txt("  ·  ".join(v.earned.slice(0,2)),x,y+448,20,mint,.5,1)
   if v.earned.size()>2:txt("  ·  ".join(v.earned.slice(2)),x,y+475,16,mint,.5,1)
  button("continue","继续飞行     Enter",Rect2(l+39,y+499,410,57),false,true,19)
  button("back","返回机库    Esc",Rect2(l+39,y+570,201,49))
  button("start","再战一次    R",Rect2(l+248,y+570,201,49))
  if sim.reel.available():
   button("recording","观看完整录像    F",Rect2(64,54,224,47),true)
   button("export_full","导出完整录像",Rect2(300,54,149,47))
  if not sim.reel.clips.is_empty():
   button("replay","重看精彩瞬间    H",Rect2(64,112,224,47))
   button("export_clips","导出精彩瞬间",Rect2(300,112,149,47))
  txt("W E L C O M E    H O M E",66,h-112,17,amber,0,1)
  txt("英雄归航",63,h-47,48,white,0,1)
  return
 draw_rect(Rect2(0,0,w,bar),Color("06101ddd"))
 draw_rect(Rect2(0,h-bar,w,bar),Color("06101ded"))
 draw_rect(Rect2(0,h-bar-3,w*t/30.,3),amber)
 txt("SKYWARD  /  II       ·       英雄归航",45,46,19,white,0,1)
 button("skip","跳过演出    Enter",Rect2(w-233,13,192,43))
 if t>.6 and t<5.3:
  var alpha=smoothstep(.6,1.26,t)*(1.-smoothstep(4.4,5.3,t))
  var y=h*.245-10*alpha
  var color=Color(amber,alpha)
  seg(Vector2(mid-225,y-70),Vector2(mid-32,y-70),color,2)
  seg(Vector2(mid+32,y-70),Vector2(mid+225,y-70),color,2)
  insignia(Vector2(mid,y-70),21,color)
  txt("MISSION ACCOMPLISHED",mid,y,51,color,.5,2)
  txt("任务完成   ·   天空属于你",mid,y+48,26,Color(white,alpha),.5,1)
 if t>=5.4 and t<11.7:
  var call="长机，干得漂亮！" if t<8.17 else "我们来接你回家了。"
  var y=h*.8
  panel(Rect2(mid-229,y-34,458,59),Color("06172ccf"),line,10)
  for j in 7:
   var amp=6.+8.*absf(sin(t*9.+j*.8))
   seg(Vector2(mid-195+5*j,y-4-amp),Vector2(mid-195+5*j,y-4+amp),mint,2.4)
  txt("僚机  02",mid-145,y+2,15,mint,0,1)
  txt(call,mid-43,y+4,21,white,0,1)
 if t>25.4:
  txt("欢 迎 回 家",mid,h*.19,30,amber,.5,1)
 if t<15.:
  txt("编队归航   /   %d 机"%int(v.squad.size()+1),mid,h-27,17,white,.5,1)
 elif t<25.:
  if not v.roll_used:
   button("left","Z   左滚",Rect2(mid-250,h-55,120,43))
   txt("胜利横滚",mid,h-27,17,amber,.5,1)
   button("right","X   右滚",Rect2(mid+130,h-55,120,43))
  else:txt(("胜利横滚    /    %.2f ×"%v.roll_scale() if v.roll_fx>0. else "胜利横滚  ·  完成"),mid,h-27,17,amber,.5,1)
 else:txt("W E L C O M E    H O M E",mid,h-27,19,amber,.5,1)
 txt("夜航  ·  极光之夜" if v.night else sim.names[sim.selected]+"    /    "+sim.views[sim.view],44,h-27,17,muted,0,1)
 txt("右键环顾" if first else "C   切换视角",w-45,h-27,16,white,1,1)


func export_status():
 var m=sim.movie
 var cx=w*.5
 var y=h*.5-132.
 draw_rect(Rect2(0,0,w,h),Color("03091282"))
 panel(Rect2(cx-294,y,588,264),Color("09182afa"),line,16)
 var status="正在导出" if m.busy else "已导出" if m.path!="" else "未能导出"
 txt(status+" · "+m.title,cx-254,y+57,25,white,0,1)
 txt("MP4   /   720p   /   30 fps",cx+254,y+54,15,mint,1,1)
 if m.busy:
  txt("最小化将暂停导出，恢复窗口后继续。" if m.progress<1. else "正在保存视频…",cx-254,y+108,17,muted)
  txt("%d%%"%floori(m.progress*100.),cx+254,y+108,21,amber,1,1)
  draw_rect(Rect2(cx-254,y+131,508,6),Color("42556a"))
  draw_rect(Rect2(cx-254,y+131,508*m.progress,6),amber)
  button("cancel_export","取消导出    Esc",Rect2(cx-104,y+175,208,51))
 else:
  txt(m.message,cx,y+108,18,white,.5)
  if m.path!="":
   txt(m.path.get_file(),cx,y+143,16,muted,.5)
   button("show_export","打开文件夹",Rect2(cx-253,y+175,245,51),false,true,18)
  button("dismiss_export","返回结算    Enter",Rect2(cx+8 if m.path!="" else cx-122,y+175,245,51))

func full_replay():
 var r=sim.reel
 if hide_reel and not r.paused:return
 var left=w*.046
 var right=w-left
 var cx=w*.5
 var frame=r.shown
 var total=r.duration()
 var wave="跑道起飞" if frame.wave==0 else "第 %d 波"%frame.wave
 if r.original_view:
  fade(h-200,h,Color("030d1b00"),Color("030d1bfd"))
  draw_rect(Rect2(0,h-140,w,140),Color("030d1bf5"))
  button("reel_exit","返回结算    Esc",Rect2(right-178,h-58,178,44))
 else:
  fade(0,142,Color("030d1bf5"),Color("030d1b00"))
  fade(h-228,h-72,Color("030d1b00"),Color("030d1bf5"))
  draw_rect(Rect2(0,h-72,w,72),Color("030d1bf5"))
  draw_rect(Rect2(left,31,5,25),amber)
  txt("完整录像",left+18,53,24,white,0,1)
  txt(sim.names[sim.selected],left+140,52,18,amber,0,1)
  var summary="%s      /      击落  %d / 9      /      机体  %d %%"%[wave,frame.count,frame.hp*20]
  if sim.mode==sim.DOGFIGHT:summary="狗斗    /    己方  %d %%     ·     %s  %d %%"%[frame.hp*20,sim.names[sim.dog.model],frame.hud.dog.foe.hp*20]
  txt(summary,cx,52,18,white,.5,1)
  button("reel_exit","返回结算    Esc",Rect2(right-178,22,178,44))
 var y=h-87
 var track=Rect2(left,y-14,right-left,28)
 taps["timeline"]=track
 var fraction=clampf(r.phase/total,0.,1.)
 var x=lerpf(left,right,fraction)
 draw_rect(Rect2(left,y-2,right-left,4),Color("586878"))
 draw_rect(Rect2(left,y-2,x-left,4),amber)
 for event in r.events:draw_circle(Vector2(lerpf(left,right,event.stamp/total),y),4,mint)
 draw_circle(Vector2(x,y),8,amber)
 draw_circle(Vector2(x,y),4,ink)
 txt(("定位中" if r.scrubbing else "已暂停" if r.paused else "播放中")+"    "+sim.stamp(r.phase)+"   /   "+sim.stamp(total),left,y-23,18,white,0,1)
 if not r.events.is_empty():
  var note="绿色标记为终局时刻" if sim.mode==sim.DOGFIGHT else "绿色标记为击落时刻"
  txt("点击或拖动进度条    ·    "+note,right,y-23,15,muted,1)
 else:txt("点击或拖动进度条跳转",right,y-23,15,muted,1)
 if r.scrubbing or track.has_point(get_local_mouse_position()):
  var at=clampf(get_local_mouse_position().x,left,right)
  panel(Rect2(at-49,y-90,98,34),ink,amber)
  txt(sim.stamp(total*(at-left)/(right-left)),at,y-67,16,amber,.5,1)
 var row=h-58
 button("reel_prev","←    后退 5 秒",Rect2(cx-292,row,140,44))
 button("reel_pause","继续    Space" if r.paused else "暂停    Space",Rect2(cx-140,row,168,44),r.paused)
 button("reel_next","前进 5 秒    →",Rect2(cx+40,row,140,44))
 button("reel_speed",str(r.rate)+" ×",Rect2(cx+192,row,100,44),true)
 txt("Y  镜头    X  控制栏" if sim.pc.active else "C   跟拍   ·   H   隐藏控制栏" if r.original_view else "C   原视角   ·   H   隐藏界面",left,h-30,15,muted,0,1)
 if not r.original_view:txt("↑ ↓    切换倍速",right,h-30,15,muted,1,1)

func highlights():
 var r=sim.reel
 var cy=h*.5
 var cx=w*.5
 var v=r.phase/r.LENGTH
 var bar=h*.083
 var left=w*.046
 var right=w-left
 if r.flash>.004:draw_rect(Rect2(0,0,w,h),Color(1.,.82,.51,r.flash))


 if r.cut>.0:draw_rect(Rect2(0,0,w,h),Color(.009,.026,.046,r.cut))
 fade(bar,bar+130.,Color("0514227d"),Color("06101e00"))
 fade(h-bar-244.,h-bar,Color("06101d00"),Color("010c1cce"))
 draw_rect(Rect2(0,0,w,bar),Color("030912"))
 draw_rect(Rect2(0,h-bar,w,bar),Color("030912"))
 if hide_reel and not r.paused:return
 draw_circle(Vector2(left+5,bar*.5),5,Color("ff633c"))
 txt("精彩瞬间",left+24,bar*.5+8,22,white,0,1)
 txt("H I G H L I G H T S",left+139,bar*.5+6,14,amber,0,1)
 var duel=(sim.mode==sim.DOGFIGHT or r.current.type=="impact") and r.current.model>=0
 var title=sim.names[sim.selected]+"     VS     "+sim.names[r.current.model] if duel else "SKYWARD    //    "+sim.names[sim.selected]
 txt(title,cx,bar*.5+7,18,muted,.5,2)
 button("reel_exit","跳过回放   Enter",Rect2(right-190.,bar*.5-21.,190.,42.),false,false,16)
 var y=h-bar-80.
 var dx=left+(1.-smoothstep(.04,.45,r.phase))*-32.
 draw_rect(Rect2(dx,y-68,5,73),amber)
 txt("0%d   /   0%d"%( [r.index+1,r.clips.size()] ),dx+22,y-47,21,amber,0,2)
 txt(("狗斗   1 V 1" if sim.mode==sim.DOGFIGHT else "第 %d 波"%r.current.wave)+"   ·   "+r.shot_name,dx+149,y-48,16,white,0,1)
 txt(r.label,dx+20,y+2,40,white,0,1)
 txt("暂停" if r.paused else "定格" if r.rate<.001 else "%.2f ×"%r.rate,right,y-32,32,amber,1,2 if r.rate>.001 and not r.paused else 1)
 txt("比赛时间    "+sim.stamp(r.timecode),right,y+4,17,white,1.,1)
 var span=(right-left-8.*(r.clips.size()-1))/r.clips.size()
 for i in r.clips.size():
  var x=left+i*(span+8.)
  draw_rect(Rect2(x,h-bar-26.,span,4),Color("526174"))
  var done=clampf(r.index+v-i,0.,1.)
  draw_rect(Rect2(x,h-bar-26.,span*done,4),amber)
 var row_y=h-bar*.5
 button("reel_prev","‹   上一段",Rect2(cx-236,row_y-21,132,42))
 button("reel_pause","继续    Space" if r.paused else "暂停    Space",Rect2(cx-92,row_y-21,184,42),r.paused)
 button("reel_next","下一段   ›" if r.index<r.clips.size()-1 else "结束回放   ›",Rect2(cx+104,row_y-21,132,42))
 txt("X    隐藏界面" if sim.pc.active else "H    隐藏界面",left,row_y+6,15,muted,0,1)
 txt("自动剪辑    /    本局",right,row_y+6,15,muted,1,1)
 if r.paused:
  draw_circle(Vector2(cx,cy),44,Color("05162ccb"))
  for side in [-1,1]:draw_rect(Rect2(cx+side*10-4,cy-15,8,30),white)


func dogfight_ui(s,cam):
 var d=sim.dog
 var p=s.dog.player
 var enemy=s.dog.foe
 var pad=s.dog.pad if recorded_hud else sim.pc.active
 var c=size*.5
 var danger=Color("ff7865")
 var dist=p.pos.distance_to(enemy.pos)
 var locked=p.lock_time>=d.LOCK
 var tail=s.dog.tail
 var threatened=s.dog.threat.steady
 var tone=[white,amber,amber,Color("63ffad"),Color("63ffad")][tail.stage]
 var label="咬尾 · 可开火" if tail.stage==d.Pursuit.SHOT else d.Pursuit.LABELS[tail.stage]
 if tail.lost>0. and not tail.steady:label="敌机脱离"
 if threatened:
  tone=danger
  label="被咬尾"
 var status="已锁定" if locked else "锁定中" if p.lock_time else "超出射程" if dist>d.RANGE else "距离过近" if dist<340. else "转至侧后方" if enemy.forward().dot((enemy.pos-p.pos).normalized())<=.18 else "机头对准目标"
 if not p.armed:status="自动锁定关"
 if not p.missiles:status="导弹用尽"
 if p.release>0.:status="发射中"
 elif p.cooldown>0.:status="装填 %.1f s"%p.cooldown
 var accent=mint if locked else amber
 txt(d.LEVELS[s.dog.level]+"   /   1 V 1",w*.034+203,53,16,mint,0,1)
 var controls="    Y        菜单键   暂停" if pad else "    V        Esc   暂停"
 if recorded_hud:controls="    /    完整录像" if not export_camera else ""
 txt("%03d°    /    "%sim.heading(s.yaw)+sim.views[s.view]+controls,w-45,52,17,white,1,1)
 panel(Rect2(c.x-240,22,480,52),dark,line)
 seg(Vector2(c.x,32),Vector2(c.x,63),line)
 var extra=" %.1f s"%tail.streak if tail.steady else ""
 txt(label+extra,c.x-120,55,20,tone,.5,1)
 txt("导弹   /   "+status,c.x+120,54,17,accent,.5,1)
 draw_rect(Rect2(c.x-225,66,210*tail.progress,3),tone)
 draw_rect(Rect2(c.x+15,66,210*p.lock_time/d.LOCK,3),mint)
 if enemy.hp>0:
  marker(cam,p.pos,enemy.pos,tone,sim.names[d.model]+"  "+str(enemy.hp)+"/5")
  if p.rounds>0 and dist<1400. and not cam.is_position_behind(enemy.pos):
   var predict=cam.unproject_position(d.lead(p,enemy))
   draw_arc(predict,10,0.,TAU,32,amber,3. if tail.gun_ready else 2.,true)
   draw_circle(predict,2.,amber)
 # Project the bore onto the actual camera, including free look and the chase offset.
 var bore=p.pos+p.forward()*maxf(50.,dist)
 if not cam.is_position_behind(bore):
  var cross=cam.unproject_position(bore)
  for i in 4:
   var ray=Vector2.RIGHT.rotated(i*PI*.5)
   seg(cross+ray*9.,cross+ray*22.,mint,2.)
  draw_circle(cross,2.5,mint)
 panel(Rect2(44,80,202,160),dark,line)
 txt("机体",60,110,16,white,0,1)
 for i in 5:draw_rect(Rect2(118+i*23,99,19,11),mint if i<p.hp else line)
 txt("机炮    %03d      导弹   %d"%[p.rounds,p.missiles],60,143,16,white,0,1)
 txt("干扰弹   %02d"%p.flares,60,177,16,white,0,1)
 txt("%.1f s"%p.flare_time if p.flare_time>0. else "就绪",230,177,15,mint if p.flare_time==0. else amber,1,1)
 txt("能量",60,214,16,white,0,1)
 draw_rect(Rect2(116,203,112,9),line)
 draw_rect(Rect2(116,203,112*p.energy(),9),mint)
 var warning=""
 if s.dog.incoming!=null:
  var distance=s.dog.incoming.distance_to(p.pos)
  warning="导弹来袭    %d m"%int(distance)
 elif enemy.lock_time>.34 and enemy.cooldown<=0.:warning="敌机正在锁定"
 elif threatened:warning="警告  ·  敌机咬尾"
 if warning!="":
  panel(Rect2(c.x-193,83,386,41),Color("ab2826eb") if sin(s.clock*18)>0 else Color("77171cea"))
  txt(warning,c.x,111,18,white,.5,1)
 if s.notice_time>0 and s.dog.incoming==null:txt(s.notice,c.x,156,19,amber,.5,1)
 if d.clearance(p)<260.:txt("低空  ·  拉起",c.x,h*.28,24,danger,.5,1)
 elif p.speed<130.:txt("失速风险  ·  加力",c.x,h*.33,22,danger,.5,1)
 for side in [-1,1]:
  var x=c.x+side*w*.39
  panel(Rect2(x-61,c.y-28,122,62),dark,line)
  txt("%d"%int(p.speed*3.6 if side<0 else p.pos.y),x,c.y+1,25,white,.5,1)
  txt("KM/H" if side<0 else "ALT  M",x,c.y+22,13,mint,.5,1)
 var lesson=s.dog.hint if recorded_hud else d.coach.hint
 if lesson!="" and (s.notice_time<=0. or s.dog.incoming!=null) and enemy.hp>0 and p.hp>0:
  var y=h-88 if s.view!=2 else 167. if warning!="" else 111.
  panel(Rect2(c.x-218,y-26,436,52),Color("061429ed"),line)
  draw_rect(Rect2(c.x-206,y-10,4,20),tone)
  txt(lesson,c.x,y+7,19,white,.5,1)
 if s.view==2 and (s.dog.cockpit if recorded_hud else s.cockpit.visible):
  if p.move:txt(p.MOVES[p.move]+"    %d %%"%int(p.progress*100),c.x,h*.56,18,mint,.5,1)
  txt("过载   %.1f G"%p.load_g,60,270,17,amber if p.load_g>7. else white,0,1)
  return
 var center=Vector2(132,h-150)
 draw_circle(center,82,Color("061725cd"))
 for r in [40,80]:draw_arc(center,r,0.,TAU,80,line,1.5,true)
 for axis in [Vector2.RIGHT,Vector2.DOWN]:seg(center-axis*80,center+axis*80,line)
 draw_colored_polygon(PackedVector2Array([center+Vector2.UP*10,center+Vector2(-6,6),center+Vector2(6,6)]),mint)
 for point in [enemy.pos,s.dog.incoming]:
  if point==null:continue
  var local=Basis(Vector3.UP,p.yaw)*(point-p.pos)
  var dir=Vector2(local.x,local.z).normalized()
  var spot=center+dir*clampf(local.length()*.042,17.,74.)
  if point==enemy.pos:
   draw_circle(spot,5,danger)
   txt("+" if local.y>0 else "−",spot.x+10,spot.y+6,16,white,.5,1)
  else:
   draw_circle(spot,5,amber)
   draw_arc(spot,9,0.,TAU,24,amber,2.)
 if s.dog.level<2:
  var rate=tail.closing
  txt(("接近" if rate>0 else "远离")+"  %d m/s"%int(absf(rate)),center.x,h-247,15,amber if rate>85 and dist<750 else white,.5,1)
 txt("%d m   /   ΔH %+d"%[int(dist),int(enemy.pos.y-p.pos.y)],center.x,h-40,15,white,.5,1)
 panel(Rect2(w-243,h-144,199,100),dark,line)
 txt("过载       %.1f G"%p.load_g,w-222,h-111,17,amber if p.load_g>7. else white,0,1)
 txt("加力" if s.boost>.35 else "推力     %d %%"%int(s.thrust*100),w-222,h-79,17,mint,0,1)
 draw_rect(Rect2(w-222,h-64,156,5),line)
 draw_rect(Rect2(w-222,h-64,156*maxf(s.thrust,s.boost),5),amber)
 if p.move:
  txt(p.MOVES[p.move]+"     %d %%"%int(p.progress*100),c.x,h-161,18,mint,.5,1)
  draw_rect(Rect2(c.x-135,h-149,270,4),line)
  draw_rect(Rect2(c.x-135,h-149,270*p.progress,4),mint)
