extends Node

var channels=[]
var cues={}
var ambient=AudioStreamPlayer.new()
var song=AudioStreamPlayer.new()
var gain=1.
var music=0.5
var index=0

func setup():
 add_child(talk)
 speech=JSON.parse_string(FileAccess.get_file_as_string("res://sound/dialogue.json"))
 if DisplayServer.get_name()=="headless":
  add_child(ambient)
  add_child(song)
  song.stream=AudioStreamGenerator.new()
  return
 for cue in ["gun","double","pump","bang","step","jump","clack","slide","swish","land","dash","mark","glass","clang","pain","warn"]:
  cues[cue]=load("res://sound/"+cue+".wav")
 for i in 20:
  var channel=AudioStreamPlayer.new()
  add_child(channel)
  channels.append(channel)
 add_child(song)
 song.stream=load("res://sound/dvor.mp3")
 song.stream.loop=true
 add_child(ambient)
 if ResourceLoader.exists("res://sound/rain.mp3"):
  ambient.stream=load("res://sound/rain.mp3")
  ambient.stream.loop=true
  ambient.volume_db=-13
  ambient.play()

func set_mix(m,v):
 gain=v
 music=m
 song.volume_db=linear_to_db(maxf(m,.00001))-1.5
 ambient.volume_db=linear_to_db(maxf(v,.00001))-(25. if indoors else 10.)

func fx(key,db=0.,rate=1.):
 if gain<=.001 or channels.is_empty(): return
 var a=channels[index]
 index=(index+1)%channels.size()
 a.stop()
 a.stream=cues[key]
 a.pitch_scale=rate*randf_range(.978,1.022)
 a.volume_db=db+linear_to_db(gain)-2.
 a.play()

const TAG={"hero":"ГЕРОЙ","granny":"СОСЕДКА","drunk":"СОСЕД","gop":"ПАЦАН","kid":"МЕЛКИЙ"}
var talk=AudioStreamPlayer.new()
var speech={}
var caption=""
var life=0.
var silence=0.
var current=0
var last={}
var titles=["МОКРЫЙ АСФАЛЬТ","ПОСЛЕДНИЙ ЗВОНОК","УЛИЦА МИРА"]
var indoors=false
func scene(key):
 indoors=key!="yard"
 set_mix(music,gain)
 silence=0.
 life=0.
 caption=""
 talk.stop()

func play_song(n):
 current=posmod(n,3)
 if channels.is_empty():return
 song.stop()
 song.stream=load("res://sound/"+["track0","track1","dvor"][current]+".mp3")
 song.stream.loop=true
 song.play()

func say(tag,n=-1,force=false):
 if silence>0 and not force:return
 if n<0:
  n=randi()%speech[tag].size()
  if last.get(tag,-1)==n:n=(n+1)%speech[tag].size()
 last[tag]=n
 caption=TAG[tag]+"   /   "+speech[tag][n]
 life=2.24
 talk.stop()
 if tag!="kid" and not channels.is_empty():
  talk.stream=load("res://sound/"+tag+str(n)+".mp3")
  talk.volume_db=linear_to_db(maxf(.00001,gain))-.7
  life=maxf(life,talk.stream.get_length()+.22)
  talk.play()
 silence=life+randf_range(2.5,5.6)
func _process(dt):
 life-=dt
 silence-=dt
 song.volume_db=move_toward(song.volume_db,linear_to_db(maxf(.00001,music))-(9. if talk.playing else 2.),dt*42.)
