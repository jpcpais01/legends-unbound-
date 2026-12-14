"""Draw the original hero's interchangeable layers and inventory sprites. Run from project root."""
from PIL import Image, ImageDraw
import math
ink='#201832'
gold='#ffbc45'
shine='#fff3a1'
brass='#a74a28'
white='#fffcef'
steel='#98c3de'
blue='#48578b'
def new(n=40):
 global im,d
 im=Image.new('RGBA',(n,n));d=ImageDraw.Draw(im)
def poly(c,*p,edge=None):d.polygon(p,c,edge)
def box(c,x,y,w,h):d.rectangle((x,y,x+w-1,y+h-1),c)
def line(c,*p,w=1):d.line(p,c,w)
def gem(x,y):
 poly(ink,x-3,y,x,y-4,x+3,y,x,y+4)
 poly(gold,x-2,y,x,y-3,x+2,y,x,y+3)
 poly('#03aace',x-1,y,x,y-2,x+1,y,x,y+2)
 box(white,x,y-1,1,1)
sheet=Image.new("RGBA",(40*12,40*5))
def put(i):sheet.paste(im,(i*40,j*40))
for j in range(5):
 side=[0,1,2,1,0][j]
 for t in range(3):
  new()
  a,b,c=[('#80214a','#e02c46','#ff7141'),('#343377','#365cdf','#36e4ff'),('#52246a','#b534c6','#ffc0ff')][t]
  x=19-side*4
  poly(a,13,16,24,16,x+6,25,x+9,33,x+1,36,x-3,33,x-10,35,x-7,24,edge=ink)
  poly(b,14,18,22,18,x+4,26,x+6,32,x,33,x-4,29,x-8,32)
  poly(c,14,19,17,19,x-4,25,x-7,30)
  line(gold,x-9,33,x-4,31,x+1,34,x+7,32)
  put(t)
  new()
  dark,mid,light=[('#233663','#327adc','#83eeff'),('#414170',steel,white),('#4a2156','#bc384a','#ff944e')][t]
  poly(dark,12,17,26,17,24,26,27,30,22,31,20,29,14,31,12,29,15,24,edge=ink)
  box(mid,15,19,9,6)
  line(light,16,21,20,23,23,21,w=2)
  box(ink,14,25,11,2);box(gold,18+side,25,3,2)
  line(gold,14,29,17,28,21,28,24,29)
  for k in [-1,1]:
   x=19+k*(7-side*2)
   box(ink,x-2,21,6,7);box(brass,x-1,23,4,4);box(gold,x-1,24,4,1)
   poly(dark,x-4,22,x-2,18,x+2,18,x+4,22,x+2,24,x-3,24,edge=ink)
   box(mid,x-2,20,5,3);box(light,x-1,19,3,1)
   box(gold,x-2,22,5,1)
   if t==2:poly(gold,x,19,x+k*5,16,x+k*3,21)
  put(3+t)
  new()
  box(ink,16,27,7,9);box(dark,17,28,5,7)
  x=16+side
  box(ink,x,33,7,4);box(mid,x+1,34,5,2)
  box(light,x+3,34,3,1);box(gold,17,31,5,1)
  put(6+t)
 new()
 poly('#a62b33',10,16,28,15,26,20,20,22,12,20,edge=ink)
 line('#ff5842',12,18,20,20,26,18,w=2)
 x=19+side*2
 if j<3:
  poly('#d0744e',12,9,27,9,27,16,x+2,19,x-5,18,12,15,edge=ink)
  box('#ffce88',x-5,12,10 if j!=2 else 9,5)
  box('#ffce88',x-3,17,6,1)
  for u in ([-3,3] if j<2 else [1]):
   box(ink,x+u,12,2,4);box('#208599',x+u,15,2,1);box(white,x+u,13,1,1)
   line(brass,x+u-1,11,x+u+1,12)
  box('#ec8860',x-5,16,2,1)
 # swept sun-gold hair
 poly(brass,10,14,7,13,10,10,7,7,12,7,10,3,16,5,19,1,20,4,26,2,25,5,30,6,28,9,31,13,27,12,26,15,24,10,20,13,20,10,14,14,14,17,11,16,10,19,edge=ink)
 poly(gold,10,12,12,10,10,8,15,9,12,5,17,7,19,3,19,6,24,4,23,7,28,7,26,9,28,11,24,9,21,11,22,8,14,12,16,10,12,14)
 line(shine,13,7,17,8,19,6,19,8,24,6)
 if j>=2:
  r=[0,0,17,22,26][j]
  poly(brass,10,12,r,9,r+1,16,r-3,15,r-4,18,14,17,11,19,edge=ink)
  poly(gold,11,11,r,8,r-2,14,r-4,12,14,16,15,12,11,14)
  if j==4:box(brass,24,11,4,5)
 put(9)
 for t in [0,1]:
  new()
  a,b=(gold,shine) if t==0 else (steel,white)
  line(ink,10,9,19,10,28,9,w=3)
  line(a,10,9,19,10,28,9)
  for k in [-1,1]:
   u=19+k*(8-side)
   poly(a,u,10,u+5*k,2,u+4*k,8,u+2*k,11,edge=ink)
   line(b,u,9,u+4*k,4)
  if j<3:gem(x,9)
  if t:line(white,15,8,16,5,22,5,24,8,w=2)
  put(10+t)
sheet.save('art/hero.png')
gear=Image.new('RGBA',(6*40,40))
for i in range(6):
 new()
 box(ink,17,9,5,29);box(brass,18,10,3,27);box(gold,18,11,1,25)
 box(gold,18,35,3,2)
 if i in (0,1,2):
  w=[4,6,2][i];y=[26,26,14][i]
  poly(steel,19,0,19+w,6,19+w,y-2,19,y+2,19-w,y-2,19-w,6,edge=ink)
  poly(white,19,2,19,24 if i!=2 else 13,20-w,y-3,20-w,6)
  line(blue,20,7,20,y-3)
  poly(gold,10,y-4,19,y,29,y-4,26,y+2,19,y+4,12,y+2,edge=ink)
  line(shine,12,y-2,19,y+1,27,y-2)
  gem(19,y+1)
  if i==1:line('#2affff',19,6,19,23,w=2)
 elif i==3:
  for k in [-1,1]:
   poly(steel,19,6,19+k*10,3,19+k*15,11,19+k*13,19,19+k*8,15,19,14,edge=ink)
   line(white,19+k*10,5,19+k*13,11,19+k*12,16,w=2)
   line(blue,19+k*7,6,19+k*8,13,w=2)
  gem(19,10)
 elif i==4:
  poly('#8c42df',19,0,25,7,19,16,13,7,edge=ink)
  line(white,15,7,19,2,18,9,w=2)
  line(gold,10,6,13,14,19,17,26,14,28,6,w=2)
  gem(19,16)
 else:
  new()
  line(white,10,1,10,37)
  for c,w in [(ink,6),(gold,4),(shine,1)]:line(c,10,2,21,10,24,18,21,28,10,37,w=w)
  gem(24,18)
 gear.paste(im,(i*40,0))
gear.save('art/weapons.png')
new(128)
box(ink,0,0,128,128)
for r,c in [(62,brass),(60,shine),(57,'#114067'),(51,'#206487')]:d.ellipse((64-r,64-r,64+r,64+r),c)
for i in (0,3,9,10):
 layer=sheet.crop((i*40,0,i*40+40,40)).resize((200,200),0)
 im.alpha_composite(layer,(-34,4))
im.save('art/icon.png')
