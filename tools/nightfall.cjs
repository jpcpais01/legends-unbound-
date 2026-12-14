// Nightfall. Draw the same portrait on four different launcher canvases.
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
function helm(){
 begin('ffec91 ff6e14 b11919 460917 160d1a 060816')
 grad('ebony','171929 384661 16192e 080915 292737 0b0c1a','h')
 grad('cowl','c82d1f 5e0d20 240a19 100a16')
 glow(0,218,263,246,'fire')
 circle(0,208,157,'#260818','#ffbe55',4)
 halo(208,162,'gold')
 radial(36,208,i=>{p('M-6 44L0 '+(106+(i%3)*16)+' 6 44Z','#ffa231','none',1,.75)})
 glow(0,209,211,214,'fire')
 dust(178,'#ffb541')
 bg = s; s = "";
 pair(()=>{
 p('M88 289Q126 333 174 357L256 397V512H-2L-3 337Z','cowl',ink,7)
 p('M103 340Q160 393 246 406L185 443 108 419 21 478 53 399Z','#160b1c')
 p('M30 471Q104 431 156 402L136 440 179 437 89 512H22Z','blood')
 p('M131 356Q164 379 249 405L190 396 120 371Z','#e23521')
 p('M35 502L146 437 185 415 158 446 249 427 256 512H35Z','slate',ink,5)
 p('M36 512L145 439 180 422 137 461 227 440 134 471 89 512Z','gilt')
 })
 p('M0 59C-85 116 -126 140 -126 243L-104 351 0 438 104 351 126 243C126 140 85 116 0 59Z','ebony',ink,10)
 pair(a=>{
 p('M0 66Q109 129 118 201L92 255 0 205Z',a==1?'slate':'steel')
 p('M4 76Q58 133 67 193L44 187Q43 150 4 76Z',a==1?'#15182b':'#8494a2')
 p('M26 94Q113 149 120 213L106 203Q107 147 26 94Z','edge')
 p('M0 436L110 353 132 217 50 238 0 287Z',ink,ink,5)
 p('M3 426L106 347 121 248 47 282 4 308Z',a==1?'slate':'steel')
 p('M5 430L110 350 126 242 110 267 95 339Z','gilt')
 p('M7 402L49 309 110 264 90 300 55 317Z',a==1?'#36435d':'#94adba')
 for(let j=0;j<4;j++)group('translate('+(31+j*16)+' '+(321-j*9)+')',()=>p('M0 0L10 -7 -2 39 -10 46Z',ink,'#758094',1))
 p('M5 279L29 235 167 172 125 253 31 293Z',ink)
 p('M4 248Q58 219 112 186L171 101 153 197 119 243 19 268Z','gilt',ink,6)
 p('M23 239L113 194 165 114 123 206Z',bright)
 p('M23 257L123 207 157 155 139 201 120 226Z','#592427')
 p('M126 229L157 214 126 281 111 298Z','gold',ink,4)
 p('M21 255L100 234 75 250Z','#c27f48')
 glow(55,265,80,40,'fire',.9)
 p('M20 264L107 242 80 265 25 278Z','#ff2d12')
 p('M23 267L94 249 74 260 27 274Z','#fff7ad')
 star(44,263,13)
 })
 p('M0 44L26 119 18 179 47 217 19 263 0 432 -19 263 -47 217 -18 179 -26 119Z','gilt',ink,5)
 p('M0 58V419L-16 260 -39 218 -14 177 -21 119Z','edge')
 p('M0 74L9 126 0 184 -9 126Z','#4a2124')
 p('M0 271L11 258 0 415Z','#582129')
 gem(0,207,24,41)
 pair(()=>{
 for(let i=0;i<5;i++){
 group('translate('+(40+15*i)+' '+(231-6.8*i)+') rotate(-24)',()=>p('M0 -4L6 0 0 4 -6 0Z','#51202b',bright,.8))
 }
 l('M38 106Q68 130 82 173L57 144 54 155','gold',2.4)
 p('M97 184L90 152 77 161Z','gold')
 l('M99 416L156 389 145 401 177 395 157 404','#ff842d',2.6)
 p('M143 427L196 397 183 420 146 440Z','gilt',ink,3)
 })
 star(-21,119,15)
 star(-117,200,21)
 dust(45,'#ffc464')
 finish()
}

// A single tinted silhouette for Android themed icons. Leave the eye
// slits, forehead jewel and cheek vents open to the launcher background.
function themed(){
 s=''
 p('M0 43Q89 109 112 176L169 102 145 206 123 241 154 219 109 346 0 436 -109 346 -154 219 -123 241 -145 206 -169 102 -112 176Q-89 109 0 43Z','#fff')
 p('M0 78L9 126 0 155 -9 126Z M0 166L29 207 0 247 -29 207Z M0 284L8 269 0 407 -8 269Z','#000')
 pair(()=>{
  p('M19 266L117 232 84 268 27 289Z M29 219L118 189 142 154 120 207 31 246Z M19 110L73 183 40 170Z','#000')
  for(let i=0;i<3;i++)group('translate('+(36+i*21)+' '+(316-i*11)+')',()=>p('M0 0L14 -9 -1 44 -13 52Z','#000'))
 })
 return '<defs><mask id="cut" x="-256" y="0" width="512" height="512" maskUnits="userSpaceOnUse">'+s+'</mask></defs><rect x="-256" width="512" height="512" fill="white" mask="url(#cut)"/>'
}

function render(content,size,bleed){
 let view = bleed ? '-128 -128 768 768' : '0 0 512 512'
 let svg = '<svg xmlns="http://www.w3.org/2000/svg" width="'+size+'" height="'+size+'" viewBox="'+view+'"><defs>'+defs+'</defs><g transform="translate(256 0)">'+content+'</g></svg>'
 return sharp(Buffer.from(svg)).png().toBuffer()
}

async function build(){
 helm()
 const fg = s
 const extra = '<rect x="-384" y="-128" width="768" height="768" fill="#060816"/>'
 const cloak = '<path d="M-384 458L-245 394H245L384 458V640H-384Z" fill="#100b19"/>'
 // The central 72 dp are the legacy composition. Extend the shoulders
 // through the 18 dp of parallax overscan on either side.
 const images = await Promise.all([
  render(bg+fg,1024,false),render(extra+bg,432,true),
  render(cloak+fg,432,true),render(themed(),432,true)
 ])
 process.stdout.write(JSON.stringify(images.map(im=>im.toString('base64'))))
}
build().catch(err=>{console.error(err);process.exitCode=1})
