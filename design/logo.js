// The Kintsu mark: a glazed tea bowl, broken and joined with gold. Drawn at (0,0), about 640 units wide.
// p 0..1 lights the piece, then the gold runs out from where it broke.
const Mark=(()=>{const TAU=Math.PI*2,clamp=v=>Math.min(1,Math.max(0,v)),smooth=v=>{v=clamp(v);return v*v*(3-2*v)};
const rng=q=>()=>(q=(q*48271)%2147483647)/2147483647;
// a natural crack: halve the line again and again, pushing each middle point sideways
function crack(r,a,b,rough=.17,deep=6){let p=[a,b];for(let k=0;k<deep;k++){const o=[p[0]];for(let i=1;i<p.length;i++){const[u,v]=p[i-1],[s,t]=p[i],d=(r()-.5)*2*rough;o.push([(u+s)/2-(t-v)*d,(v+t)/2+(s-u)*d],p[i])}p=o;rough*=.93}return p}
const at=(p,f)=>p[Math.round(f*(p.length-1))];
// outline of a line that swells and thins, from its start to fraction q
function ribbon(c,p,w0,w1,q,r0){const n=Math.max(2,Math.ceil(p.length*q)),L=[],R=[],r=rng(r0);for(let i=0;i<n;i++){const a=p[Math.max(0,i-1)],b=p[Math.min(p.length-1,i+1)],dx=b[0]-a[0],dy=b[1]-a[1],l=Math.hypot(dx,dy)||1,f=i/(p.length-1),end=q<1?clamp((n-i)/5):1,w=(w0+(w1-w0)*f)*(.93+.14*r())*(1+.16*Math.sin(i*.55+r0))*end/2;L.push([p[i][0]-dy/l*w,p[i][1]+dx/l*w]);R.unshift([p[i][0]+dy/l*w,p[i][1]-dx/l*w])}
 c.beginPath();[...L,...R].forEach((v,i)=>i?c.lineTo(...v):c.moveTo(...v));c.closePath()}
// shine 0..1 brightens the whole repair for a moment. The glow is a few faint, wider copies of
// each crack, so it grows along with the crack and has no edge of its own
function gold(c,set,q,shine=0){c.save();c.globalCompositeOperation='lighter';for(const [k,a] of [[20,.030],[13,.045],[7,.07],[3,.12]])set.forEach((s,i)=>{const f=clamp((q-s.d)/s.l);if(f<=0)return;c.fillStyle=`rgba(255,${168+shine*22|0},${62+shine*30|0},${a*(1+.7*shine)})`;ribbon(c,s.p,s.w+k,s.w*.3+k*.45,f,i+3);c.fill()});c.restore();
 for(const pass of [1,2])set.forEach((s,i)=>{const f=clamp((q-s.d)/s.l);if(f<=0)return;
  if(pass==1){const g=c.createLinearGradient(-260,-260,220,260);g.addColorStop(0,'#fff0c2');g.addColorStop(.28,'#f3c76f');g.addColorStop(.6,'#c98d34');g.addColorStop(1,'#f6d389');c.fillStyle=g;ribbon(c,s.p,s.w,s.w*.22,f,i+3);c.fill()}
  if(pass==2&&s.w>3){c.save();c.translate(-s.w*.13,-s.w*.13);c.fillStyle='rgba(255,250,228,.8)';ribbon(c,s.p,s.w*.26,s.w*.05,f,i+9);c.fill();c.restore()}})}
function tree(seed,hub,ends,w,rough=.12,twigs=.75){const r=rng(seed),out=[];ends.forEach(([ex,ey,k=1])=>{const p=crack(r,hub,[ex,ey],rough);out.push({p,w:w*k,d:0,l:.62});[.34,.58,.76].forEach((f,i)=>{if(r()>twigs)return;const o=at(p,f),t=at(p,Math.min(1,f+.12)),a=Math.atan2(t[1]-o[1],t[0]-o[0])+(r()<.5?-1:1)*(.55+r()*.5),len=(60+r()*95)*(1-f*.35);out.push({p:crack(r,o,[o[0]+Math.cos(a)*len,o[1]+Math.sin(a)*len],.2,5),w:w*k*(.5-.1*i),d:.62*f,l:.38})})});return out}
const bowlC=(()=>{const h=[58,22],T=tree(29,h,[[318*Math.cos(1.735),-150+66*Math.sin(1.735),1],[318*Math.cos(.62),-150+66*Math.sin(.62),.85],[-322,44,.95],[-34,262,.85],[196,236,.7]],6.4,.1,.3),r=rng(57);const a=at(T[0].p,.55),b=at(T.find(q=>q.p.at(-1)[0]>240&&q.p.length>40).p,.5);T.push({p:crack(r,a,b,.12,5),w:3.4,d:.45,l:.45});return T})();
// where two repairs cross the lip: [angle on the rim ellipse]
const lip=[[1.735,1],[.62,.8]];
const STEPS=110,made={};let scale=1;
function paint(c,q,shine){c.save();c.beginPath();c.moveTo(-318,-150);c.ellipse(0,-150,318,66,0,Math.PI,0,true);c.bezierCurveTo(312,40,235,196,104,226);c.quadraticCurveTo(0,250,-104,226);c.bezierCurveTo(-235,196,-312,40,-318,-150);c.clip();gold(c,bowlC,q,shine);c.restore();
  lip.forEach(([a,k],i)=>{const f=clamp((q-.5)/.3);if(!f)return;c.save();c.globalAlpha*=f;const g=c.createLinearGradient(318*Math.cos(a+.03),0,318*Math.cos(a-.03),0);g.addColorStop(0,'#fff0c2');g.addColorStop(.45,'#eab95d');g.addColorStop(1,'#b97d2a');c.strokeStyle=g;c.lineWidth=10;c.beginPath();c.ellipse(0,-150,318,66,0,a-.02*k,a+.02*k);c.stroke();c.restore()})}
function repair(k,z){const id=k+'@'+z;if(!made[id]){const o=document.createElement('canvas');o.width=Math.ceil(680*z);o.height=Math.ceil(520*z);const c=o.getContext('2d');c.scale(z,z);c.translate(340,240);k=='shine'?paint(c,1,1):paint(c,k/STEPS,0);made[id]=o}return made[id]}
function mottles(c,seed,n,R,col){const r=rng(seed);for(let i=0;i<n;i++){const a=r()*TAU,d=Math.sqrt(r())*R,s=8+r()*r()*85;const g=c.createRadialGradient(Math.cos(a)*d,Math.sin(a)*d,0,Math.cos(a)*d,Math.sin(a)*d,s);g.addColorStop(0,col(r()));g.addColorStop(1,'rgba(0,0,0,0)');c.fillStyle=g;c.fillRect(-R,-R,2*R,2*R)}}
const cache={};function still(key,draw){if(!cache[key]){const o=document.createElement('canvas');o.width=o.height=1000;const c=o.getContext('2d');c.translate(500,500);draw(c);cache[key]=o}return cache[key]}
return{
 // the gold alone at one step (or 'shine'), for the phone's pictures
 layer(k){const o=document.createElement('canvas');o.width=680;o.height=560;o.getContext('2d').drawImage(repair(k,1),0,0);return o},
 // z: how many real pixels one unit is drawn with. Makes every picture before the animation starts
 prepare(z){scale=Math.min(2,Math.max(.2,z));for(let k=1;k<=STEPS;k++)repair(k,scale);repair('shine',scale)},
 bowl(c,p,shine=0,bare=false){const lit=smooth(p/.4),q=clamp((p-.3)/.6);const body=c=>{c.beginPath();c.moveTo(-318,-150);c.bezierCurveTo(-312,40,-235,196,-104,226);c.lineTo(104,226);c.bezierCurveTo(235,196,312,40,318,-150);c.ellipse(0,-150,318,66,0,0,Math.PI);c.closePath()};
  c.save();let g=c.createRadialGradient(0,0,10,0,0,1);c.globalAlpha=lit;c.save();c.translate(0,268);c.scale(1,.13);g=c.createRadialGradient(0,0,20,0,0,330);g.addColorStop(0,'rgba(0,0,0,.75)');g.addColorStop(1,'rgba(0,0,0,0)');c.fillStyle=g;c.beginPath();c.arc(0,0,330,0,TAU);c.fill();c.restore();
  c.drawImage(still('bowl',c=>{let g=c.createLinearGradient(-118,0,118,0);g.addColorStop(0,'#5d4632');g.addColorStop(.35,'#a78463');g.addColorStop(1,'#2d2119');c.fillStyle=g;c.beginPath();c.moveTo(-112,210);c.lineTo(-101,257);c.quadraticCurveTo(0,293,101,257);c.lineTo(112,210);c.closePath();c.fill();
   c.save();c.beginPath();c.moveTo(-318,-150);c.bezierCurveTo(-312,40,-235,196,-104,226);c.quadraticCurveTo(0,250,104,226);c.bezierCurveTo(235,196,312,40,318,-150);c.closePath();c.clip();g=c.createLinearGradient(-318,0,318,0);g.addColorStop(0,'#10294f');g.addColorStop(.22,'#4d80ba');g.addColorStop(.42,'#2f619f');g.addColorStop(.75,'#122c55');g.addColorStop(1,'#071429');c.fillStyle=g;c.fillRect(-330,-220,660,480);
   g=c.createLinearGradient(0,-150,0,240);g.addColorStop(0,'rgba(170,215,235,.42)');g.addColorStop(.3,'rgba(90,160,200,.12)');g.addColorStop(.7,'rgba(4,12,30,.18)');g.addColorStop(1,'rgba(2,6,16,.75)');c.fillStyle=g;c.fillRect(-330,-220,660,480);mottles(c,41,60,330,v=>v<.55?`rgba(5,14,34,${.08+v*.2})`:`rgba(190,225,245,${.03+v*.07})`);
   c.translate(-172,-10);c.rotate(.16);c.scale(.2,1);g=c.createRadialGradient(0,0,0,0,0,130);g.addColorStop(0,'rgba(235,248,255,.6)');g.addColorStop(1,'rgba(235,248,255,0)');c.fillStyle=g;c.fillRect(-160,-160,320,320);c.restore();
   g=c.createLinearGradient(0,-216,0,-84);g.addColorStop(0,'#050e20');g.addColorStop(1,'#2c5a90');c.fillStyle=g;c.beginPath();c.ellipse(0,-150,318,66,0,0,TAU);c.fill();g=c.createLinearGradient(-318,0,318,0);g.addColorStop(0,'#6f9fcd');g.addColorStop(.3,'#d8ecfa');g.addColorStop(1,'#3a659a');c.strokeStyle=g;c.lineWidth=9;c.stroke()}),-500,-500);c.globalAlpha=1;
  const step=Math.round(q*STEPS);if(step>0&&!bare){const put=(k,a)=>{const o=repair(k,scale);c.globalAlpha=a;c.drawImage(o,-340,-240,680,520)};put(step,lit);if(shine>0)put('shine',shine)}c.globalAlpha=1;c.restore()}};
})();
