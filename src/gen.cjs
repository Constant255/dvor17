require("fs").mkdirSync("mesh",{recursive:true});
const fs=require('fs'),{createCanvas,GlobalFonts}=require('@napi-rs/canvas');
GlobalFonts.registerFromPath('game/art/title.ttf','Oswald');
GlobalFonts.registerFromPath('game/art/ui.ttf','Arial');
const offscreen=(w,h=w)=>createCanvas(w,h).getContext('2d')
const tex=(i,canvas)=>fs.writeFileSync('game/art/'+['grit','atlas','asphalt'][i]+'.png',canvas.toBuffer('image/png'))
const PI=Math.PI,T=PI*2,{sin,cos,sqrt,min,max,abs,atan2,floor,hypot,exp,pow}=Math;
let seed=87913;
function rnd(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296}
const rand=(a,b)=>a+(b-a)*rnd(), pick=a=>a[floor(rnd()*a.length)], clamp=(x,a=0,b=1)=>max(a,min(b,x)),mix=(a,b,t)=>a+(b-a)*t,smooth=(a,b,k,dt)=>mix(a,b,1-exp(-k*dt));
const add=(a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]],sub=(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]],mul=(a,k)=>[a[0]*k,a[1]*k,a[2]*k],mad=(a,b,k)=>[a[0]+k*b[0],a[1]+k*b[1],a[2]+k*b[2]],dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],len=a=>sqrt(dot(a,a)),unit=a=>mul(a,1/(len(a)||1)),xz=(a,b)=>hypot(a[0]-b[0],a[2]-b[2]),up=[0,1,0],X=[1,0,0],Z=[0,0,1],O=[0,0,0];
const rgb=(c,k=1)=>typeof c=="number"?[((c>>16)&255)*k/255,((c>>8)&255)*k/255,(c&255)*k/255]:mul(c,k);
let frame=[O,X,up,Z],stack=[];
function dir(x,y,z){let m=frame;return [m[1][0]*x+m[2][0]*y+m[3][0]*z,m[1][1]*x+m[2][1]*y+m[3][1]*z,m[1][2]*x+m[2][2]*y+m[3][2]*z]}
function pt(x,y,z){return add(frame[0],dir(x,y,z))}
function pose(x=0,y=0,z=0,yaw=0,pitch=0,roll=0,s=1){
 let a=cos(yaw),b=sin(yaw),c=cos(pitch),d=sin(pitch),e=cos(roll),f=sin(roll);stack.push(frame);
 frame=[pt(x,y,z),dir(s*(a*e+b*d*f),s*c*f,s*(a*d*f-b*e)),dir(s*(b*d*e-a*f),s*c*e,s*(a*d*e+b*f)),dir(s*b*c,-s*d,s*a*c)];
}
function pop(){frame=stack.pop()}
class Batch{
 constructor(name){this.name=name;this.data=[]}
 put(p,c,n,k,u,v){this.data.push(...p,...c,...n,k,u,v)}
 upload(){let verts=new Float32Array(this.data);console.log(this.name,verts.length/36);fs.writeFileSync('mesh/'+this.name+'.bin',Buffer.from(verts.buffer));this.data=[]}
}
let town=new Batch('town'),floorMesh=new Batch('floor'),batch=town,bright=1
function q(a,b,c,d,color,k=0,uv,normal){
 let n=normal||unit(cross(sub(b,a),sub(c,a))),t=rgb(color,bright),u=0,v=0,r=1,h=1;
 if(uv){u=uv[0];v=uv[1];r=uv[2];h=uv[3]}
 batch.put(a,t,n,k,u,h);batch.put(b,t,n,k,r,h);batch.put(c,t,n,k,r,v);
 if(d){batch.put(a,t,n,k,u,h);batch.put(c,t,n,k,r,v);batch.put(d,t,n,k,u,v)}
}
function box(x,y,z,w,h,d,c,k=0){
 w*=.5;h*=.5;d*=.5;
 let a=pt(x-w,y-h,z+d),b=pt(x+w,y-h,z+d),e=pt(x-w,y+h,z+d),f=pt(x+w,y+h,z+d),g=pt(x-w,y-h,z-d),j=pt(x+w,y-h,z-d),l=pt(x-w,y+h,z-d),m=pt(x+w,y+h,z-d);
 q(a,b,f,e,c,k);q(j,g,l,m,c,k);q(b,j,m,f,c,k);q(g,a,e,l,c,k);q(e,f,m,l,c,k);q(g,j,b,a,c,k)
}
function plate(x,y,z,w,h,c,k=0,uv){q(pt(x-w/2,y-h/2,z),pt(x+w/2,y-h/2,z),pt(x+w/2,y+h/2,z),pt(x-w/2,y+h/2,z),c,k,uv)}
function flat(x,y,z,w,d,c,k=0,uv){q(pt(x-w/2,y,z+d/2),pt(x+w/2,y,z+d/2),pt(x+w/2,y,z-d/2),pt(x-w/2,y,z-d/2),c,k,uv)}
function rod(a,b,r,c,n=6,t=r,k=0){
 let axis=unit(sub(b,a)),p=unit(cross(axis,abs(axis[1])>.96?Z:up)),s=cross(axis,p);
 let l,m,A=pt(...a),B=pt(...b);
 for(let i=0;i<=n;i++){
 let an=T*(i+.5)/n,v=dir(...mad(mul(p,cos(an)),s,sin(an))),x=mad(A,v,r),y=mad(B,v,t);
 if(i){if(r>0){q(l,x,y,t?m:null,c,k);q(x,l,A,null,c,k)}else q(l,y,m,null,c,k);if(t)q(m,y,B,null,c,k)}
 l=x;m=y}
}
function tube(x,y,z,r,h,c,n=8,t=r,k=0){rod([x,y-h*.5,z],[x,y+h*.5,z],r,c,n,t,k)}
function ball(x,y,z,w,h,d,c,n=7,rows=5,k=0){
 let last;
 for(let i=0;i<=rows;i++){let ring=[],a=i/rows*PI-PI/2;
 for(let j=0;j<=n;j++){let b=j/n*T,p=pt(x+sin(b)*w*cos(a),y+h*sin(a),z+cos(b)*d*cos(a));ring.push(p);
 if(i&&j){if(i===1)q(last[j],p,ring[j-1],null,c,k);else q(last[j-1],last[j],p,i<rows?ring[j-1]:null,c,k)}}
 last=ring}
}
// The material atlas and the courtyard surface are painted locally from a fixed seed.
const stamps={},glows=[],colliders=[],spawns=[],lamps=[];
let dirt;
function noiseMap(){
 const n=512,g=offscreen(n),a=g.createImageData(n,n),p=a.data;
 for(let i=0;i<p.length;i+=4){p[i]=255*rnd();p[i+1]=p[i+2]=0;p[i+3]=255}
 for(let channel=1;channel<=2;channel++){
 let data=new Float32Array(n*n);
 for(let j=0;j<6;j++){
 let s=1<<(j+2),m=s-1,f=s/n,w=(channel==1?[.165,.27,.27,.15,.09,.055]:[.24,.31,.29,.12,.06,.04])[j];
 let v=Float32Array.from({length:s*s},()=>rnd()-.5);
 for(let y=0;y<n;y++){let yy=f*y,r=floor(yy)*s,t=(r+s)%(s*s),k=yy%1;k=k*k*(3-2*k);
 for(let x=0;x<n;x++){let xx=x*f,a=floor(xx),b=(a+1)&m,l=xx%1;l=l*l*(3-2*l);
 data[y*n+x]+=mix(mix(v[r+a],v[r+b],l),mix(v[t+a],v[t+b],l),k)*w}}
 }
 for(let i=0;i<data.length;i++)p[4*i+channel]=128+data[i]*360
 }
 g.putImageData(a,0,0);tex(0,g.canvas,true)
}
function makeAtlas(){
 let a=offscreen(2048),col=0,row=0;
 function stamp(key,draw){
 let x=col*256,y=row*256;
 a.save();a.translate(x+4,y+4);a.scale(248/256,248/256);a.beginPath();a.rect(0,0,256,256);a.clip();draw(a);a.restore();
 stamps[key]=[(x+4.5)/2048,(y+4.5)/2048,(x+251.5)/2048,(y+251.5)/2048];
 if(++col==8){row++;col=0}
 }
 const rect=(x,y,w,h,c)=>{a.fillStyle=c;a.fillRect(x,y,w,h)};
 const label=(s,x,y,size,c,font='Oswald')=>{a.fillStyle=c;a.font='bold '+size+'px '+font+',sans-serif';a.textAlign='center';a.textBaseline='middle';a.fillText(s,x,y,242)};
 for(let i=0;i<24;i++)stamp('w'+i,()=>{
 let lit=i>=15,frame=pick(['#7a7776','#888785','#4e515c','#605956','#969491']),l=lit?['#ffcc84','#ffe3a4','#f7a263','#ffb06b','#ffffc8','#ffe5a1','#a5c3dd','#fff3d0','#e59044'][i-15]:pick(['#2c3342','#282c3a','#353948','#1f232e','#424657','#292735']);
 rect(0,0,256,256,'#181b25');rect(7,11,241,234,frame);
 let t=a.createLinearGradient(0,0,0,255);t.addColorStop(0,l);t.addColorStop(1,lit?'#a66745':'#161a27');rect(15,19,225,220,t);
 rect(13,19,228,20,'#18182433');
 if(i%3!=0){let h=rand(15,80);
 for(let k=0;k<2;k++)for(let j=0;j<6;j++)rect(k?240-h+j*h/6:15+j*h/6,19,h/6+1,220,pick(lit?['#a9402144','#fcc38866','#fff5d499']:['#b2a2a52d','#69718135','#bda0a630']))}
 if(i%4==2)for(let j=22;j<145;j+=9)rect(15,j,225,4,'#11192955');
 if(i%3==0)for(let j=0;j<4;j++){let x=rand(22,210);rect(x,210,21,29,'#201d25cc');rect(x-5,rand(162,193),29,29,'#2d282287')}
 if(lit){let u=a.createRadialGradient(125,55,3,125,55,120);u.addColorStop(0,'#fffadaac');u.addColorStop(1,'#ffd79600');rect(15,19,225,212,u)}
 let x=i%3==2?87:148;rect(x-3,17,17,222,'#11121f');rect(x,17,11,222,frame);
 if(i%2)rect(x,77,207-x+36,10,frame);else rect(13,88,x-2,9,frame);
 rect(3,246,250,10,'#b8b7ad')
 });
 stamp('bag',()=>{
 a.fillStyle='#d72b20';a.beginPath();a.arc(128,128,116,0,T);a.fill();
 a.strokeStyle='#ffeeeb';a.lineWidth=9;a.stroke();
 a.fillStyle='#32833b';a.beginPath();a.ellipse(184,40,75,28,-.47,0,T);a.fill();a.stroke();
 a.save();a.transform(1,0,-.18,1,14,0);label('5',130,140,190,'white','Arial');a.restore()
 });
 stamp('bags',()=>label('Пятёрочка',128,128,77,'#bc2118','Arial'));
 for(let i=15;i<=18;i++)stamp('h'+i,()=>{rect(0,0,256,256,'#172e4b');a.strokeStyle='#c4cdd3';a.lineWidth=6;a.strokeRect(7,7,242,242);label('ул. МИРА',128,41,37,'white');rect(12,68,232,5,'#b6c7da');label(i,128,153,163,'white')});
 stamp('ads',()=>{rect(0,0,256,256,'#373943');for(let i=0;i<24;i++){let x=rand(5,179),y=rand(0,198);
 rect(x,y,67,58,pick(['#ccbfa3','#94a8b2','#fff6d6','#e7e2d8','#d3b275']));rect(x+5,y+4,55,9,'#36333a');for(let j=20;j<51;j+=6)rect(x+5,y+j,rand(26,54),2,'#36333a')}})
 stamp('graff',()=>{a.rotate(-.12);label('ЦОЙ',114,110,89,'#272834','Arial');label('ЖИВ',101,209,90,'#272834','Arial')});
 stamp('garage',()=>{label('МАШИНЫ',128,69,55,'#d4cec2');label('НЕ СТАВИТЬ',128,163,54,'#d4cec2')});
 stamp('star',()=>{a.fillStyle='#f6d890';a.beginPath();for(let i=0;i<10;i++){let r=i%2?49:122;a.lineTo(128+r*sin(i*PI/5),133-r*cos(i*PI/5))}a.fill()});
 stamp('stripe',()=>{rect(0,0,256,256,'#e9b141');a.transform(1,0,-.7,1,0,0);for(let i=0;i<8;i++)rect(i*62,0,29,256,'#282733')});
 stamp('plate',()=>{rect(0,0,256,256,'#dad6c8');label('А 417 МР  37',128,128,153,'#1e2127','Arial')});
 stamp('name0',()=>{label('ГРОМ',128,120,127,'#ffdeae')});
 stamp('name1',()=>{label('ДУПЛЕТ',128,120,107,'#ffdeae')});
 stamp('floor',()=>label('17',128,117,234,'#dad5c6','Arial'));
 stamp('rug',()=>{rect(0,0,256,256,'#622830');for(let i=0;i<4;i++){a.strokeStyle=i%2?'#b8744a':'#d5ae74';a.lineWidth=4;a.strokeRect(5+i*7,5+i*7,246-i*14,246-i*14)}
 a.translate(128,128);a.rotate(.785);for(let i=0;i<6;i++){a.fillStyle=['#aa4939','#d49b66','#282e3a'][i%3];a.fillRect(-69+i*11,-69+i*11,138-22*i,138-22*i)}});
 for(let [k,t] of Object.entries({name2:'ИГЛА',gh:'adidas',exit:'ВЫХОД',sport:'БЫСТРЕЕ   ВЫШЕ   СИЛЬНЕЕ',school:'ШКОЛА  № 17',lab:'ПОЛИГОН   /   17',subjects:'01   /   СОСЕДИ',weapons:'02   /   АРСЕНАЛ',prop:'03   /   ПРЕДМЕТЫ',shoot:'04   /   СТРЕЛЬБИЩЕ',sign1:'БУФЕТ',sign2:'ФИЗИКА',sign3:'ХИМИЯ',sign4:'ТРУД'}))stamp(k,()=>label(t,128,119,145,'#fff2d5',k=='gh'?'Arial':'Oswald'));
 stamp('target',()=>{for(let i=6;i>0;i--){a.beginPath();a.arc(128,128,i*20,0,T);a.fillStyle=i%2?'#f25228':'#fdf2df';a.fill()}});
 stamp('clock',()=>{a.fillStyle='#c7c5ad';a.beginPath();a.arc(128,128,124,0,T);a.fill();a.translate(128,128);for(let i=0;i<12;i++){a.rotate(PI/6);rect(-4,-117,8,23,'#33343d')}a.rotate(.17);rect(-6,-90,12,100,'#282530');a.rotate(-1.82);rect(-6,-72,12,82,'#282530')})
 stamp('board',()=>{rect(0,0,256,256,'#23473f');for(let j=0;j<140;j++)rect(rand(0,240),rand(0,240),rand(1,62),rand(2,13),'#c0c6b309');
 label('а² + b² = c²',112,56,29,'#bebfa1','Arial');label('2 × 2 = 5',122,174,32,'#dedbc2','Arial');label('07. 10. 99',172,222,21,'#b9bfa9','Arial');
 a.strokeStyle='#becec1';a.lineWidth=3;a.beginPath();a.moveTo(45,82);a.lineTo(45,126);a.lineTo(113,126);a.closePath();a.stroke()});
 stamp('anchor',()=>{
 a.strokeStyle='#192d39';a.lineWidth=14;a.lineCap='round';a.beginPath();a.arc(128,39,23,0,T);a.stroke();a.beginPath();a.moveTo(128,62);a.lineTo(128,229);a.moveTo(74,91);a.lineTo(182,91);a.moveTo(32,156);a.bezierCurveTo(51,229,204,229,224,156);a.stroke();
 for(let s of [-1,1]){a.beginPath();a.moveTo(128+s*100,133);a.lineTo(128+s*74,163);a.lineTo(128+s*113,171);a.closePath();a.fillStyle='#192d39';a.fill()}})
 tex(1,a.canvas)
}
function printAt(key,x,y,z,w,h,c=0xffffff,k=2){plate(x,y,z,w,h,c,k,stamps[key])}
function startGround(){
 const g=dirt=offscreen(2048);g.scale(32,32);g.translate(32,32);g.fillStyle='#414653';g.fillRect(-32,-32,64,64);
 function patch(x,z,w,d,c){g.fillStyle=c;g.beginPath();for(let i=0;i<10;i++)g.lineTo(x+w*cos(i*T/10)*rand(.64,1.1),z+d*sin(i*T/10)*rand(.77,1.1));g.fill()}
 for(let i=0;i<1200;i++)patch(rand(-27,27),rand(-26,26),rand(.12,3),rand(.2,1.8),pick(['#837b741c','#a2a5b212','#17121f24','#221e2022']));
 for(let i=0;i<4;i++){
 g.save();g.rotate(i*PI/2);
 for(let j=-12;j<=12;j++){
 g.fillStyle=pick(['#666771','#5f636c','#626371']);g.fillRect(j*2-1,-25.6,1.97,3.33);
 g.fillStyle='#81828a';g.fillRect(j*2-1,-22.21,1.96,.18)
 }
 for(let j=-1;j<=1;j+=2){g.fillStyle='#999588';g.fillRect(j*17.45,-21.97,.07,4.25)}
 g.restore()
 }
 for(let i=0;i<500;i++){
 let x=rand(-24,24),y=rand(-23,23),u=rand(0,T);g.strokeStyle=pick(['#00001663','#211c2377','#a299872f']);g.lineWidth=rand(.014,.059);g.beginPath();g.moveTo(x,y);
 for(let j=0;j<10;j++){x+=cos(u)*.27;y+=sin(u)*.27;u+=rand(-.97,.97);g.lineTo(x,y)}g.stroke()
 }
 for(let i=0;i<6;i++){
 let x=[-19,-7,19,18,8,-16][i],z=[7,19,-9,13,-19,-17][i];
 g.fillStyle='#242731';g.beginPath();g.arc(x,z,.44,0,T);g.fill();g.strokeStyle='#6b6a6a';g.lineWidth=.021;for(let r=.11;r<.47;r+=.095){g.beginPath();g.arc(x,z,r,0,T);g.stroke()}
 }
 for(let x of [-1,1])for(let z of [-1,1]){
 g.fillStyle='#59574d';g.fillRect(x<0?-15:7,z<0?-15:7,8,8);
 for(let i=0;i<215;i++)patch(x*rand(7.15,14.85),z*rand(7.15,14.85),rand(.06,1.24),rand(.05,1.3),pick(['#4f4b4066','#43483777','#89674155','#7e773e44','#31363077']))
 }
 for(let i=0;i<85;i++)patch(rand(-5,5),rand(-5,5),rand(.45,3.8),rand(.48,2.1),'#99816026');
 for(let i=0;i<8500;i++){
 let x=rand(-24,24),y=rand(-24,24);
 if(rnd()<.41){x=pick([-1,1])*rand(6,16);y=pick([-1,1])*rand(6,16)}
 g.fillStyle=pick(['#9f6939','#c08136','#9e8548','#52382b','#978163','#36333a']);g.save();g.translate(x,y);g.rotate(rand(0,T));g.fillRect(0,0,rand(.035,.16),.047);g.restore()
 }
}
function shade(x,z,w,d=w,a=.7,c='14,13,29'){
 let p=pt(x,0,z),g=dirt;g.save();g.translate(p[0],p[2]);g.rotate(atan2(frame[1][2],frame[1][0]));g.scale(w,d);
 let col=g.createRadialGradient(0,0,0,0,0,1);
 for(let [r,k] of [[0,a],[.48,a*.65],[1,0]])col.addColorStop(r,'rgba('+c+','+k+')');g.fillStyle=col;g.fillRect(-1,-1,2,2);g.restore()
}
function finishGround(){
 const g=dirt,im=g.getImageData(0,0,2048,2048),p=im.data;for(let y=0;y<2048;y++){let z=abs(y-1024)/32;
 for(let x=0;x<2048;x++){
 let u=abs(x-1024)/32;p[4*(2048*y+x)+3]=(u>6.92&&u<15.05&&z>6.92&&z<15.05)||max(u,z)>22?255:20
 }}
 g.putImageData(im,0,0);tex(2,g.canvas);batch=floorMesh;flat(0,-.006,0,63,63,0xffffff,3);floorMesh.upload(true);batch=town
}
function block(x,z,w,d,h,base=0,solid=true){
 let p=pt(x,base,z),v=dir(w,0,0),s=dir(0,0,d),a=(abs(v[0])+abs(s[0]))*.5,b=(abs(v[2])+abs(s[2]))*.5;
 colliders.push({x:p[0],z:p[2],a,b,l:p[0]-a,r:p[0]+a,n:p[2]-b,f:p[2]+b,y:p[1],h:p[1]+h,solid})
}
function glow(x,y,z,size,c,f=1){glows.push([pt(x,y,z),size,c,f])}
const metal=0x34343d,old=0x7c5043,red=0xd1442f,yel=0xf0ad36,blue=0x307fa2,teal=0x306962,black=0x171827;
function homes(side,stories){
 pose(0,0,0,side*PI/2);pose(0,0,-25.6);
 let H=stories*2.97+.83,bases=[0x3e656b,0x5a565a,0x495960,0x386065],tints=[0xa39c90,0x8e8f91,0xaaa292,0xa69687],base=bases[side],col=tints[side];
 box(0,H/2,-3,52,H,6,0x514e53,1);block(0,-1,52,2,40);
 box(0,H+.15,-.3,52.5,.36,1.05,0x444451,1);
 box(0,H+.38,-.3,52.7,.12,1.25,0x9b9590,1);
 box(0,.36,0,52,.72,.35,0x494651,1);shade(0,.25,41,3,.97);
 for(let i=0;i<16;i++){
 let x=(i-7.5)*3.25,entry=(i==2||i==7||i==13);
 if(i%4==0){box(x+1,H+1.3,-2.3,3.2,2.6,3.3,0x726970,1);box(x+1,H+2.66,-2.3,3.5,.19,3.7,metal)}
 if(i%3==0){
 let y=H+rand(2.5,5.3);rod([x,H,-1],[x,y,-1],.034,metal,4);
 for(let j=0;j<5;j++)rod([x-1+j*.1,y-j*.24,-1],[x+1-j*.1,y-j*.24,-1],.023,metal,4)
 }
 for(let j=0;j<stories;j++){
 let y=j*2.97+2.25,w=rnd()<.6?1.77:2.07,mat=rgb(entry?0x79777a:col,rand(.87,1.044));
 plate(x,y,.046,3.213,2.927,mat,1);
 if(!j){plate(x,1.09,.049,3.21,1.04,base,1);plate(x,1.64,.052,3.22,.058,0xddc9a7)}
 if(entry&&!j){
 box(x,1.25,.153,2.46,2.5,.25,base,1);box(x,1.3,.31,1.68,2.46,.22,0x22212b);
 box(x,1.34,.445,1.45,2.33,.046,pick([0x30524e,0x384752,0x543c38]),1);box(x+.48,1.25,.506,.05,.4,.125,metal);box(x+.82,1.51,.5,.13,.32,.14,0x141522);
 printAt('ads',x+1.26,1.65,.34,.64,.94);printAt('h'+(15+(2-side+4)%4),x-1.22,1.9,.339,.53,.57);
 for(let k of [-1,1])rod([x+k*1.34,1.95,.09],[x+k*1.34,2.68,1.43],.053,metal,5);
 box(x,2.72,.8,3.32,.22,1.95,0x8d8479,1);box(x,2.87,.79,3.4,.097,2,metal);
 box(x,2.54,.57,.72,.09,.29,0xffdc91,9);glow(x,2.48,.75,1.77,0xff982e,.91);
 shade(x,1.23,3.5,3.4,.56,'255,149,61');
 box(x,.068,.84,2.71,.136,1.7,0x79777b,1);box(x,.19,.71,2.55,.115,1.22,0x958e87,1);
 block(x,.72,3.2,1.92,.23,2.62);spawns.push(pt(x,0,2.36));
 continue}
 if(entry){w=1.52;y-=.55}
 let lit=rnd()<.239;
 let key='w'+(lit?15+floor(rnd()*9):floor(rnd()*15));
 plate(x,y-.06,.059,w+.24,1.71,0x43434d);printAt(key,x,y,.073,w,1.49,0xffffff,4);
 box(x,y-.765,.139,w+.15,.084,.28,0x918d86,1);
 if(!j&&i%4===0)for(let n=-3;n<4;n++)box(x+n*.22,y,.16,.029,1.55,.03,metal);
 if(rnd()<.088){box(x+.7,y-1.06,.28,.77,.42,.48,0xc0bcb0);plate(x+.69,y-1.05,.532,.5,.26,0x53575d)}
 }
 if(i%5==1){tube(x-1.568,H/2,.223,.088,H,0x675653,6);for(let k=0;k<9;k++)tube(x-1.57,.5+k*3,.22,.103,.09,metal,6)}
 }
 printAt('floor',-19.43,H-2,.39,2.6,2.28,0xede1bf);
 printAt('graff',5.95,.96,.33,2.04,1.3,0xb1a7a5);
 rod([-26,3.5,.34],[26,3.5,.34],.073,0xb1884a);
 for(let k=0;k<5;k++){
 let x=rand(-33,33),h=rand(25,45),y=5+h/2,z=-16-k*1.7;
 box(x,5,z,11,h,9,0x524d59);
 box(x,y,z,11.32,.4,9.31,0x393641);
 box(x+2,y+.743,z,2.75,1.35,3.22,0x3a3540);
 for(let j=0;j<6;j++)for(let i=-1;i<=1;i++){
  let cx=x+3.38*i;
  plate(cx,y-1.7-j*2.88,z+4.56,1.75,1.55,0x2d2933);
  if((j*9+k*13+i*3+1)%7==0)printAt('w17',cx,y-1.7-j*2.88,z+4.57,1.65,1.42,0xdad3e1,4)
 }
}
 pop();pop()
}
function line(a,b,sag,r,c){
 let last=a;for(let i=1;i<=16;i++){let t=i/16,v=mad(a,sub(b,a),t);v[1]-=sag*4*t*(1-t);rod(last,v,r,c,4);last=v}
}
function tree(x,z,h,birch){
 pose(x,0,z,rand(0,T));shade(0,0,2.55,2.42);block(0,0,.47,.47,h*.72);
 let bark=birch?0xaca697:0x413537;
 function twig(p,an,H,r,l){
 let d=rand(-.46,.46),u=rand(.65,1.1);
 let v=[cos(an)*H*u,H*(l==3?.93:rand(.32,1.34)),sin(an)*H*u];
 let end=add(p,v);rod(p,end,r,bark,4,r*.42);
 if(l>0)for(let k of [-1,1])twig(end,an+k*.9+d,H*rand(.36,.74),r*.52,l-1)
 else if(rnd()<.31)ball(...end,rand(.21,.68),rand(.12,.57),rand(.29,.69),pick([0x7c512f,0x8c5e2e,0x703f23,0xa77332,0x876537]),4,2,8);
 }
 let prev=[0,0,0];
 for(let i=0;i<9;i++){
 let p=[rand(-.17,.17),h*(i+1)/9,rand(-.19,.19)],r=(10-i)*.028*h/10;
 rod(prev,p,r,bark,7,r*.87);
 if(birch){let b=mad(prev,sub(p,prev),.7);rod(b,mad(b,sub(p,prev),.08),r*.96,0x363239,6,r*.98)}
 if(i>=2)twig(p,i*2.4,rand(.8,1.65)*h/10,max(.052,r*.54),2);
 prev=p
 }pop()
}
function light(x,z,a){
 pose(x,0,z,a);shade(0,0,.77);block(0,0,.29,.29,6.4);
 tube(0,3.07,0,.115,6.19,metal,7,.062);tube(0,.6,0,.165,1.2,0x575865);
 rod([0,6.1,0],[0,6.67,1.33],.066,metal);rod([0,5.47,0],[0,6.54,1],.038,metal);
 box(0,6.66,1.41,.57,.193,1.09,0x292a38);box(0,6.544,1.44,.463,.103,.91,0xffde99,9);
 glow(0,6.44,1.48,2.84,0xff9139,1.39);glow(0,6.4,1.46,.85,0xffefb5,1.13);shade(0,1.83,6.4,6.5,.37,'254,139,54');lamps.push(pt(0,6,1.45));pop()
}
function car(x,z,a,col){
 pose(x,0,z,a);shade(0,0,1.85,3.4,.98);block(0,0,1.75,4.1,1.02);block(0,-.18,1.61,2.32,.47,1.02);
 box(0,.676,0,1.78,.66,4.17,col,1);box(0,1.01,0,1.718,.124,4.12,col);box(0,1.351,-.17,1.564,.607,1.95,0x1e2531);
 for(let s of [-1,1]){
 let l=s*.775;box(l,1.34,-.23,.075,.644,.084,col);
 rod([s*.855,1.02,1.34],[s*.749,1.65,.79],.049,col);
 rod([s*.852,1.02,-1.4],[s*.75,1.65,-1.12],.071,col);
 box(.884*s,.702,0,.035,.075,4.13,metal);
 box(.978*s,1.144,.742,.26,.126,.171,col);
 box(.908*s,.946,.03,.03,.046,.198,metal);
 for(let n of [-1,1]){
 let zz=1.371*n;rod([s*.689,.369,zz],[s*.944,.369,zz],.374,0x151520,12);
 rod([s*.94,.369,zz],[s*.96,.369,zz],.221,0x95918a,9);
 rod([s*.96,.369,zz],[s*.98,.369,zz],.108,metal,7)
 }
 box(0,.516,2.11*s,1.919,.166,.171,0x373642);
 box(0,.565,2.19*s,1.78,.064,.048,0xbeb2a2);
 box(.656*s,.849,2.11,.399,.236,.069,0xf1d693);
 box(.831*s,.834,2.151,.08,.211,.021,0xef902c);
 box(.624*s,.846,-2.11,.437,.21,.045,0xbd3431)
 }
 pose(0,1.34,1.06,0,-.712);box(0,0,0,1.55,.793,.06,0x383d4a);pop();
 pose(0,1.34,-1.26,0,.429);box(0,0,0,1.54,.712,.05,0x303543);pop();
 box(0,1.676,-.166,1.61,.124,2.06,col);box(0,.851,2.11,.885,.232,.076,0x11131c);
 for(let i=-2;i<=2;i++)box(0,.85+i*.045,2.156,.797,.011,.029,0x878188);
 printAt('plate',0,.483,2.202,.612,.135);
 pop()
}
function garage(x,z,a){
 pose(x,0,z,a);shade(0,0,5.5,4.1,.98);block(0,0,4.27,4.45,2.63);
 let c=pick([0x614640,0x434e52,0x395760]);box(0,1.28,0,4.27,2.56,4.46,c,1);box(0,2.59,0,4.5,.14,4.682,metal,1);
 for(let i of [-1,1]){box(i*.9,1.22,2.25,1.776,2.31,.08,rgb(c,.785),1);box(i*.12,1.03,2.32,.073,.232,.063,metal)}
 printAt('garage',.89,1.62,2.31,1.334,.556);pop()
}
function bench(x,z,yaw){
 pose(x,0,z,yaw);shade(0,0,2.1,.922);block(0,0,2.53,.62,.55);
 for(let k of [-1,1]){rod([k,0,.19],[k,.47,.16],.061,metal);rod([k,0,-.19],[k,1,-.35],.056,metal);box(k,.43,0,.114,.097,.612,metal)}
 for(let i=0;i<3;i++){box(0,.5,(i-1)*.187,2.54,.083,.174,0x935537);box(0,.676+i*.15,-.269-i*.025,2.54,.121,.062,0x9d6043)}
 pop()
}
function verges(){
 for(let i=0;i<4;i++){
 pose(0,0,0,i*PI/2);
 for(let j=0;j<2;j++){
 for(let k=0;k<5;k++){
 let x=7.23+k*1.854,z=j?15:7;
 box(x,.073,z,1.827,.157,.194,0x82786e);
 if(k==4||!j)continue;
 for(let a of [0,1])box(x,.23+.4*a,z,1.85,.058,.063,teal);
 box(x-.923,.38,z,.073,.76,.071,teal);
 for(let a of [-1,1])rod([x+.857*a,.22,z],[x,.64,z],.027,teal,4)
 }
 }
 for(let k=0;k<274;k++){let x=rand(7,15),z=rand(7,15),h=rand(.08,.5),c=pick([0x756432,0x5f5329,0x9a7d45,0x564c34]);q(pt(x-.074,0,z),pt(x+.083,0,z),pt(x+rand(-.15,.15),h,z+.09),null,c)}
 for(let k=0;k<3;k++){let x=8.3+k*1.03;
 for(let j=0;j<6;j++)rod([x+.438*cos(PI*j/6),.014+.438*sin(PI*j/6),7],[x+.438*cos(PI*(j+1)/6),.014+.438*sin(PI*(j+1)/6),7],.1,[blue,yel,red][k],6)
 }
 pop()
 }
}
function rocket(){
 pose(2.35,0,-3.68);shade(0,0,2.43,2.4);block(0,0,1.74,1.74,2.13);
 for(let i=0;i<8;i++){
 pose(0,0,0,PI*i/4);
 tube(.0,2.04,.95,.063,4.08,i%2?blue:yel,6);
 if(i%2==1){
 q(pt(0,.11,.91),pt(0,.11,1.53),pt(0,1.96,.94),null,red);
 rod([0,.11,1.53],[0,1.96,.94],.042,yel)
 }
 if(i!=0&&i!=4)for(let j=0;j<4;j++)rod([0,2.24+.234*j,.95],[.666,2.24+.234*j,.675],.034,j%2?red:blue);
 pop()
 }
 tube(0,2.06,0,1.05,.135,blue);tube(0,3.99,0,1.1,.241,yel);tube(0,4.89,0,1.15,1.79,red,8,.062);
 tube(0,5.973,0,.046,.5,yel);ball(0,6.23,0,.131,.141,.132,red);printAt('star',0,4.52,.91,.65,.64,0xffffff,4);
 block(0,0,1.8,1.8,.32,3.8);
 for(let i=0;i<10;i++)box(0,.159+i*.205,-1.03,.83,.062,.094,i%2?red:yel);
 for(let s of [-1,1]){rod([s*.48,0,-1.05],[s*.48,3.22,-1.05],.054,blue);
 rod([s*.532,2.22,.74],[s*.532,.24,4.71],.131,red,5);
 rod([s*.491,2.26,.74],[s*.491,2.87,.8],.052,yel);
 rod([s*.491,2.87,.8],[s*.502,1.93,2.39],.057,yel)}
 pose(0,1.109,2.72,0,.463);box(0,0,0,1.08,.072,4.45,0xc9c3b1);pop();
 for(let i=0;i<12;i++)block(0,4.54-i*.312,1.03,.32,.206+i*.157);
 shade(0,2.5,1.34,3.42);pop()
}
function swings(){
 pose(8.4,0,3.3);shade(0,0,3.3,1.63,.59);
 for(let i of [-1,1]){
 for(let s of [-1,1]){rod([2.1*i,0,s*1.27],[i*2.1,3.36,0],.082,red);block(i*2.1,s*.91,.19,.26,1.85)}
 box(i*2.1,1.96,0,.105,.098,1.18,yel);
 let z=i==1?.52:-.2;
 for(let n of [-1,1])rod([i*.98+n*.483,3.23,0],[i*.98+n*.445,.685,z],.032,metal);
 box(.98*i,.65,z,1.03,.14,.52,blue)
 }
 box(0,3.31,0,4.72,.177,.169,yel);pop()
}
function mushroom(){
 pose(-5.45,0,1.84);shade(0,0,4.12,3.85);box(0,.077,0,4.21,.169,3.81,0xb89963,1);
 for(let i of [-1,1]){
 box(i*2.16,.195,0,.154,.41,4.05,i==1?red:yel);box(0,.195,i*1.94,4.32,.41,.11,i==1?blue:teal);
 box(0,.41,i*1.94,4.54,.084,.29,yel)
 }
 block(0,0,4.4,3.95,.185);
 tube(0,1.48,0,.148,2.76,yel);tube(0,3.042,0,1.884,.997,red,12,.135);
 tube(0,2.57,0,1.886,.13,0xedcf95,12);
 for(let i=0;i<12;i++){
 pose(0,0,0,T*i/12);pose(0,2.81,1.394,0,-1.02);tube(0,0,0,.144,.033,0xf2e2c2,7);pop();pop()
 }
 block(0,0,.234,.234,2.7);block(0,0,2.82,2.76,.51,2.57);pop()
}
function apparatus(){
 pose(-10.3,0,-3.51);shade(0,0,3.56,1.41);
 for(let i=0;i<14;i++){
 for(let n of [-1,1])rod([2.4*cos(i*PI/14),.04+1.857*sin(i*PI/14),.6*n],[2.4*cos((i+1)*PI/14),.04+1.857*sin((i+1)*PI/14),.6*n],.065,blue);
 rod([2.4*cos(i*PI/14),.04+1.857*sin(i*PI/14),-.6],[2.4*cos(i*PI/14),.04+1.857*sin(i*PI/14),.6],.057,i%2?yel:red);
 if(i>0)block(2.4*cos(i*PI/14),0,.363,1.18,.115,1.857*sin(i*PI/14)-.05)
 }pop();
 pose(-1.04,0,5.84);shade(0,0,2.31);tube(0,.283,0,1.58,.176,0x8e5946,12);
 tube(0,.633,0,.14,1.266,yel);block(0,0,2.54,2.54,.367);
 for(let i=0;i<6;i++){pose(0,0,0,T*i/6);rod([0,.953,0],[0,1.074,1.39],.047,blue);tube(0,.692,1.39,.057,.778,red);box(.319,.617,1.06,.63,.087,.343,i%2?yel:red);rod([0,1.074,1.39],[1.203,1.074,.695],.049,yel);pop()}pop()
}
noiseMap();makeAtlas();startGround();
for(let i=0;i<4;i++)homes(i,[5,9,5,9][i]);verges();
for(let x of [-1,1])for(let z of [-1,1]){
 tree(x*12.21,z*12.84,rand(10,13),true);tree(x*8.56,z*10,rand(7.3,10.27),false);
 tree(x*18.9,z*21.19,rand(9,14),rnd()<.65);
 light(x*14.52,z*8,atan2(-x,-z));light(x*6.65,z*15.19,atan2(x,z));
 bench(x*5.44,z*10.65,z==1?PI:0)
}
for(let i=0;i<5;i++)line([-25.5,15+i*.19,11+i*.31],[25.5,18,-10+i*.32],2.68+i*.31,.019,black);
for(let i=0;i<3;i++)line([-12+i*.3,16,-25.5],[10+i*.36,16,25.5],2.79+i*.47,.024,black);
for(let x of [-1,1])line([x*14.52,6,-8],[x*14.52,6,8],1.34,.019,black);
car(19,4.7,.036,0xb4a370);car(-18.47,-7.33,3.14,0x416070);car(8,-19.97,PI*.498,0x943938);car(-8.71,19.85,PI/2,0xb7b8a2);car(17.2,-14.22,-.02,0x485443);
garage(-21.79,11.32,PI/2);garage(-21.79,15.91,PI/2);garage(21.69,-15,-PI/2);
rocket();mushroom();swings();apparatus();
for(let n of [-1,1]){
 pose(13*n,0,1.2*n);shade(0,0,3,.79);
 for(let i of [-1,0,1]){tube(1.64*i,1.28,0,.068,2.56,blue);block(1.64*i,0,.136,.136,2.5)}
 rod([-1.738,2.5,0],[1.738,2.5,0],.066,red);
 for(let i=1;i<11;i++)box(.82,i*.219,0,1.65,.049,.058,yel);
 pop()
}
finishGround();town.upload();spawns[3]=[-21.43,0,20.65];
fs.writeFileSync('game/art/site.json',JSON.stringify({colliders,spawns,glows,lamps},(_,val)=>typeof val==='number'?Math.round(val*1000)/1000:val))
function part(key,fn){batch=new Batch(key);fn();batch.upload()}
const cream=0xf8e6be,skin=0xe29d72,nose=0xb95340,boot=0x25202b,grape=0x702745,coat=0x583956,skyblue=0x214577,cap=0xd34629,pine=0x455247;
function face(type,y,z,scale){
 let baba=type===0,kid=type===1,drunk=type===2;
 pose(0,y,z,0,0,0,scale);
 if(baba){
 ball(0,.018,-.094,.34,.364,.32,grape,9,6);
 for(let s of [-1,1]){
 rod([s*.228,.089,.012],[s*.24,-.357,.089],.118,grape,6,.069);
 rod([s*.233,-.285,.066],[0,-.317,.259],.083,grape,5,.11);
 }
 ball(0,-.335,.264,.088,.091,.074,0xa63948);
 rod([.026,-.34,.272],[.148,-.495,.329],.064,grape,5,.096);
 ball(0,.16,.079,.269,.138,.176,0xe1d2ba);
 for(let i=0;i<11;i++)ball(.264*cos(i*PI/10),.069+.202*sin(i*PI/10),.133,.058,.063,.073,0xc1aca2,5,3);
 }
 let c=drunk?0xc68668:skin;
 ball(0,-.02,0,.266,.294,.245,c,8,6);
 if(drunk){
 ball(0,-.161,.053,.257,.216,.219,0x6f5145,8,5);
 box(0,-.105,.061,.439,.155,.35,c);
 }
 if(!baba){
 for(let i of [-1,1])ball(i*.263,-.023,0,.052,.085,.044,c,6,4);
 let col=kid?cap:0x222330;
 tube(0,.247,0,.289,.22,col,10,.187);
 tube(0,.154,0,.316,.108,col,10,.292);
 if(kid){tube(0,.162,0,.317,.04,cream,10);ball(0,.382,0,.088,.078,.093,cream)}
 else{box(.023,.164,.306,.16,.088,.018,0x59514d);for(let i of [-1,1])box(i*.213,.067,-.052,.056,.17,.243,0x49372e)}
 }
 for(let i of [-1,1]){
 let x=i*.111;
 if(baba){
 rod([x,.001,.217],[x,.001,.256],.11,0x322330,8);
 rod([x,.001,.256],[x,.001,.265],.084,0xffdfa8,8);
 box(i*.221,.043,.164,.038,.024,.18,0x3f2a23)
 }
 let ey=baba?.272:.232;
 ball(x,-.006,ey,.069,drunk?.024:.047,.018,0xffefd4,7,3);
 box(i*.096,-.009,ey+.019,.035,drunk?.034:.054,.021,0x191524);
 pose(i*.12,.059,ey+.029,0,0,.34*i);box(0,0,0,.172,baba?.035:.044,.025,baba?0x6c5853:0x37221e);pop();
 if(baba||drunk)ball(i*.16,-.085,.183,.064,.039,.036,drunk?0xc16150:0xd4775f,6,4);
 }
 ball(0,-.066,.268,drunk?.086:.049,drunk?.095:.055,drunk?.084:.048,drunk?0xc34036:0xe28659,6,4);
 if(drunk){
 for(let i of [-1,1]){pose(.062*i,-.143,.26,0,0,-.25*i);box(0,0,0,.129,.053,.064,0x3c2927);pop()}
 box(0,-.197,.274,.116,.032,.025,0x241422);
 rod([.034,-.201,.273],[.126,-.234,.5],.015,cream,6);
 rod([.126,-.234,.5],[.136,-.237,.536],.015,0xff541c,6,.015,9)
 }else{
 pose(0,-.161,.216,0,0,kid?.16:-.08);box(0,0,0,kid?.187:.124,kid?.071:.036,.049,0x572326);
 if(kid){box(0,.014,.026,.154,.031,.011,0xffedc8);box(.027,.014,.033,.036,.031,.011,0x4d201d)}
 pop()
 }
 pop()
}
function bottle(x,y,z){
 pose(x,y,z);tube(0,-.077,0,.073,.241,0x305436);tube(0,-.069,0,.074,.124,0xe1ceb0);box(0,-.077,.068,.077,.046,.011,0xaf3924);
 tube(0,.065,0,.069,.061,0x3e6543,7,.035);tube(0,.153,0,.032,.164,0x35522b);tube(0,.234,0,.043,.024,0xaf8034);pop()
}
function people(){
 for(let i=0;i<3;i++){
 let baba=i===0,kid=i===1,c=[coat,skyblue,pine][i],leg=[.59,.487,.805][i],shoulder=[1.216,.938,1.465][i];
 part('b'+i,()=>{
 if(baba){
 tube(0,.556,-.038,.432,.486,0x39334a,9,.319);
 tube(0,.376,-.038,.427,.048,0x926464,9,.418);
 ball(0,.96,-.034,.434,.506,.323,coat,9,6);
 tube(0,.873,0,.448,.527,coat,9,.378);
 for(let j=0;j<4;j++)ball(.012,.759+j*.138,.401-j*.016,.038,.038,.024,0xc29151,5,3);
 tube(0,1.261,0,.395,.121,0x342536,9,.326);
 for(let s of [-1,1]){
 pose(.135*s,1.27,.269,0,0,.558*s);box(0,0,0,.179,.211,.112,0x402b42);pop();
 }
 face(i,1.562,.155,1.052)
 }else if(kid){
 tube(0,.756,0,.291,.557,c,8,.304);
 tube(0,.51,0,.303,.095,0x202b48);box(0,.761,.279,.026,.483,.035,cream);
 tube(0,.894,0,.318,.129,cap,8);tube(0,.996,0,.304,.092,cream,8);
 tube(0,1.064,0,.231,.127,0x152540);face(1,1.253,.053,.875)
 }else{
 tube(0,.832,0,.335,.304,0x322e39);
 ball(0,1.177,0,.474,.513,.339,pine,8,6);
 box(0,1.194,.291,.358,.617,.112,0xd6cbb2);
 for(let j=0;j<7;j++)box(0,.955+.079*j,.354,.367,.035,.022,0x2a3450);
 for(let s of [-1,1]){
 pose(.278*s,1.226,.214,0,0,-.138*s);box(0,0,0,.222,.737,.215,pine);
 box(0,-.187,.12,.159,.151,.034,0x374439);
 box(0,.191,.118,.186,.058,.054,0x3a4237);pop()
 }
 tube(0,1.629,0,.184,.235,skin);face(2,1.887,.087,1.054)
 }
 });
 part('l'+i,()=>{
 let pants=baba?0x8a6b5a:kid?0x1d355d:0x322c3b;
 tube(0,-leg*.41,0,kid?.09:.115,leg*.82,pants,6,kid?.118:.154);
 if(kid)for(let x of [-.102,.102])box(x,-leg*.41,0,.012,leg*.71,.038,cream);
 box(0,-leg+.095,.044,baba?.186:kid?.177:.238,.167,kid?.278:.353,kid?0xded7c3:boot);
 if(kid)box(0,-leg+.029,.044,.18,.043,.289,cap);
 if(baba)tube(0,-leg+.204,0,.121,.198,boot,7,.117)
 });
 for(let s of [-1,1])part('a'+i+(s==-1?'L':'R'),()=>{
 let r=kid?.096:.129,x=s*.067,y=kid?-.241:-.329,u=kid?-.399:baba?-.574:-.556,v=kid?.238:baba?.134:.284;
 ball(0,-.041,0,r*1.16,r*1.16,r*1.16,c);rod([0,-.021,0],[x,y,0],r*1.11,c,7,r*.97);rod([x,y,0],[x,u,v],r,c,7,r*.86);
 if(kid){
 for(let j of [-.03,.03])rod([s*.095,0,j],[x+s*.095,y,j],.012,cream,4);
 rod([x,y,0],[x,y*.66,0],r*1.035,cap,7)
 }
 ball(x,u-.067,v,.103,.117,.109,skin,6,4);
 if(baba&&s===-1){
 pose(x-.074,u-.055,v+.045,0,-.034,.1);
 for(let k of [-1,1])rod([0,0,0],[k*.204,-.251,0],.033,0xffedd2,5);
 box(0,-.421,0,.466,.446,.245,0xf7ecd9);
 tube(0,-.28,0,.176,.162,0xffefd8,6,.144);
 printAt('bag',0,-.38,.198,.312,.306,0xffffff,4);
 printAt('bags',0,-.571,.134,.373,.075,0xffffff,4);
 pop()
 }else if(i==2&&s==1)bottle(x,u-.183,v+.052);
 else if(kid&&s==1){
 for(let q of [-1,1])rod([x,u,.259],[x+q*.111,u+.189,.239],.027,0xa67438);
 rod([x-.109,u+.189,.239],[x+.109,u+.189,.239],.012,black)
 }else if(baba&&s==1){tube(x,u-.309,v+.07,.031,.867,0x5a3122);ball(x,u+.12,v+.07,.068,.068,.068,0x966b39)}
 })
 }
}
people();
let steel=0x5c6171,iron=0x272938,ridge=0xb0b1a8,orange=0xec5125,trim=0xc28a4b,glove=0x252734;
function hand(x,y,z,left=false){
 pose(x,y,z,0,0,left?.15:-.11);
 rod([left?-.28:.188,-.275,.474],[.0,-.036,.092],.158,0x4d544c,8,.103);
 rod([.0,-.036,.086],[.0,-.027,.159],.109,0x191d2b,8,.12);
 box(0,0,0,.186,.189,.2,glove);box(0,.052,.072,.161,.083,.084,0x494953);
 for(let j=0;j<3;j++){box(0,-.077+j*.054,-.083,.202,.041,.056,black);box(.033*(left?-1:1),.011,.122+j*.007,.049,.05,.024,orange)}
 pop()
}
function bore(x,y,z,r,l,c,n=8,t=r){rod([x,y,z],[x,y,z-l],r,c,n,t)}
part("revolver",()=>{
 hand(.0,-.153,.057);
 pose(0,-.12,.024,0,-.28);box(0,0,0,.132,.32,.153,0x2c2221);pop()
 bore(0,.0,-.14,.122,.474,steel);
 box(0,.085,-.446,.204,.202,.701,steel);
 box(0,.018,-.472,.178,.132,.677,iron);
 box(0,.077,-.791,.238,.235,.148,0x3c404e);
 box(0,.073,-.681,.223,.228,.062,orange);
 bore(0,.072,-.818,.091,.129,iron);bore(0,.073,-.927,.098,.033,steel);
 box(0,.194,-.365,.13,.043,.607,ridge);
 box(0,.229,-.702,.032,.083,.067,iron);
 box(0,.258,-.702,.024,.038,.072,orange,9);
 for(let i=0;i<4;i++)box(0,.096,-.397-i*.061,.216,.056,.031,black);
 bore(0,-.005,.0,.174,.308,iron,10);
 bore(0,-.005,.008,.181,.039,steel,10);bore(0,-.005,-.239,.182,.043,trim,10);
 for(let j=0;j<6;j++){let a=j*T/6;bore(.121*cos(a),-.005+.121*sin(a),.016,.041,.03,0x34282b);
 bore(.121*cos(a),-.005+.121*sin(a),.021,.029,.008,trim)}
 box(0,.038,.039,.125,.282,.126,iron);box(0,.06,.109,.081,.109,.039,steel);box(0,.113,.121,.068,.028,.042,orange,9);
 for(let s of [-1,1]){box(.064*s,.186,.044,.037,.089,.073,iron);box(.064*s,.207,.083,.028,.025,.01,orange,9)}
 box(0,.018,-.134,.377,.121,.246,0x6c7180);
 pose(-.192,.02,-.135,-PI/2);printAt("name0",0,0,0,.196,.08);pop()
});
part("shotgun",()=>{
 hand(0,-.177,.106);
 for(let i of [-1,1]){
 bore(i*.103,.046,-.111,.112,1.045,0x535663,10);
 bore(i*.103,.046,-.994,.119,.061,trim);bore(i*.103,.046,-1.108,.12,.073,iron);
 for(let j=0;j<5;j++)box(i*.16,.126,-.611-j*.062,.071,.048,.038,black)
 }
 box(0,.149,-.648,.107,.048,1.017,iron);
 box(0,.175,-1.073,.038,.061,.046,orange,9);
 box(0,-.025,-.073,.407,.257,.531,0x513637);
 box(0,.036,-.153,.452,.255,.364,0x404655);
 for(let s of [-1,1]){box(s*.193,.05,.052,.082,.187,.142,steel);box(s*.203,.061,.126,.058,.069,.018,trim)}
 box(0,.048,.16,.344,.169,.139,iron);
 printAt('name1',0,.051,.232,.262,.097);
 box(0,.151,.119,.317,.046,.059,orange);
 box(0,-.101,-.618,.339,.169,.501,0x9e5132);
 for(let j=0;j<8;j++)box(0,-.106,-.441-j*.052,.345,.164,.017,0x562e25);
 box(0,.0,-.361,.44,.283,.056,trim)
});
part("support",()=>hand(-.117,-.201,-.594,true));
part("bottle",()=>bottle(0,0,0));
part("rock",()=>ball(0,0,0,.144,.14,.141,0xff9933,7,4,9));
part("tin",()=>{tube(0,0,0,.108,.265,0xb2a480);tube(0,0,0,.112,.213,red);printAt('star',0,0,.115,.121,.125)});
part("shell",()=>bore(0,0,0,.024,.092,trim));
