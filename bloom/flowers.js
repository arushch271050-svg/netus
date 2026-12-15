/* Words in Bloom · ช่อดอกไม้การ์ตูน 8 แบบ (วาดเองด้วย canvas ไม่ใช้รูปจากที่อื่น)
   BLOOM.draw(ctx, id, size, {outline:true}) วาดช่อเต็มขนาด size×size
   ใช้ทั้งในฟอร์ม (รูปให้เลือก) และในเว็บ (เป็นแม่แบบให้ตัวหนังสือมาเรียงเป็นช่อ) */
(function(){
const TAU=Math.PI*2;
function rng(seed){return function(){seed|=0;seed=seed+0x6D2B79F5|0;let t=Math.imul(seed^seed>>>15,1|seed);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}}
let OUT=false;
function F(g,c){g.fillStyle=c;g.fill();if(OUT){g.lineWidth=4;g.strokeStyle='rgba(6,8,7,.55)';g.stroke()}}
function petal(g,x,y,len,wid,ang){g.save();g.translate(x,y);g.rotate(ang);g.beginPath();g.moveTo(0,0);
  g.bezierCurveTo(wid,-len*.22,wid*.95,-len*.85,0,-len);g.bezierCurveTo(-wid*.95,-len*.85,-wid,-len*.22,0,0);g.closePath();g.restore()}
function ell(g,x,y,rx,ry,a){g.beginPath();g.ellipse(x,y,rx,ry,a||0,0,TAU)}
function circ(g,x,y,r){g.beginPath();g.arc(x,y,r,0,TAU)}
function ruffle(g,x,y,R,amp,fr,ph){g.beginPath();for(let i=0;i<=120;i++){const a=i/120*TAU,rr=R+amp*Math.sin(fr*a+ph)+amp*.4*Math.sin(fr*2.3*a+ph*1.7);i?g.lineTo(x+Math.cos(a)*rr,y+Math.sin(a)*rr):g.moveTo(x+Math.cos(a)*rr,y+Math.sin(a)*rr)}g.closePath()}

const TIE={x:500,y:790};
function stems(g,heads){g.lineCap='round';
  for(const h of heads){const sx=h.x,sy=h.y+h.r*.55;g.beginPath();g.moveTo(sx,sy);g.quadraticCurveTo(sx*.55+TIE.x*.45,sy+(TIE.y-sy)*.55,TIE.x+(sx-TIE.x)*.06,TIE.y);
    if(OUT){g.strokeStyle='rgba(6,8,7,.55)';g.lineWidth=17;g.stroke()}g.strokeStyle='#3f9b4b';g.lineWidth=11;g.stroke()}
  for(let k=-3;k<=3;k++){g.beginPath();g.moveTo(TIE.x+k*7,TIE.y);g.lineTo(TIE.x+k*20,968);if(OUT){g.strokeStyle='rgba(6,8,7,.55)';g.lineWidth=17;g.stroke()}g.strokeStyle=k%2?'#358a41':'#46a653';g.lineWidth=12;g.stroke()}}
function leaves(g,list){for(const [x,y,len,ang] of list){petal(g,x,y,len,len*.32,ang);F(g,'#4cae5b');
  g.save();g.translate(x,y);g.rotate(ang);g.beginPath();g.moveTo(0,0);g.lineTo(0,-len*.85);g.strokeStyle='#2f7d3b';g.lineWidth=5;g.stroke();g.restore()}}
function bow(g){const c='#8ff0c2',d='#4fc796';
  petal(g,TIE.x-6,TIE.y+6,120,30,2.75);F(g,d);petal(g,TIE.x+6,TIE.y+6,120,30,-2.75);F(g,d);
  ell(g,TIE.x-58,TIE.y-4,62,30,-.38);F(g,c);ell(g,TIE.x+58,TIE.y-4,62,30,.38);F(g,c);
  ell(g,TIE.x-58,TIE.y-4,30,12,-.38);F(g,d);ell(g,TIE.x+58,TIE.y-4,30,12,.38);F(g,d);circ(g,TIE.x,TIE.y,24);F(g,'#b8ffdc')}
const LEAVES=[[440,700,150,-1.05],[560,700,150,1.05],[400,640,140,-1.5],[600,640,140,1.5],[470,720,120,-.55],[530,720,120,.55]];

/* ---------- หัวดอกแต่ละแบบ ---------- */
function rose(g,h,R){const P=[['#e23b5a','#b81f3f','#ff7d95'],['#ff5c8a','#d93a6a','#ffa3bd'],['#f2445c','#c42846','#ff8aa0']][h.v%3],r=h.r;
  for(let k=0;k<7;k++){const a=k/7*TAU+h.v;ell(g,h.x+Math.cos(a)*r*.48,h.y+Math.sin(a)*r*.46,r*.52,r*.42,a);F(g,P[0])}
  circ(g,h.x,h.y,r*.68);F(g,P[1]);g.lineCap='round';
  for(let k=0;k<4;k++){g.beginPath();g.arc(h.x+k*r*.035,h.y-k*r*.03,r*(.58-k*.13),.4+k*1.3,.4+k*1.3+3.9);g.strokeStyle=k%2?P[0]:P[2];g.lineWidth=r*.11;g.stroke()}
  circ(g,h.x+r*.1,h.y-r*.08,r*.1);F(g,P[1])}
function tulip(g,h){const P=[['#ff6f9f','#ff4f87','#ffc0d6'],['#ff8a5c','#ff6a3d','#ffd0b8'],['#b98cff','#9a66f5','#e2d1ff']][h.v%3],r=h.r;
  petal(g,h.x-r*.18,h.y+r*.72,r*1.55,r*.56,-.32);F(g,P[0]);petal(g,h.x+r*.18,h.y+r*.72,r*1.55,r*.56,.32);F(g,P[0]);
  petal(g,h.x,h.y+r*.78,r*1.58,r*.62,0);F(g,P[1]);g.beginPath();g.moveTo(h.x-r*.05,h.y+r*.5);g.quadraticCurveTo(h.x-r*.16,h.y-r*.2,h.x-r*.06,h.y-r*.6);g.strokeStyle=P[2];g.lineWidth=r*.1;g.lineCap='round';g.stroke()}
function sunflower(g,h){const r=h.r;
  for(let k=0;k<18;k++){petal(g,h.x,h.y,r,r*.2,k/18*TAU);F(g,'#ffc62e')}
  for(let k=0;k<18;k++){petal(g,h.x,h.y,r*.8,r*.15,(k+.5)/18*TAU);F(g,'#f2a40c')}
  circ(g,h.x,h.y,r*.46);F(g,'#6b3e1f');const R=rng(7+h.v);for(let k=0;k<26;k++){const a=R()*TAU,d=Math.sqrt(R())*r*.38;circ(g,h.x+Math.cos(a)*d,h.y+Math.sin(a)*d,r*.045);g.fillStyle='#9a5d2c';g.fill()}}
function lavender(g,h){const r=h.r;for(let j=0;j<12;j++){const yy=h.y-r*1.5+j*r*.19,w=r*(.1+.04*Math.sin(j*.6)),c=j%2?'#9b7be0':'#b89cf2';
    ell(g,h.x-w*.9,yy,r*.15,r*.11,-.5);F(g,c);ell(g,h.x+w*.9,yy+r*.05,r*.15,r*.11,.5);F(g,j%2?'#b89cf2':'#8a68d6')}
  ell(g,h.x,h.y-r*1.62,r*.1,r*.13,0);F(g,'#c9b2ff')}
function hydrangea(g,h){const P=[['#5d86e6','#7aa8ff','#a9c8ff','#c7b6ff'],['#8f6fe0','#b59cff','#d6c6ff','#f0b8e6'],['#e06aa8','#f5a6d8','#ffd0ea','#c7b6ff']][h.v%3],r=h.r;
  circ(g,h.x,h.y,r*1.02);F(g,P[0]);const R=rng(11+h.v*5);
  for(let k=0;k<38;k++){const a=R()*TAU,d=Math.sqrt(R())*r*.84,x=h.x+Math.cos(a)*d,y=h.y+Math.sin(a)*d,c=P[1+(k%3)],s=r*.12,o=R()*TAU;
    for(let q=0;q<4;q++){circ(g,x+Math.cos(o+q*TAU/4)*s*.8,y+Math.sin(o+q*TAU/4)*s*.8,s*.72);g.fillStyle=c;g.fill()}circ(g,x,y,s*.3);g.fillStyle='#fff6d6';g.fill()}}
function lily(g,h){const P=[['#ff8fb1','#e0507f','#a8264f'],['#ffffff','#ffb3c9','#d43f6f'],['#ff9e6b','#f26a3a','#a8401f']][h.v%3],r=h.r;
  for(let k=0;k<6;k++){const a=k/6*TAU+h.v*.3;petal(g,h.x,h.y,r*1.18,r*.3,a);F(g,P[0]);petal(g,h.x,h.y,r*.85,r*.07,a);g.fillStyle=P[1];g.fill()}
  const R=rng(3+h.v);for(let k=0;k<22;k++){const a=R()*TAU,d=r*(.25+R()*.45);circ(g,h.x+Math.cos(a)*d,h.y+Math.sin(a)*d,r*.03);g.fillStyle=P[2];g.fill()}
  for(let k=0;k<6;k++){const a=k/6*TAU+.5;g.beginPath();g.moveTo(h.x,h.y);g.lineTo(h.x+Math.cos(a)*r*.62,h.y+Math.sin(a)*r*.62);g.strokeStyle='#d8f2a0';g.lineWidth=r*.035;g.stroke();
    ell(g,h.x+Math.cos(a)*r*.66,h.y+Math.sin(a)*r*.66,r*.09,r*.045,a);g.fillStyle='#e8742a';g.fill()}}
function daisy(g,h){const r=h.r;for(let k=0;k<20;k++){petal(g,h.x,h.y,r,r*.14,k/20*TAU);F(g,'#f6f6f0')}
  for(let k=0;k<20;k++){petal(g,h.x,h.y,r*.7,r*.09,(k+.5)/20*TAU);g.fillStyle='#d9dbd2';g.fill()}
  circ(g,h.x,h.y,r*.32);F(g,'#ffcf3a');circ(g,h.x,h.y,r*.2);g.fillStyle='#f0a500';g.fill()}
function peony(g,h){const P=[['#f7a1c0','#f589ae','#ffc3d8','#e86f98'],['#ffd1dc','#ffb7c9','#fff0f4','#f59ab3'],['#e8577f','#d63d67','#ff8fae','#b8294f']][h.v%3],r=h.r;
  ruffle(g,h.x,h.y,r,r*.09,9,h.v);F(g,P[0]);ruffle(g,h.x,h.y-r*.04,r*.8,r*.08,8,1+h.v);F(g,P[3]);ruffle(g,h.x,h.y-r*.07,r*.66,r*.08,7,2);F(g,P[1]);
  ruffle(g,h.x,h.y-r*.1,r*.46,r*.07,6,3);F(g,P[2]);ruffle(g,h.x,h.y-r*.12,r*.26,r*.05,5,4);F(g,P[1]);
  g.lineCap='round';for(let k=0;k<5;k++){const a=k/5*TAU+.3;g.beginPath();g.arc(h.x+Math.cos(a)*r*.3,h.y-r*.1+Math.sin(a)*r*.3,r*.22,a+1.6,a+3.2);g.strokeStyle=P[3];g.lineWidth=r*.04;g.stroke()}}

const DOME7=[[500,250,95],[350,318,90],[650,318,90],[245,440,85],[755,440,85],[415,452,92],[588,458,92]];
const L=(arr)=>arr.map((a,i)=>({x:a[0],y:a[1],r:a[2],v:i}));
const DEF={
  rose:{th:'กุหลาบ',en:'Rose',heads:L(DOME7),head:rose},
  tulip:{th:'ทิวลิป',en:'Tulip',heads:L(DOME7.map(a=>[a[0],a[1]+10,a[2]*.92])),head:tulip},
  sunflower:{th:'ทานตะวัน',en:'Sunflower',heads:L([[500,250,118],[318,362,108],[682,362,108],[405,505,104],[598,510,104]]),head:sunflower},
  lavender:{th:'ลาเวนเดอร์',en:'Lavender',heads:L([[500,330,95],[420,350,92],[580,350,92],[345,395,90],[655,395,90],[275,455,86],[725,455,86],[460,420,88],[540,425,88]]),head:lavender},
  hydrangea:{th:'ไฮเดรนเยีย',en:'Hydrangea',heads:L([[500,268,150],[330,432,140],[670,432,140]]),head:hydrangea},
  lily:{th:'ลิลลี่',en:'Lily',heads:L([[500,250,112],[322,360,106],[678,360,106],[410,500,104],[592,505,104]]),head:lily},
  daisy:{th:'เดซี่',en:'Daisy',heads:L([[500,230,78],[380,280,74],[620,280,74],[280,370,72],[720,370,72],[430,390,76],[570,392,76],[340,490,72],[660,490,72],[500,500,74]]),head:daisy},
  peony:{th:'พีโอนี',en:'Peony',heads:L([[500,262,122],[322,375,112],[678,375,112],[408,512,108],[594,516,108]]),head:peony}};
const ORDER=['rose','tulip','sunflower','lavender','hydrangea','lily','daisy','peony'];

function draw(g,id,size,opt){const d=DEF[id]||DEF.rose;OUT=!!(opt&&opt.outline);g.save();g.scale(size/1000,size/1000);
  const hs=d.heads.slice().sort((a,b)=>a.y-b.y);stems(g,hs);if(id!=='lavender')leaves(g,LEAVES);else leaves(g,[[450,690,170,-.5],[550,690,170,.5]]);
  if(!(opt&&opt.noBow))bow(g);for(const h of hs)d.head(g,h);g.restore();OUT=false}
function thumb(id,px){const c=document.createElement('canvas');c.width=c.height=px;draw(c.getContext('2d'),id,px,{outline:true});return c}
window.BLOOM={ORDER,DEF,draw,thumb,name:id=>(DEF[id]||DEF.rose).th,en:id=>(DEF[id]||DEF.rose).en};
})();
