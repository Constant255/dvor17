extends Control

const FACE=preload("res://art/title.ttf")
const SANS=preload("res://art/ui.ttf")
const LOGO=preload("res://art/wordmark.png")
const WHITE=Color("f4eddc")
const GREY=Color("c1bfbb")
const DARK=Color("121320")
const INK=Color("0d0d18cd")
const RED=Color("fe492b")
const GOLD=Color("ffbf57")
const SKY=Color("61e5db")
const WARM=Color("fff1bd")
const OPT=[
 ["ЧУВСТВИТЕЛЬНОСТЬ","sensitivity",.15,3.,.05],
 ["УГОЛ ОБЗОРА","fov",58.,96.,2.],
 ["ТРЯСКА КАМЕРЫ","shake",0.,1.,.1],
 ["ГРОМКОСТЬ ЭФФЕКТОВ","audio",0.,1.,.05],
 ["МУЗЫКА","music",0.,1.,.05],
 ["ОТРАЖЕНИЯ","wet"],["ПОЛНЫЙ ЭКРАН","fullscreen"],
 ["СЧЁТЧИК FPS","fps"],["ОБЛЕГЧЁННЫЙ РЕЖИМ","easy"]]
const KEYS=[["W A S D","Движение"],["ПРОБЕЛ","Прыжок / отскок от стены"],["SHIFT","Рывок в любом направлении"],["CTRL  /  C","Подкат на земле • удар вниз в воздухе"],["ЛКМ  /  ПКМ","Стрельба / прицеливание"],["F  /  СКМ","Удар кулаком / парирование"],["1  /  2  /  3","Револьвер / дробовик / винтовка"],["ESC  /  F11","Пауза / полный экран"]]

const CARDS=[preload("res://art/yard.jpg"),preload("res://art/school.jpg")]
var address=""
var g
var focus=0
var boxes=[]
var scrim
var pad=0.
var base=1.
var prev_idx=-1
var drag=false
var focus_time=0.

func init(owner_node):
 g=owner_node
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 scrim=ColorRect.new()
 scrim.mouse_filter=Control.MOUSE_FILTER_IGNORE
 scrim.show_behind_parent=true
 scrim.material=ShaderMaterial.new()
 scrim.material.shader=preload("res://art/patina.gdshader")
 add_child(scrim)
 scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func reset():
 boxes.clear()
 focus=0
 focus_time=0.
 drag=false
 queue_redraw()

func label(s,x,y,sz,c=WHITE,align=0,font=FACE,shadow=false):
 var text=str(s)
 var w=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 var p=Vector2(round(x-w*align*.5),round(y))
 if shadow:draw_string(font,p+Vector2(2,3),text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color("0a0a15dc"))
 draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func line(x,y,w,h,c):
 draw_rect(Rect2(x,y,w,h),c)

func stripe(x,y,w,h,c,slant=12.):
 draw_colored_polygon(PackedVector2Array([Vector2(x+slant,y),Vector2(x+w,y),Vector2(x+w-slant,y+h),Vector2(x,y+h)]),c)

func shade(left,right):
 var colors=PackedColorArray([left,right,right,left])
 draw_polygon(PackedVector2Array([Vector2(-pad,0),Vector2(1008,0),Vector2(920,900),Vector2(-pad,900)]),colors)
func clock(t):
 return "%02d:%02d"%[int(t/60),int(t)%60]

func _draw():
 if g==null or size.x<=0:return
 boxes.clear()
 base=min(size.x/1600.,size.y/900.)
 var margin=(size-Vector2(1600,900)*base)*.5
 pad=margin.x/base
 draw_set_transform(margin,0,Vector2.ONE*base)
 if g.state=="run":
  gameplay()
  return
 if g.state=="title":
  shade(Color("090914fa"),Color("0b0c1500"))
  draw_texture_rect(LOGO,Rect2(81,147,576,206),false)
  line(101,125,34,5,RED)
  label("МИКРОРАЙОН    /    УЛ. МИРА",154,134,18,WHITE,0,SANS)
  var best=int(g.cfg.best)
  if best>0:label("РЕКОРД    %06d"%best,103,375,18,WHITE,0,SANS)
  actions(["НАЧАТЬ БОЙ","ИГРА ПО СЕТИ","РАЗМИНКА","ПОЛИГОН","УПРАВЛЕНИЕ","НАСТРОЙКИ","ВЫХОД"],96,390,366,56)
  label("1999   /   ОКТЯБРЬ",1514,77,19,WHITE,2,SANS,true)
  line(1278,63,10,10,Color(1.,.27,.12,.65+sin(g.wall_time*3.)*.32))
  hint_keys()
  return
 line(-pad,-460,1600+pad*2,1820,Color("0c0b18a7"))
 shade(Color("0a0b16ec"),Color("0b0c1500"))
 if g.state=="maps":map_picker()
 elif g.state=="join":connection()
 elif g.state=="keys": keys()
 elif g.state=="settings": settings()
 elif g.state=="pause":
  if g.net.client:
   label("СЕТЕВАЯ ИГРА   /   МАТЧ ПРОДОЛЖАЕТСЯ",99,195,22,RED,0,SANS)
   label("МЕНЮ",90,328,117)
   actions(["ПРОДОЛЖИТЬ","УПРАВЛЕНИЕ","НАСТРОЙКИ","ОТКЛЮЧИТЬСЯ"],95,405,385,65)
   hint_keys()
   return
  label("ДВОР 17    /    "+("РАЗМИНКА" if g.practice else "ВОЛНА  %02d"%g.wave),99,195,23,RED,0,SANS)
  label("ПАУЗА",90,328,117)
  actions(["ПРОДОЛЖИТЬ","ЗАНОВО","УПРАВЛЕНИЕ","НАСТРОЙКИ","В МЕНЮ"],95,405,365,65)
  hint_keys()
 else:
  var win=g.state=="win"
  label("ДВОР 17     /     %02d   ИЗ   05"%g.wave,102,165,22,RED,0,SANS)
  label("ДВОР ТВОЙ" if win else "ВЫРУБИЛИ",98,294,116)
  label("%06d"%g.score,103,394,78,GOLD)
  label("ОЧКОВ",367,388,23,GREY,0,SANS)
  label("ВРЕМЯ      "+clock(g.match_time)+"        ВЫБИТО     %02d        ОТБИТО     %02d"%[g.kills,g.deflects],107,453,20,WHITE,0,SANS)
  actions(["ЕЩЁ РАЗ","В МЕНЮ"],101,533,359,68)
  hint_keys()

func map_picker():
 label("ДВОР 17     /     "+("РАЗМИНКА" if g.warming else "ОДИНОЧНАЯ ИГРА"),104,103,21,RED,0,SANS)
 label("ВЫБЕРИ КАРТУ",97,203,81)
 for j in 2:
  var x=100+716*j
  var y=254-8*int(focus==j)
  var hot=j==focus
  var box=Rect2(x,y,680,480)
  boxes.append(box)
  draw_rect(box,DARK)
  draw_texture_rect(CARDS[j],Rect2(x,y,680,382),false)
  if not hot:line(x,y,680,382,Color("0c0d193f"))
  line(x,y,680,5,RED if hot else Color("595865"))
  stripe(x+23,y+23,93,51,RED if hot else INK)
  label("0"+str(j+1),x+69,y+61,33,WHITE,1)
  label(["ДВОР","ЗАБРОШЕННАЯ ШКОЛА"][j],x+30,y+445,39,WHITE if hot else GREY)
  if hot:
   draw_rect(box,RED,false,4.)
   stripe(x+587,y+409,62,44,RED)
   draw_colored_polygon([Vector2(x+611,y+419),Vector2(x+627,y+431),Vector2(x+611,y+443)],WHITE)
 boxes.append(Rect2(100,779,232,58))
 stripe(100,779,232,58,RED if focus==2 else INK)
 label("НАЗАД",125,821,30)
 label("←    →     ВЫБОР          ENTER     ИГРАТЬ",1494,821,18,WHITE,2,SANS)

func connection():
 label("ДВОР 17     /     ДО 4 ИГРОКОВ",103,140,22,RED,0,SANS)
 label("ИГРА ПО СЕТИ",93,265,100)
 label("АДРЕС СЕРВЕРА",105,354,24,WHITE,0,SANS)
 line(102,375,893,84,INK)
 line(102,453,893,4,SKY)
 var cursor="▏" if fmod(g.wall_time,1.)<.59 and not g.net.pending else ""
 label(address.right(37)+cursor,122,428,30,WHITE,0,SANS)
 label("Порт по умолчанию 27717 UDP    /    Ctrl + V   вставить адрес",105,504,19,GREY,0,SANS)
 label(g.net.message,105,561,22,GOLD,0,SANS)
 actions(["ПОДКЛЮЧИТЬСЯ" if not g.net.pending else "ОТМЕНА","НАЗАД"],96,612,393,65)
 label("Карту и режим выбирает владелец сервера.",105,803,21,WHITE,0,SANS)

func hint_keys():
 key_tag(100,812,56,"↓  ↑")
 label("ВЫБОР",170,835,16,GREY,0,SANS)
 key_tag(267,812,79,"ENTER")
 label("ПРИНЯТЬ",361,835,16,GREY,0,SANS)

func key_tag(x,y,w,s):
 draw_rect(Rect2(x,y,w,33),Color("dcd9ce91"),false,1.5)
 label(s,x+w*.5,y+23,16,WHITE,1,SANS)

func actions(items,x,y,w,h):
 for j in items.size():
  var yy=y+j*h
  var hot=j==focus
  boxes.append(Rect2(x,yy,w,h-1))
  if hot:
   stripe(x-4,yy,w,h-6,RED)
   stripe(x+w-6,yy,12,h-6,RED,10.)
   stripe(x+w+10,yy,12,h-6,Color("eb492c86"),10.)
   draw_colored_polygon([Vector2(x+w-46,yy+17),Vector2(x+w-31,yy+29),Vector2(x+w-46,yy+41)],WHITE)
  label(items[j],x+(26 if hot else 12),yy+41,32 if hot else 29,WHITE if hot else GREY)
 
func keys():
 label("УПРАВЛЕНИЕ",97,147,78)
 line(102,180,794,3,RED)
 for j in KEYS.size():
  var y=239+j*54
  label(KEYS[j][0],103,y,26,WARM)
  label(KEYS[j][1],334,y-1,21,WHITE,0,SANS)
 label("Прыгай на выходе из рывка или подката, чтобы сохранить скорость.",104,689,20,SKY,0,SANS)
 label("Добивание вблизи и парирование лечат.   M   музыка   /   TAB   счёт по сети",104,723,20,WHITE,0,SANS)
 actions(["НАЗАД"],99,770,255,62)

func settings():
 label("НАСТРОЙКИ",97,132,76)
 for j in OPT.size():
  var a=OPT[j]
  var y=168+j*59
  var on=focus==j
  boxes.append(Rect2(98,y,812,57))
  if on:
   stripe(92,y,813,57,Color("ff562c29"))
   line(95,y+6,4,45,RED)
  label(a[0],118,y+39,24,WHITE if on else GREY)
  var value=g.cfg[a[1]]
  if a.size()==5:
   var t=inverse_lerp(a[2],a[3],value)
   line(515,y+26,260,5,Color("59606a"))
   line(515,y+26,t*260,5,RED)
   line(512+t*260,y+18,6,21,WHITE)
   var shown="%.2f"%value if j==0 else ("%d°"%int(value) if j==1 else "%d%%"%roundi(value*100))
   label(shown,873,y+38,24)
  else:
   label("ВКЛ" if value else "ВЫКЛ",861,y+38,24,SKY if value else GREY,2)
 if focus==8:label("Урон по игроку снижен на 40%. Снаряды летят медленнее.",108,742,19,WHITE,0,SANS)
 else:label("Изменения сохраняются при выходе из настроек.",108,742,19,GREY,0,SANS)
 var last=OPT.size()
 boxes.append(Rect2(98,773,279,62))
 stripe(98,773,279,62,RED if focus==last else INK)
 label("НАЗАД",124,817,31)
 
func adjust(direction,x=-1.):
 if focus>=OPT.size():return
 var a=OPT[focus]
 var value=g.cfg[a[1]]
 if a.size()==3 or a.size()==2:
  g.cfg[a[1]]=not value
 else:
  var v=lerpf(a[2],a[3],clampf((x-515.)/260.,0.,1.)) if x>=0 else value+a[4]*direction
  g.cfg[a[1]]=clampf(snappedf(v,a[4]),a[2],a[3])
 g.apply()

func activate():
 var s=g.state
 g.sound.fx("clack",-10.,1.51)
 if s=="title":
  if focus==0 or focus==2:
   g.warming=focus==2
   g.state="maps"
   reset()
  elif focus==1:
   g.state="join"
   address=g.net.address
   g.net.message=""
   reset()
  elif focus==3:g.start(true,"lab")
  elif focus in [4,5]:
   g.previous=s
   g.state="keys" if focus==4 else "settings"
   reset()
  else:g.get_tree().quit()
 elif s=="maps":
  if focus<2:g.start(g.warming,["yard","school"][focus])
  else:g.menu()
 elif s=="join":
  if focus==1:g.menu()
  elif g.net.pending:g.net.stop()
  else:g.net.join(address)
 elif s=="pause":
  var chosen=focus+1 if g.net.client and focus>0 else focus
  if chosen==0:g.resume()
  elif chosen==1:g.start(g.practice)
  elif chosen in [2,3]:
   g.previous=s
   g.state="keys" if chosen==2 else "settings"
   reset()
  else:g.menu()
 elif s=="settings" and focus<OPT.size():adjust(1.)
 elif s=="settings" or s=="keys":
  g.persist()
  g.state=g.previous
  reset()
 elif focus==0:g.start(g.practice)
 else:g.menu()

func command(e):
 var old=focus
 if e is InputEventKey and e.pressed:
  if g.state=="join" and not g.net.pending:
   if e.keycode==KEY_BACKSPACE:
    address=address.left(-1)
    return
   if e.ctrl_pressed and e.physical_keycode==KEY_V:
    address=DisplayServer.clipboard_get().strip_edges().left(96)
    return
   if (e.ctrl_pressed and e.physical_keycode==KEY_A) or e.keycode==KEY_DELETE:
    address=""
    return
   if e.unicode>32 and e.unicode<127 and not e.ctrl_pressed:
    address=(address+String.chr(e.unicode)).left(96)
    return
  var count=max(1,boxes.size())
  match e.keycode:
   KEY_UP:focus=posmod(focus-1,count)
   KEY_DOWN:focus=(focus+1)%count
   KEY_LEFT,KEY_RIGHT:
    if g.state=="maps":focus=1 if e.keycode==KEY_RIGHT else 0
    elif g.state=="settings":adjust(1 if e.keycode==KEY_RIGHT else -1)
   KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:
    if not e.echo:activate()
 elif e is InputEventMouseMotion or e is InputEventMouseButton:
  var xy=(e.position-size*.5)/base+Vector2(800,450)
  if e is InputEventMouseButton and not e.pressed:drag=false
  if drag and g.state=="settings":
   adjust(0,xy.x)
   return
  for j in boxes.size():
   if boxes[j].has_point(xy):
    focus=j
    if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
     if g.state=="settings" and j<5 and xy.x>460:
      drag=true
      adjust(0,xy.x)
     else: activate()
    break
 if focus!=old and g.state!="run":
  g.sound.fx("step",-18.,1.94)

func gameplay():
 var p=g.pawn
 var center=Vector2(800,450)
 var edge=pad*.83
 if p.hit>0:
  var d=Vector2(sin(p.hurt_from),-cos(p.hurt_from))
  var r=Vector2(-d.y,d.x)
  var c=Color(1.,.112,.029,p.hit*2.)
  draw_colored_polygon([center+d*151,center+d*129+r*19,center+d*129-r*19],c)
  draw_rect(Rect2(-pad,0,1600+pad*2,900),Color(.81,.031,.013,p.hit*.28))
 if g.tint_time>0:line(-pad,0,1600+pad*2,900,Color(.5,1.,.92,g.tint_time*1.3))
 if p.boost>0 and g.cfg.shake>.04:
  for j in 23:
   var angle=j*2.4+1.15
   var v=Vector2(cos(angle)*1.72,sin(angle))
   var z=interpolate_motion(g.game_time,j)
   draw_line(center+v*z,center+v*(z+70),Color(1.,.94,.8,.23*p.boost*3.*g.cfg.shake),2.)
 if p.ads>.84 and p.weapon==2:
  var c=Color(.024,.019,.029,smoothstep(.84,1.,p.ads))
  draw_arc(center,944.,0,TAU,128,c,1198.,true)
  draw_arc(center,349.,0,TAU,128,Color("182226"),14.,true)
  draw_arc(center,338.,0,TAU,128,Color("beb18e"),2.,true)
  for k in 4:
   var d=Vector2.RIGHT.rotated(k*PI*.5)
   draw_line(center+d*5.,center+d*343,c,1.9)
   draw_line(center+d*188.,center+d*343,c,7.)
   for j in range(1,7):
    var pt=center+d*28.*j
    var off=d.orthogonal()*(9 if j%2==0 else 4)
    draw_line(pt-off,pt+off,c,2.)
  draw_circle(center,3.,RED)
  label("3.4×",843,605,16,WARM,0,SANS,true)
 for m in g.marks:
  if p.eye.is_position_behind(m.pos):continue
  var pt=(p.eye.unproject_position(m.pos)-size*.5)/base+center
  var c=GOLD if m.fatal else WHITE
  c.a=clampf(m.time*5.,0.,1.)
  label(str(m.value),pt.x+25,pt.y-19-(.55-m.time)*76,29 if m.fatal else 23,c,0,FACE,true)
 if g.net.client:
  for v in g.net.echoes.values():
   if v.slot==0:continue
   var head=v.object.position+Vector3.UP*(v.object.scale.y*2.31)
   if p.eye.is_position_behind(head):continue
   var coord=(p.eye.unproject_position(head)-size*.5)/base+center
   var coop=g.net.mode=="coop"
   if not coop and not g.clear_line(p.eye.global_position,head):continue
   label("ИГРОК %02d"%v.slot,coord.x,coord.y,18,SKY if coop else GOLD,1,FACE,true)
   line(coord.x-26,coord.y+6,52,4,INK)
   line(coord.x-26,coord.y+6,52.*v.object.hp/100.,4,SKY if coop else RED)
 for a in g.mob:
  if a.dying:continue
  var mark=a.position+Vector3.UP*(a.height+.18)
  var pos=(p.eye.unproject_position(mark)-size*.5)/base+center
  if not p.eye.is_position_behind(mark) and pos.x>34-pad and pos.x<1566+pad and pos.y>0 and pos.y<900:
   if a.wind>0:
    label("!",pos.x,pos.y,39,GOLD,1,FACE,true)
   if a.hp<a.top:
    line(pos.x-26,pos.y+6,52,5,INK)
    line(pos.x-26,pos.y+6,52.*a.hp/a.top,5,RED)
  elif not g.practice:
   var vector=(a.position-p.position)
   var angle=atan2(vector.dot(p.right),vector.dot(p.forward))
   var v=Vector2(sin(angle),-cos(angle))
   var h=Vector2(-v.y,v.x)
   var b=center+Vector2(v.x*658,v.y*314)
   draw_colored_polygon([b+v*11,b+h*6,b-h*6],GOLD if a.wind>0 else Color("ff775ebc"))
 var reticle_c=GOLD if g.kill_time>0 else WHITE
 var gap=6+p.kick*8+(3 if p.weapon==1 else 0)
 for j in 4:
  var v=Vector2.RIGHT.rotated(j*PI*.5)
  var a=center+v*gap
  if p.ads<.55:
   draw_line(a,a+v*8,DARK,5.,true)
   draw_line(a,a+v*8,reticle_c,2.,true)
  if g.hit_time>0:
   var z=v.rotated(.785)
   draw_line(center+z*13,center+z*(23+g.hit_time*34),GOLD if g.kill_time>0. else WHITE,3.,true)
 draw_circle(center,2.5,DARK)
 draw_circle(center,1.49,WHITE)
 if p.cut_cd>0:
  draw_arc(center,31,-PI*.5,TAU*(1.-p.cut_cd/.385)-PI*.5,28,SKY,2.,true)
 stripe(47-edge,45,225,48,INK)
 stripe(46-edge,45,12,48,RED,8.)
 var dm=g.net.client and g.net.mode=="dm"
 if dm:label("ФРАГИ   %02d / %02d"%[g.net.points,g.net.limit],73-edge,79,26)
 else:label(("ПОЛИГОН" if g.map_id=="lab" else "РАЗМИНКА") if g.practice else "ВОЛНА   %02d / 05"%g.wave,73-edge,79,27)
 if g.net.client:
  label("ИГРОК %02d     /     TAB   СЧЁТ"%g.net.slot,56-edge,122,17,WHITE,0,SANS,true)
  if dm:label(clock(g.match_time),1544+edge,85,44,WHITE,2,FACE,true)
  if g.net.ending>0:
   line(-pad,0,1600+2*pad,900,Color("0c0b1872"))
   label(g.net.result,800,266,68,GOLD,1,FACE,true)
   label("СЛЕДУЮЩИЙ МАТЧ ЧЕРЕЗ %d"%ceili(g.net.ending),800,326,18,WHITE,1,SANS,true)
  elif p.hp<=0:
   line(-pad,0,1600+2*pad,900,Color("1a0b1e9d"))
   label("ВОЗВРАЩЕНИЕ  /  %d"%ceili(g.net.rebirth),800,293,46,GOLD,1,FACE,true)
  if Input.is_physical_key_pressed(KEY_TAB) or g.net.ending>0:
   line(483,354,634,82+49*g.net.board.size(),Color("10131ced"))
   label("ИГРОК                         ЗДОРОВЬЕ           ФРАГИ",518,395,20,GREY,0,SANS)
   for j in g.net.board.size():
    var row=g.net.board[j]
    var y=449+j*49
    label("%02d"%row[1]+("    /    ТЫ" if row[1]==g.net.slot else ""),518,y,26,SKY if row[1]==g.net.slot else WHITE)
    label(str(row[4]),813,y,26)
    label(str(row[5]),1021,y,26,GOLD)
 elif not g.practice:
  label(clock(g.match_time)+"    /    ОСТАЛОСЬ   %02d"%(g.mob.size()+g.waiting.size()),56-edge,122,17,WHITE,0,SANS,true)
 if g.cfg.fps:label("%d FPS"%Engine.get_frames_per_second(),53-edge,151,16,SKY,0,SANS,true)
 if not g.practice and not dm:
  label("%06d"%g.score,1544+edge,85,49,WHITE,2,FACE,true)
  if g.chain>0:
   line(1374+edge,98,169,4,INK)
   line(1374+edge,98,169*g.chain/3.5,4,GOLD)
   label("×"+str(g.multi),1545+edge,150,42,GOLD,2,FACE,true)
  if g.bonus_left>0:label("+ "+g.bonus,1478+edge,143,23,WHITE,2,FACE,true)
 if g.shout_left>0 and g.net.ending<=0:
  var alpha=clampf(g.shout_left*3.4,0.,1.)
  label(g.shout,800,218,53,Color(1.,.952,.859,alpha),1,FACE,true)
 stripe(42-edge,764,340,101,INK,17.)
 stripe(47-edge,765,11,101,RED,16.)
 var col=RED if p.hp<30 else WHITE
 line(84-edge,799,26,8,RED)
 line(93-edge,790,8,26,RED)
 label(str(p.hp),124-edge,825,64,col)
 for j in 10:
  var x=230+j*11.9-edge
  stripe(x,791,11,24,Color("514452"),4.)
  if p.hp>j*10:stripe(x,791,11,24,RED,4.)
 for j in 3:
  var x=76+j*89-edge
  stripe(x,839,83,9,Color("474352"),4.)
  var f=clampf(p.charge-j,0.,1.)
  if f>.01:stripe(x,839,83*f,9,SKY if f==1. else Color("45958e"),min(4.,83*f))
 stripe(1241+edge,780,311,85,INK,15.)
 label("0"+str(p.weapon+1),1278+edge,831,32,RED)
 label(["ГРОМ","ДУПЛЕТ","ИГЛА"][p.weapon],1336+edge,831,37)
 label("∞",1500+edge,832,38,WHITE,1,SANS)
 line(1273+edge,844,242,5,Color("494453"))
 line(1273+edge,844,242*(1.-clamp(p.delay[p.weapon]/p.INTERVAL[p.weapon],0.,1.)),5,WHITE)
 if g.sound.life>0:
  var text=g.sound.caption
  var w=SANS.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+46
  stripe(800-w*.5,704,w,43,INK,8.)
  label(text,800,733,21,WHITE,1,SANS)
 if g.practice:
  label("G   ВРАГ     /     H   УБРАТЬ     /     V   ФРАЗЫ     /     M   МУЗЫКА     /     T   БОЙ",800,816,17,WHITE,1,SANS,true)
  label("%02d  КМ/Ч"%roundi(p.running*3.6),800,858,23,SKY,1,FACE,true)
 elif g.match_time<5.8:
  label("SHIFT    РЫВОК       /       CTRL    ПОДКАТ       /       ПКМ    ПРИЦЕЛ      /     F    КУЛАК",800,849,17,WHITE,1,SANS,true)

func interpolate_motion(t,i):
 return 308.+fmod(t*679.+437.6*i,270.)
