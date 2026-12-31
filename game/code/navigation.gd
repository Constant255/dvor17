extends RefCounted
# A flood field shared by all residents, rebuilt only when the player's cell changes.
const N=51
var walls
var cells=PackedByteArray()
var dist=PackedInt32Array()
var queue=PackedInt32Array()
var dest=-1

func init(obs):
 walls=obs
 cells.resize(N*N)
 queue.resize(N*N)
 dist.resize(N*N)
 for x in N:
  for z in N:
   var p=Vector3(x-25,0,z-25)
   for q in obs:
    if abs(p.x-q.x)<q.a+.48 and abs(p.z-q.z)<q.b+.48:
     cells[x+z*N]=1
     break
func index(p):
 return clampi(roundi(p.x)+25,0,50)+N*clampi(roundi(p.z)+25,0,50)
func point(i):
 return Vector3(i%N-25,0,floori(float(i)/N)-25)
func update(p):
 var finish=index(p)
 if finish==dest:return
 dest=finish
 if cells[finish]:
  var best=INF
  for i in cells.size():
   if cells[i]==0 and p.distance_squared_to(point(i))<best:
    best=p.distance_squared_to(point(i))
    finish=i
 var head=0
 var tail=1
 queue[0]=finish
 dist.fill(9999)
 dist[finish]=0
 while head<tail:
  var at=queue[head]
  head+=1
  for j in [at-1,at+1,at-N,at+N]:
   if j>=0 and j<cells.size() and dist[j]==9999 and not cells[j] and (abs(j-at)==N or abs(j%N-at%N)==1):
    dist[j]=dist[at]+1
    queue[tail]=j
    tail+=1
func steer(p,fallback):
 var id=index(p)
 var best=dist[id]+.8
 var next=p
 for k in [1,-1,N,-N,N+1,N-1,-N+1,-N-1]:
  var j=id+k
  if j<0 or j>=cells.size() or abs(j%N-id%N)>1 or cells[j] or dist[j]==9999: continue
  var value=dist[j]+point(j).distance_to(p)*.43
  if value<best:
   next=point(j)
   best=value
 if next==p:return fallback
 return (next-p).normalized()

func walk(p,v,r):
 var target=p+v
 for h in walls:
  if target.z+r<h.n or target.z-r>h.f or target.x+r<h.l or target.x-r>h.r:continue
  var delta=Vector3(target.x-clampf(target.x,h.l,h.r),0,target.z-clampf(target.z,h.n,h.f))
  var d=delta.length()
  if d<r and d>.00001: target+=delta*(r/d-1.)
 return Vector3(clamp(target.x,-25.,25.),0,clamp(target.z,-25.,25.))
