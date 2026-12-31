function arena(k,f){
 for(let a of [colliders,spawns,glows,lamps])a.length=0;
 part(k,f);fs.writeFileSync('game/art/'+k+'.json',JSON.stringify({colliders,spawns,glows,lamps}))
}
function wall(x,z,w,d,h,c,y=0){box(x,y+h*.5,z,w,h,d,c,1);block(x,z,w,d,h,y)}
function banner(k,x,y,z,w,h,c=0xab2c24){box(x,y,z,w,h,.12,c,1);printAt(k,x,y,z+.07,w*.97,h*1.1,0xffffff,4)}
function lightBar(x,z,y){
 for(let s of [-1,1])tube(x+s*1.27,y+.66,z,.021,1.32,metal,5)
 box(x,y,z,3.36,.16,.36,metal);
 box(x,y-.09,z,3.16,.06,.32,0xffe6b2,9);glow(x,y-.16,z,1.65,0xffd094,.6)
}
function truss(z,w,y){
 for(let h of [y,y+1.4])box(0,h,z,w*2,.18,.16,metal);
 for(let j=0;j<20;j++)rod([w*(j/10-1),y+j%2*1.4,z],[w*((j+1)/10-1),y+(1-j%2)*1.4,z],.075,0x504248,4)
}
function arc(x,z,r,c){
 let f=(i,r)=>pt(x+r*sin(T*i/64),.009,z+r*cos(T*i/64));
 for(let i=0;i<64;i++)q(f(i,r),f(i,r+.11),f(i+1,r+.11),f(i+1,r),c,10)
}
function panel(x,z,w){
 box(x,1.68,z,w,3.36,.41,0x39706a,1);box(x,3.31,z,w,.18,.44,0x243f41);box(x,.16,z,w,.32,.52,0x2b383e);
 for(let j=0;j<w*2.3;j++){
  let a=x+rand(-w*.47,w*.47),y=rand(.2,3.24),c=pick([0x98877a,0x89827a,0x2b5957,0x315e5c]);
  for(let v=0;v<4;v++)plate(a+rand(-.15,.15),y+rand(-.17,.17),z+.21+v*.001,rand(.05,.41),rand(.062,.23),c,1)
 }
}
function panes(x,z,y,w,h,warm){
 box(x,y,z,w+.36,h+.36,.2,0x4c4445)
 for(let i=-1;i<2;i++)for(let j=-1;j<2;j++){
  let a=x+w*i/3,b=y+j*h/3,c=pick(warm?[0xefaf83,0xda8f6b,0xffd5a1]:[0x8299a2,0xa98176,0xc99a7c]);
  plate(a,b,z+.13,w/3-.071,h/3-.071,rnd()<.129?0x494455:c,9)
  if(rnd()<.2)q(pt(a-w/6+.03,b-h/6+.03,z+.143),pt(a+w/6-.03,b-h/6+.03,z+.14),pt(a-w/6+.03,b+.5,z+.14),null,0x45444d)
 }
 box(x,y-h/2-.13,z,w+.49,.17,.57,0xa3977e,1);
 if(warm)glow(x,y,z+.35,4.1,0xfc8b3a,.55)
}
function desk(x,z,down){
 pose(x,0,z,rand(-.44,.51));block(0,0,1.96,1.09,.95);
 if(down)pose(0,.46,.42,0,PI/2);
 box(0,.912,0,2,.114,.881,0xb88b59,1);box(0,.65,.37,1.87,.36,.059,0x7d4e32);
 for(let s of [-1,1]){
  box(.882*s,.475,0,.081,.88,.084,0x2d4643);box(.882*s,.066,0,.085,.13,.795,0x28383c)
 }
 if(!down)flat(.28,.972,-.09,.44,.32,0xbdb49d,9);else pop();
 pop()
}
function lockers(x){
 block(x,-24.62,4,.74,2.27);
 for(let i=-3;i<3;i++){
  let a=x+(i+.5)*.64;
  box(a,1.11,-24.62,.627,2.22,.69,0x282936,1);
  pose(a-.292,1.14,-24.26,rnd()<.24?-.73:0);
  box(.29,0,0,.58,2.09,.069,pick([0x53686d,0x535c63,0x637471,0x836457]),1);
  box(.48,.05,.056,.061,.21,.061,black);
  for(let j=0;j<4;j++)box(.28,.72+j*.066,.037,.35,.03,.015,metal);pop()
 }
}
arena('school',()=>{
 let white=0xdbc9a2;
 flat(0,-.013,0,53,53,0x453f42,9);
 for(let i=-86;i<=86;i++){
  let x=i*.30,z=-26;
  for(let j=0;z<26;j++){
   let l=j==0?rand(.16,6):rand(3.,8.);
   flat(x,0,z+l/2,.294,l-.014,abs(x)>13?pick([0x72635c,0x6a5b53,0x625650]):pick([0xb5794c,0xb4774e,0xa46942,0x9f6643,0xa57352]),10);z+=l
  }
 }
 flat(0,.002,0,18.85,.111,white,10);arc(0,0,3.19,white);arc(0,0,2.92,red);
 block(0,0,52,52,.27,12.43);
 for(let i=0;i<4;i++){
  pose(0,0,0,i*PI/2);
  wall(0,-25.9,53,.66,12.8,0xbfb297);panel(0,-25.41,51);
  if(i%2==0){
   flat(9.42,.002,0,.12,35,white,10);flat(0,.003,-17.48,18.95,.13,white,10);
   flat(0,.003,-14.55,5.98,5.68,0x923d2b,10);flat(0,.006,-11.66,6.02,.12,white,10);
   for(let x of [-3,3])flat(x,.006,-14.52,.118,5.83,white,10);
   arc(0,-11.68,2.66,white);
   banner(i?'school':'sport',0,8.03,-25.24,18.9,2.12);
   for(let s of [-1,1]){
    banner('star',10.91*s,7.31,-25.27,2.09,4.49);
    for(let j=0;j<2;j++)panes((16.8+j*5)*s,-25.35,6.41,4,5.41,i==2);
    rod([s*1.24,4.16,-20.65],[s*1.24,7.67,-25.25],.091,metal);
    rod([s*1.24,3.38,-20.65],[s*1.24,3.95,-25.25],.072,metal);
    plate(s*.565,3.815,-20.552,.08,.66,0xa23e27);
    box(s*.87,1.63,-24.95,1.68,3.26,.08,0x745041);box(s*.873,2.43,-24.89,1.25,.98,.09,0x2f3440);
    for(let j=0;j<3;j++){let z=-4.8-j*4.46;wall(s*10.86,z,1.08,3.76,.53,0x785143);box(s*10.86,.559,z,1.18,.12,3.84,0xb18560)}
   }
   printAt('clock',0,10.51,-25.36,2.18,2.18,0xffffff,4);
   box(0,3.94,-20.65,3.12,1.92,.17,white,1);block(0,-20.65,3.12,.17,1.92,2.98);
   for(let h of [3.45,4.18])plate(0,h,-20.551,1.21,.08,0xa23e27);
   let f=(i,y,r)=>[r*cos(T*i/14),y,-20.07+r*sin(T*i/14)];
   for(let j=0;j<14;j++){
    rod(f(j,3.43,.45),f(j+1,3.43,.45),.035,red);
    if(j!=4&&j!=5)for(let s of [-1,1])rod(f(j,3.43,.45),f(j+s,2.85,.237),.011,white,4)
   }
   lockers(-7.8);banner('exit',0,3.92,-25.02,2.48,.61,0x21826a);
   for(let a=4;a<10;a+=2){
    for(let s of [-.94,.94])box(a+s,2.41,-24.93,.12,4.81,.16,0xd1a06b);
    for(let k=1;k<15;k++)box(a,.32*k,-24.94,1.9,.069,.09,0xb58354)
   }
   desk(6,-8,true);desk(-5.6,-8.5,false)
   for(let k=0;k<3;k++){
    pose(rand(-8,-3),.226,rand(4,8),rand(0,2),rand(0,2));
    ball(0,0,0,.228,.228,.228,0xb45223,10,7);
    for(let j=0;j<3;j++){
     pose(0,0,0,j==1?PI/2:0,j==2?PI/2:0);
     for(let n=0;n<14;n++)rod([.225*cos(n*T/14),.225*sin(n*T/14),0],[.225*cos((n+1)*T/14),.225*sin((n+1)*T/14),0],.011,black,4);pop()
    }pop()
   }
  }else{
   for(let j=-4;j<=4;j++){
    panes(j*5.48,-25.34,4.61,4.45,5.25,i==1);
    panes(j*5.55,-13.02,9.58,4.83,3.23,i==1)
   }
   for(let j=-2;j<=2;j++)lockers(j*10);
   for(let j=0;j<4;j++){
    let x=[-22,-7.7,7.7,22][j],w=j==0||j==3?7.15:6.7;
    wall(x,-13,w,.71,8.28,0xbfb297);panel(x,-12.75,w);
    banner('sign'+(j+1),x,4.25,-12.57,4.12,.92,0x315265);
    box(x,2.05,-12.49,4.8,2.15,.19,0x704534);printAt('board',x,2.04,-12.38,4.58,1.921);
    for(let s of [-1,1])box(x+s*w*.5,4.04,-13,.31,8.1,1.21,0x53605b,1);
    pose(x,0,-13.372,PI);printAt('graff',0,2.39,.01,3.7,2.63);pop()
   }
   wall(0,-13,51,.56,4.83,0x837c6c,7.59);wall(0,-19.5,51,13.1,.52,0x635851,7.46);
   for(let j=-3;j<=3;j++){
    lightBar(j*7,-19,6.33);
    if(!j)continue;
    desk(j*6.94,-16.85,j%2==1);desk(j*6.94+1.2,-20.44,false)
   }
   for(let x of [-13.3,13.3]){wall(x,-20.87,.62,5.68,5.94,0x8f7c67);wall(x,-20.87,.65,5.75,2.98,0x366267)}
  }pop()
 }
 for(let j=-4;j<=4;j++){
  let z=j*6;truss(z,13.76,10.72);
  for(let x of [-6.5,6.5]){
   if(!(j==0&&x<0||j==1&&x>0))box(x,12.48,z,12.93,.21,5.94,0x716156,1);
   if(j%2==0)lightBar(x,z,9.33)
  }
  if(abs(j)%2==1){
   line([-13,9.38,z],[13,10.5,z+2],2,.048,black);
   for(let i=0;i<19;i++){
    let t=(i+.42)/19,x=-13+26*t,y=9.38+t*1.12-8*t*(1-t);
    q(pt(x-.39,y+.016,z+t*2),pt(x+.39,y+.016,z+t*2),pt(x+.025,y-.86,z+t*2+.12),null,[0xc93f25,0xc49951,0x4c8279][i%3],9);
   }
  }
 }
 for(let i=0;i<298;i++){
  let x=rand(-24.7,24.7),z=rand(-24.7,24.7);
  if(abs(x)<5.16&&rnd()<.64)continue;
  pose(x,.012+i*.00003,z,rand(0,T));
  if(i%3)flat(0,0,0,.287,.362,pick([0xbaac97,0xd0b99a,0xb3a999]),10);
  else box(0,.022,0,rand(.165,.24),.08,rand(.32,1.77),pick([0x544943,0x5e4940,0x654b3d]));pop()
 }
 for(let [x,z] of [[-3,2],[3,-6],[-8,-13],[8,14],[-22,10],[22,-10],[-19,-2],[19,2],[-9,21],[9,-21],[0,22],[0,-22]])spawns.push([x,0,z])
});
arena('lab',()=>{
 flat(0,-.02,0,53,53,0x1b1d25,9);
 for(let i=-12;i<=12;i++)for(let j=-12;j<=12;j++)flat(i*2,0,j*2,1.98,1.98,pick([0x484c54,0x3a424e,0x39404a]),9);
 for(let i=0;i<4;i++){
  pose(0,0,0,i*PI/2);wall(0,-25.54,52,.67,11,0x39414b);box(0,2.48,-25.12,51,.35,.25,yel);
  for(let j=-5;j<=5;j++){box(j*4.64,5,-25.03,.34,10,.44,metal);box(j*4.64,5,-24.79,.11,6,.05,0x6cddcc,9)}
  banner(['shoot','prop','lab','weapons'][i],0,6.18,-24.53,13.91,2.11,0xc86528);pop()
 }
 for(let z=-24;z<=24;z+=6){truss(z,26,8.72);for(let x of [-18,-6,6,18])lightBar(x,z,7.47)}
 wall(0,0,52,52,.29,0x33303b,10.47);
 wall(-7,2,17,.47,5.33,0x21283a);banner('subjects',-7,4.38,2.37,10.27,1.39,0xb03823);
 for(let j=0;j<5;j++){
  let x=-13+j*3;
  tube(x,.154,4.5,1.2,.31,0x2c2c39,12);
  tube(x,.31,4.5,1.2,.045,j==4?0x67f8d4:0xff823c,12,1.2,9);
  tube(x,.354,4.5,1.1,.072,0x554f51,12);block(x,4.5,2.12,2.12,.39)
 }
 for(let i=0;i<2;i++){
  if(i)pose(0,0,0,PI);
  wall(i?-9:9,i?-18:4,13,.62,4.4,0x252b38);
  banner(i?'prop':'weapons',i?-9:9,3.51,(i?-18:4)+.4,8.52,1.36,0x246475);
  for(let j=0;j<4;j++){
   let x=(4.5+3*j)*(i?-1:1),z=i?-15.63:6.28;
   wall(x,z,2.65,1.64,.87,0x69717a);box(x,.914,z,2.7,.106,1.68,yel);
   printAt('stripe',x,.22,z+.842,2.67,.324)
   if(!i&&j<3)printAt('name'+j,x,.601,z+.845,1.85,.65,0xffffff,4)
  }if(i)pop()
 }
 for(let j=-2;j<=2;j++){
  let x=j*4.73,z=-21+j*j*2.44;
  wall(x,z,.24,.28,1.79,0x76757d);box(x,1.86,z,2.01,2.01,.12,black);
  printAt('target',x,1.86,z+.079,1.91,1.91,0xffffff,4);flat(x,.005,(z+1)/2,.081,1-z,0xe4ac50,9)
 }
 for(let i=0;i<5;i++){wall(-21,12-6*i,4.81,4,i+1,0x58606c);box(-21,i+.98,12-6*i,4.87,.098,4.1,0xff9939,9)}
 for(let [x,z] of [[-5,-5],[7,-7],[16,-4],[-18,-6],[17,12],[-6,17],[21,2],[3,-11],[-3,-10],[2,21],[-11,19],[11,22]])spawns.push([x,0,z])
})
