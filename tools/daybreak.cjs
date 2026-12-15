// Daybreak. Draw the same portrait on four different launcher canvases.
const sharp = require("sharp");
let bg;
let s,defs,seed=123;
function rand(){seed=seed*16807%2147483647;return seed/2147483647}
function col(k){return k=='none'?'none':k.startsWith('#')?k:'url(#'+k+')'}
function grad(n,colors,ax='v'){
 const rad=ax=='r', tag=rad?'radialGradient':'linearGradient'
 defs+='<'+tag+' id="'+n+'" '+(rad?'':ax=='v'?'x2="0%" y2="100%"':ax=='h'?'x2="100%" y2="0%"':'x2="100%" y2="100%"')+'>'
 const arr=colors.split(' ')
 arr.forEach((v,i)=>{let [c,o='1']=v.split('/');defs+='<stop offset="'+i/(arr.length-1)+'" stop-color="#'+c+'" stop-opacity="'+o+'"/>'})
 defs+='</'+tag+'>'
}
const ink='#070711',bright='#fff3c0',brass='#a86c38'
function group(tr,cb,o=1){s+='<g transform="'+tr+'" opacity="'+o+'">';cb();s+='</g>'}
function pair(cb){cb(1);group('scale(-1 1)',()=>cb(-1))}
function turn(a,x,y,cb){group('rotate('+a+' '+x+' '+y+')',cb)}
function radial(n,y,cb,start=0){for(let i=0;i<n;i++)turn(i*360/n+start,0,y,()=>cb(i))}
function paint(f,b='none',w=1,o=1){return 'fill="'+col(f)+'" stroke="'+col(b)+'" stroke-width="'+w+'" opacity="'+o+'"'}
function p(d,...a){s+='<path d="'+d+'" '+paint(...a)+'/>'}
function l(d,b,w=1,o=1){p(d,'none',b,w,o)}
function el(x,y,rx,ry,...a){s+='<ellipse cx="'+x+'" cy="'+y+'" rx="'+rx+'" ry="'+ry+'" '+paint(...a)+'/>'}
function circle(x,y,r,...a){el(x,y,r,r,...a)}
function rect(x,y,w,h,...a){s+='<rect x="'+x+'" y="'+y+'" width="'+w+'" height="'+h+'" '+paint(...a)+'/>'}
function glow(x,y,w,h,c='aura',o=1){el(x,y,w,h,c,'none',1,o)}
function star(x,y,z,c=bright){group('translate('+x+' '+y+') scale('+z/20+')',()=>{p('M0 -21L2 -2 16 0 2 2 0 21 -2 2 -16 0 -2 -2Z',c)})}
function gem(x,y,w,h,ice=false){
 group('translate('+x+' '+y+') scale('+w/25+' '+h/41+')',()=>{
 p('M0 -54L36 0 0 54 -36 0Z',ink,'gold',2.2)
 p('M0 -50L32 0 0 50 -32 0Z','gilt')
 p('M0 -42L26 0 0 42 -26 0Z',ice?'water':'ruby',ink,3)
 p('M0 -39L-6 -4 -24 0Z',ice?'#fffef2':'#ffce94')
 p('M0 -39L23 0 11 -3Z',ice?'#6deaff':'#ff6251')
 p('M0 39L-24 0 -8 6Z',ice?'#056fab':'#64072b')
 p('M0 39L22 0 5 6Z',ice?'#b0fff7':'#ff7935')
 p('M0 -22L11 0 0 20 -10 -1Z',ice?'#fffde0':'#ff5036')
 star(-7,-12,9)
 })
}
function halo(y,r,c='gold',rays=true){
 circle(0,y,r,'none',ink,8,.6)
 circle(0,y,r,'none',c,4)
 circle(0,y,r-7,'none',c,1.3)
 circle(0,y,r+11,'none',c,1.1,.72)
 radial(64,y,i=>{
 const d=y-r, h=i%4==0?40:i%2==0?17:9
 p('M-3 '+(d-1)+'L0 '+(d-h)+' 3 '+(d-1)+'Z',c,'none',1,rays?.95:.25)
 if(i%4==0){circle(0,d-10,5,ink,c,1.7);circle(0,d-10,2,bright)}
 if(rays&&i%2==0)p('M-2 '+(d-11)+'l2 -88 2 88Z',bright,'none',1,.15)
 })
}
function dust(n,c=bright){
 for(let i=0;i<n;i++){
 let x=rand()*512-256,y=rand()*512,k=rand()**3*2+.4
 if(i%17==0)star(x,y,k*4,c)
 else group('translate('+x+' '+y+') rotate(28)',()=>rect(-k/2,0,k,k*(1+rand()*2),c,'none',1,.25+rand()*.75))
 }
}
function begin(colors){
 s='';defs='';
 grad('sky',colors,'r')
 grad('gold','ffefae f3b959 b26a2c 673322 ffc666 8a4621 ffdf88')
 grad('gilt','4a2020 ae5e29 ffda81 fff6c5 cb782c 632e22 fff19f','d')
 grad('edge','ffe6a4 fffbce c68439 48232a c99458 fff5bb')
 grad('orn','63352a fed889 95532a fff6b5 d8913b 502330 e8ac55','h')
 grad('steel','0f1020 394462 8c9fb3 3b4962 111126 24243a 080814','d')
 grad('slate','576583 191e35 090c18 2b354b 080916')
 grad('silver','ffffe5 b8d0d5 516887 192238 9eb3bd fffade','d')
 grad('bone','fffaca eac989 a96a3b 442135 1a1321')
 grad('flame','ffffcf ffbd52 ff582e a50823 3a091b')
 grad('ruby','fff2b0 ff5036 ff001b a2001f 400b2a','r')
 grad('water','ffffff d3ffff 5cfbff 107ab2 10234d','r')
 grad('aura','fffbc6 ffb440/.58 f55c18/.21 ff4400/0','r')
 grad('fire','fffda0 ff4e13/.88 ff0011/.33 ee1920/0','r')
 grad('cold','ffffff 66fffc/.9 10aeff/.5 085bda/0','r')
 grad('blood','ffb261 ea3527 951632 320d27 0d0919','d')
 grad('shade','080714/0 090712/0 040412/.2 02020d/.82','r')
 rect(-256,0,512,512,'sky')
}
function finish(){
 rect(-256,0,512,512,'shade','none',1,.48)
}
const ivory='#ffffed', steel='#12162d'
const at=(x,y,k,cb,a=0)=>group('translate('+x+' '+y+') rotate('+a+') scale('+k+')',cb)
const ray=(x,y,w,h,c=bright,o=1)=>at(x,y,1,()=>p('M0 '+(-h)+'L'+w+' 0 0 '+h+' '+(-w)+' 0Z',c,'none',1,o))
const wheel=(y,r,m=16,c='gilt')=>{
 circle(0,y,r,'none',c,4); circle(0,y,r-7,'none',c,1.3)
 radial(m,y,()=>at(0,y-r,1,()=>{
   ray(0,0,5,20,c);circle(0,0,2.4,ivory)
   l('M-3 -8L0 -29 3 -8',bright,1)
 }))
}
function start(colors){
 begin(colors)
 grad('white','fffcef fffef9 b1d1ee 597296 1e2645 668bb0 c5e6f8','d')
 grad('pearl','ffffff ffefca faffff b3cee7 777ca0 34304b')
 grad('sun','fffffd fffabe ffd078 ff8045 e24a3b')
 grad('inkblue','354c8d 112358 060d29 132f6d 103d69')
 grad('glint','ffdc83 fffff9 fff5b4 fbb444 cd6322 732423','d')
}
function spangles(n=100){dust(n,'#ffe193');dust(22,ivory)}
function burst(y,r,n,c=bright,opacity=.35){
 radial(n,y,i=>{let h=r*(.6+rand()*.65), w=1.5+rand()*6
 p('M0 '+(y-h)+'L'+w+' '+(y-r*.36)+' 0 '+y+' '+(-w)+' '+(y-r*.36)+'Z',c,'none',1,opacity*(i%2?.46:1))})
}
function quill(x,y,k,angle,f='pearl',b='gold'){
 at(x,y,k,()=>{
 p('M0 10Q-24 -20 -6 -84L0 -120Q8 -61 19 -38L11 -42 20 -21Q20 2 0 10Z',f,ink,3)
 p('M0 -113L1 -23 15 -14 0 6Z',b)
 l('M-7 -26L0 -69 7 -29',ivory,1.5,.9)
 },angle)
}
// Keep the sky and knight separate for launchers with parallax.
function daybreak(){
 start('fff7c0 ffa631 eb4b17 691037 161438')
 burst(224,370,60);circle(0,221,176,'sun');halo(221,176);wheel(221,151,24,'#ed862f')
 spangles()
 bg = s; s = ''
 pair(()=>{
 p('M-4 335Q113 315 168 373L270 401V531H-4Z','inkblue',ink,6)
 p('M59 382L139 328 250 377 156 369 189 390 99 391Z','gilt',ink,5)
 p('M62 460L141 392 223 392 275 439 155 425Z','white',ink,6)
 p('M89 458L181 406 264 441 158 429Z','gold')
 p('M9 475L143 379 133 430 206 410 94 489 175 461 91 522H0Z','inkblue',ink,6)
 l('M0 491L118 415 110 446 166 432 35 516','gold',4)
 })
 p('M0 70Q135 102 121 239L98 351 0 433 -98 351 -121 239Q-135 102 0 70Z','white',ink,9)
 pair(a=>{
 p('M0 75Q107 104 118 227L25 212Z',a===1?'silver':'pearl')
 p('M19 97Q69 115 83 180L58 164Z',a===1?'#354e79':ivory)
 for(let i=3;i>=0;i--)quill(94,235+i*12,1.44-i*.19,34+i*11,'pearl','gilt')
 p('M0 212L132 173 116 307 0 401Z',ink)
 p('M2 430L101 356 120 249 31 293Z',a===1?'silver':'white',ink,5)
 p('M6 422L84 346 115 265 98 350Z','gold')
 p('M26 313L99 272 50 320 23 387Z',a===1?'#89b7df':ivory)
 for(let i=0;i<3;i++)at(39+i*17,332-i*12,1,()=>p('M0 0L12 -10 0 26 -11 36Z',steel,'#d7e5ea',1))
 p('M0 236L75 184 163 134 121 213 30 259Z','glint',ink,5)
 p('M17 243L82 200 151 148 113 200Z',ivory)
 p('M30 251L114 201 104 218Z','#7c3522')
 glow(62,256,86,48,'cold')
 p('M17 255L112 230 75 264 25 275Z','#24eaff')
 p('M26 258L103 235 74 255 27 268Z',ivory)
 star(60,253,13,ivory)
 })
 p('M0 36L25 119 14 164 54 217 23 267 0 425 -23 267 -54 217 -14 164 -25 119Z','gilt',ink,6)
 p('M0 47L0 414 -16 267 -48 216 -9 164 -18 118Z','glint')
 p('M0 74L9 128 0 166 -9 128Z','#153967')
 gem(0,214,24,40,true);star(-24,198,20);star(-123,171,24)
 gem(0,482,20,28,true);finish()
}

// A single-color helmet with open eye slits, feather tips and cheek vents.
function themed(){
 s=''
 p('M0 36L17 78Q103 101 114 185L177 96 162 161 201 131 166 193 211 171 170 218 196 226 119 284 99 352 0 433 -99 352 -119 284 -196 226 -170 218 -211 171 -166 193 -201 131 -162 161 -177 96 -114 185Q-103 101 -17 78Z','#fff')
 p('M0 70L10 120 0 160 -10 120Z M0 171L31 214 0 257 -31 214Z M0 289L8 273 0 402 -8 273Z','#000')
 pair(()=>{
  p('M19 253L114 224 80 265 26 279Z M34 224L95 168 84 190 135 165 51 228Z M132 201L170 169 143 205Z M132 230L174 208 140 238Z','#000')
  for(let i=0;i<3;i++)at(38+i*18,330-i*12,1,()=>p('M0 0L13 -10 2 28 -12 39Z','#000'))
 })
 return '<defs><mask id="cut" x="-256" y="0" width="512" height="512" maskUnits="userSpaceOnUse">'+s+'</mask></defs><rect x="-256" width="512" height="512" fill="white" mask="url(#cut)"/>'
}

async function render(content,adaptive=false){
 const size = adaptive ? 432 : 1024
 const view = adaptive ? '-384 -128 768 768' : '-256 0 512 512'
 const svg = '<svg xmlns="http://www.w3.org/2000/svg" width="'+size+'" height="'+size+'" viewBox="'+view+'"><defs>'+defs+'</defs>'+content+'</svg>'
 // Match the selected 1024 px master, drawn at double resolution.
 const image = sharp(Buffer.from(svg),{density:144})
 if(!adaptive) image.removeAlpha()
 const raster = await image.png().toBuffer()
 return sharp(raster).resize(size,size).png().toBuffer()
}

async function build(){
 daybreak()
 const fg = s
 const extra = '<rect x="-384" y="-128" width="768" height="768" fill="#161438"/>'
 const cloak = '<path d="M-384 448L-245 398H245L384 448V640H-384Z" fill="#060d29"/>'
 // Keep the 512-unit square in the central 72 dp of the 108 dp canvas.
 const images = await Promise.all([
  render(bg+fg),render(extra+bg,true),
  render(cloak+fg,true),render(themed(),true)
 ])
 process.stdout.write(JSON.stringify(images.map(im=>im.toString('base64'))))
}
build().catch(err=>{console.error(err);process.exitCode=1})
