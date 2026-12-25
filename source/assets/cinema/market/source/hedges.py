"""Original deterministic alpha + light-field + age channel bake for distant
deciduous hardwood / larch crowns. No photographs or imported cut-outs."""
from PIL import Image, ImageDraw
import random,math,pathlib
from math import sin,cos,atan2,pi
scale=3
atlas=Image.new("RGBA",(512,512),(91,113,70,0))
for index in range(4):
    r=random.Random(2301+index);u=r.uniform
    image=Image.new('RGBA',(256*scale,256*scale),(108,127,86,0))
    d=ImageDraw.Draw(image)
    point=lambda x,y:(int((128+x)*scale),int((245-y)*scale))
    def fronds(x,y,a,l,w,k):
        bend=u(-.28,.28);x1=x+l*cos(a+bend);y1=y+l*sin(a+bend)
        d.line([point(x,y),point(x1,y1)],fill=(70,45,31,255),width=max(1,int(w*scale)))
        if k and abs(x1)<90 and y1<198:
            for h in (-1,0,1):
                angle=a+bend+h*u(.44,1.22)
                fronds(x1,y1,angle,l*u(.49,.86),w*.53,k-1)
        else:
            lit=u(.68,1.12)*(1.-.36*(1-y/245))
            for j in range(23):
                a=u(0,2*pi);b=u(1,13);c=e=u(1.2,4)
                xx=x1+b*cos(a);yy=y1+b*sin(a)
                if abs(xx)>123 or yy>240:continue
                h=lit*(u(.55,1.25)+.34*sin(a))
                d.ellipse([point(xx-c,yy+e),point(xx+c,yy-e)],fill=(int(154*h),int(181*h),int(99*h),255))
    if index in [0,1]:
        d.line([point(0,-4),point(-4,90)],fill=(61,48,32,255),width=8*scale)
        for t in range(24):
            a=pi/2+u(-1.34,1.34)
            fronds(-1,u(48,80),a,u(29,49),u(1,3.7),3)
    else:
        d.line([point(0,-4),point(0,220)],fill=(54,44,33,255),width=7*scale)
        for i in range(31):
            h=40+i*5.9
            for s in [1,-1]:
                fronds(0,h,.35+u(-.66,.45) if s>0 else pi-.35+u(-.66,.45),u(24,38)*(1.-i/38),2.5,2)
    atlas.paste(image.resize((256,256),Image.Resampling.LANCZOS),((index%2)*256,(index//2)*256))
atlas.save(pathlib.Path(__file__).resolve().parents[1]/'turning.png')
