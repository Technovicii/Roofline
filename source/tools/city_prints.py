"""Rebuild the game's original transit, industry and nursery print atlas.
Python 3.10+, Pillow. Pass an OFL NotoSansCJKsc-Regular.otf as argument.
No Python or external font is required to run the game or its Godot project.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
from random import Random
from math import sin, cos, pi
import sys

font_path = sys.argv[1]
root = Path(__file__).resolve().parents[1]
atlas = Image.new("RGBA",(2048,2048))
rand = Random(276431)
rng = rand.uniform
randi = rand.randint
paper, ink, red, sand, aqua = "#f5ecd4", "#142931", "#d45034", "#f8bc50", "#71c9bd"
dist = [
    ("C", "中央街区", "CENTRAL", "#253d46", sand),
    ("N", "北岸高地", "NORTH BANK", "#173d56", "#8fced4"),
    ("E", "东港船坞", "EAST QUAY", "#973322", "#efb767"),
    ("S", "南站新城", "SOUTH STATION", "#6c3c25", "#edaa52"),
    ("W", "西山花园", "HILL GARDENS", "#165247", "#d1d98f")
]

def begin():
    global t,d
    t=Image.new("RGBA",(512,256))
    d=ImageDraw.Draw(t)

def write(x,y,label,sz,color=paper,stroke=1,anchor="lm"):
    f=ImageFont.truetype(font_path,sz)
    d.text((x,y),label,font=f,fill=color,anchor=anchor,stroke_width=stroke)

def finish(n,wear=0):
    for _ in range(wear):
        x,y=randi(0,511),randi(0,255)
        s=rand.choice((1,1,1,2,2,3,3,4,5,8))
        d.line((x,y,x+s,y-s*.16),fill=(0,0,0,0),width=rand.choice((1,1,2,2,3)))
    atlas.paste(t,((n%4)*512,(n//4)*256))

def bolt(x,y,c=paper):
    d.ellipse((x-5,y-5,x+5,y+5),fill=ink)
    d.ellipse((x-3,y-3,x+3,y+3),fill=c)

def emblem(x,y,s,c):
    # Three folded route ribbons. The largest one forms the spine of a roof.
    for off,h in [(0,44),(26,63),(52,35)]:
        pts=[(x+s*(off+a),y+s*(b)) for a,b in [(0,0),(20,0),(20,-h),(0,-h+15)]]
        d.polygon(pts,c)

for i,(letter,ch,en,bg,accent) in enumerate(dist):
    begin()
    d.rounded_rectangle((8,8,503,247),16,bg)
    d.rounded_rectangle((15,15,496,240),11,None,paper,3)
    d.rectangle((34,36,166,218),accent)
    write(101,112,letter,129,bg,4,"mm")
    write(100,196,"L   /   0"+str(i+1),20,bg,1,"mm")
    write(186,69,ch,67,stroke=2)
    write(189,132,en,31)
    d.line((190,167,473,167),fill=accent,width=4)
    write(190,195,"天际线    /    ROOFLINE",24,accent,0)
    for a in (25,486):
        for b in (25,230):bolt(a,b)
    finish(i,125)
    begin()
    write(18,101,letter,202,accent,9)
    d.line((183,42,183,195),fill=paper,width=9)
    write(200,77,ch,67,paper,4)
    write(202,155,en,33,paper,1)
    d.line((23,221,479,221),fill=accent,width=7)
    finish(5+i,2800)

# Traffic stencils and the painted north-loop practice mural.
begin()
write(260,111,"ROOFLINE",87,paper,4,"mm")
write(257,189,"城市越野   /   N O R T H L I N K",27,sand,1,"mm")
for x in (22,428):
    d.rectangle((x,181,x+60,197),fill=sand)
finish(10,2340)

begin()
d.polygon([(0,225),(161,47),(214,105),(287,21),(482,221)],"#266565")
d.polygon([(62,236),(213,87),(293,145),(382,79),(512,247)],aqua)
d.polygon([(0,204),(114,129),(276,232),(379,121),(512,188),(512,256),(0,256)],ink)
d.ellipse((333,21,469,157),fill=sand)
for i in range(25):
    x=20*i
    h=rand.choice([46,87,67,98,39,34,94,119])
    d.rectangle((x,256-h,x+15,256),ink)
    if i%5==0:d.line((x+7,256-h-43,x+7,256-h),fill=ink,width=3)
for i in range(3):d.line((0,228+i*8,512,228+i*8),fill=red,width=3)
finish(11,510)

begin()
for i in range(9):
    x=i*65-53
    d.polygon(((x,63),(x+34,63),(x+117,193),(x+83,193)),sand)
d.rectangle((7,205,505,211),fill=paper)
write(256,32,"KEEP  CLEAR   /   训练通道",30,paper,1,"mm")
finish(12,1560)

begin()
for i in range(3):
    x=i*158+51
    d.polygon([(x,29),(x+61,29),(x+147,128),(x+61,226),(x,226),(x+84,128)],fill=aqua)
finish(13,1830)

for i,(ch,en,fg) in enumerate([("启航重工","KEEL  /  FREIGHT",paper),("海潮物流","TIDE  /  CARGO",sand)]):
    begin()
    emblem(30,175,2.2,fg)
    write(214,89,ch,60,fg,3)
    write(214,158,en,29,fg,1)
    d.line((32,207,481,207),fill=fg,width=6)
    finish(14+i,849)

begin()
d.rounded_rectangle((6,9,505,246),9,ink,paper,4)
d.rectangle((12,12,500,78),fill=sand)
write(251,41,"CAUTION   •   设备检修",35,ink,2,"mm")
d.polygon([(33,218),(103,92),(176,218)],fill=sand)
d.polygon([(81,135),(123,135),(103,162),(128,160),(92,208),(98,175),(78,178)],fill=ink)
write(195,126,"非工作人员勿入",38,paper,1)
write(195,186,"SERVICE  ACCESS",29,paper,0)
finish(16,120)

begin()
d.rounded_rectangle((6,10,506,244),10,"#d5cfb6",ink,5)
d.rectangle((32,34,195,219),fill=ink)
write(111,115,"RF",83,paper,5,"mm")
write(215,70,"屋顶机房",62,ink,2)
write(216,157,"M  /  4A-07",44,ink,1)
for x in range(216,478,6):
    d.line((x,202,x,221),fill=ink,width=randi(1,5))
finish(17,167)

begin()
d.ellipse((9,6,503,249),fill="#262e30",outline="#a9aaa5",width=12)
for j in range(9):
    a=j*pi*2/9
    pts=[(256+r*cos(a+t),128+.5*r*sin(a+t)) for r,t in [(25,0),(76,0),(191,.2),(205,.34),(177,.56),(96,.42),(42,.35)]]
    d.polygon(pts,fill="#697b80")
    d.line(pts[2:4],fill=paper,width=4)
d.ellipse((213,107,299,150),fill=ink)
finish(18)

begin()
d.rectangle((4,4,507,251),fill="#1d3339",outline="#98a8aa",width=8)
for j in range(11):
    y=j*20+23
    d.line((23,y,488,y),fill="#738787",width=8)
    d.line((23,y-3,488,y-3),fill="#b0b3a8",width=2)
for i in (19,252,493):
    d.line((i,9,i,245),fill="#adb5a9",width=8)
    for j in (15,240):bolt(i,j)
finish(19,46)

# Layered winterglass with internal glazing bars, propagators and warm lamps.
begin()
for j in range(256):
    d.line((0,j,511,j),fill=(40+j//6,84+j//6,95-j//7))
for i in range(7):
    x=i*84
    d.line((x,0,x,255),fill="#35504a",width=6)
for i in range(174):
    x,y=randi(0,512),randi(143,251)
    d.ellipse((x-9,y-26,x+9,y+12),fill=rand.choice(("#334837","#536952","#456143","#8f9c62")))
for i in range(3):
    x=i*166+6
    d.rectangle((x,14,x+150,22),fill="#ecd793")
for i in range(15):
    x=randi(0,512)
    d.polygon([(x+55,0),(x+74,0),(x,256),(x-19,256)],fill="#779794")
finish(20)

def leaf(x,y,sz,a,cl):
    pts=[(x+sz*(u*cos(a)-v*sin(a)),y+sz*(u*sin(a)+v*cos(a))) for u,v in [(0,0),(.5,-.22),(1,0),(.59,.22)]]
    d.polygon(pts,fill=cl)
    d.line((x,y,*pts[2]),fill="#84955e",width=1)

begin()
for j in range(21):
    x,h=25*j+randi(-9,9),randi(80,237)
    last=(x,4)
    for y in range(4,h,9):
        q=(x+9*cos(y*.03+j*.2),y)
        d.line((last,q),fill="#434e2c",width=4)
        leaf(*q,rng(21,40),rand.choice((-.84,.88))+.5*pi,rand.choice(("#557e39","#507435","#7e913d","#96a453")))
        last=q
finish(21)

for n,cols in [(22,("#ffe8b8","#ea9c23","#f9d474")),(23,("#fff6df","#e4776f","#b05279"))]:
    begin()
    for i in range(114):
        x,y=randi(0,511),randi(48,217)
        last=(x,256)
        for s in range(6):
            q=(x+16*sin(s*.44+i),256-(256-y)*(s+1)/6)
            d.line((last,q),fill="#486542",width=4)
            leaf(*q,rng(23,52),rand.choice((-.64,-2.43)),rand.choice(("#27674e","#56814b","#78934c","#8caa53")))
            last=q
        if i%2:
            c=rand.choice(cols)
            for j in range(6):
                a=j*pi/3
                X,Y=q[0]+9*cos(a),q[1]+9*sin(a)
                d.ellipse((X-7,Y-7,X+7,Y+7),fill=c)
            d.ellipse((q[0]-6,q[1]-6,q[0]+6,q[1]+6),fill="#c36e25")
    finish(n)

begin()
d.rectangle((8,8,504,248),fill="#25313b",outline="#929d94",width=7)
d.rectangle((18,18,495,237),fill="#455056",outline="#162424",width=4)
for y in (31,224):
    for x in range(36,496,49):bolt(x,y)
for x in range(6):
    for y in range(3):
        d.rounded_rectangle((56+x*68,71+y*36,108+x*68,88+y*36),5,ink)
for x in (53,385): d.rectangle((x,192,x+73,199),fill=sand)
finish(24,125)

begin()
for y in range(10,245,19):
    for x in range((y%2)*24,505,51):
        d.ellipse((x,y,x+32,y+8),fill="#465154")
        d.line((x+6,y,x+26,y),fill="#bdbdb2",width=2)
finish(25,99)

begin()
write(28,90,"H  •  03",108,paper,8)
write(31,189,"RESCUE  /  救援起降区",38,sand,1)
finish(26,1921)

begin()
d.rounded_rectangle((8,9,503,243),19,ink,paper,4)
d.rectangle((20,17,494,67),fill=red)
write(255,39,"观光缆车    •    SKYLINE",27,paper,1,"mm")
write(255,133,"山海线",83,paper,2,"mm")
write(254,207,"G A R D E N S    /    Q U A Y",20,aqua,1,"mm")
finish(27)

for n in (28,29):
    begin()
    for j in range(108):
        x,y=rand.gauss(253,99),rand.gauss(134,47)
        if 12<x<483 and 24<y<224:
            colors=("#bb7332","#cf953d","#e6be7f","#927237","#805a25") if n==28 else ("#f4bb91","#e0aaaa","#d6a5bd","#d28f98")
            leaf(x,y,rng(7,26),rng(-3.1,3.1),rand.choice(colors))
    finish(n)

begin()
d.rectangle((16,18,495,235),fill=ink,outline=paper,width=6)
write(254,72,"严禁烟火",71,sand,2,"mm")
write(253,177,"NO  OPEN  FLAME",38,paper,1,"mm")
finish(30,121)

begin()
for i in range(8):
    x=64*i
    d.polygon([(x,206),(x+28,206),(x+105,54),(x+77,54)],paper)
finish(31,1685)
atlas.save(root/"assets/city-prints.png", optimize=True)

# A cut-paper botanical mask for the full-profile crown. Build at twice
# the runtime resolution, then box-filter to antialias the tiny veinlets.
from math import hypot
N=768
canopy=Image.new("RGBA",(N,N))
pen=ImageDraw.Draw(canopy)
color=lambda n: (int(n),int(n),int(n*.91),255)

def blade(x,y,a,L):
    w=rng(.17,.27)
    curve=rng(-.16,.22)
    v=randi(166,251)
    def point(u,z):
        return (x+L*(u*cos(a)-z*sin(a)),y+L*(u*sin(a)+z*cos(a)))
    A,B,C,D,E,F,G,H=[point(u,z) for u,z in ((0,0),(.24,w*.86),(.55,w+curve*.38),
                     (.79,.58*w+curve*.81),(1.,curve),(.78,-w*.56+curve*.79),(.54,-w+curve*.38),(.24,-.86*w))]
    pen.polygon([A,B,C,D,E,F,G,H],fill=color(v))
    pen.polygon([A,E,F,G,H],fill=color(v*rng(.65,.91)))
    pen.line([A,E],fill=color(min(255,v+15)),width=2)
    pen.line([A,C],fill=color(v*.75),width=1)

for plane in range(1):
    for j in range(15):
        a=(j+rng(-.39,.39))*2*pi/15
        start=(N/2+rng(-47,47),N/2+rng(-47,47))
        L=rng(169,299)
        target=(start[0]+L*cos(a),start[1]+L*sin(a))
        pen.line((start,target),fill=color(99),width=7)
        for k in range(7):
            t=.10+k*.14
            off=rng(.58,1.26)*(-1 if k%2 else 1)
            pos=(start[0]+L*t*cos(a),start[1]+L*t*sin(a))
            s=L*rng(.22,.51)*(1.-t*.72)
            tip=(pos[0]+s*cos(a+off),pos[1]+s*sin(a+off))
            pen.line([pos,tip],fill=color(randi(98,123)),width=4)
            for m in (1,2,3):
                u=m/3
                xy=(pos[0]*(1-u)+tip[0]*u,pos[1]*(1-u)+tip[1]*u)
                blade(*xy,a+off+rng(-.25,.25)+(.81 if m==1 else -.88 if m==2 else .12),rng(31,55))
canopy.resize((384,384),Image.Resampling.LANCZOS).save(root/"assets/city-cluster.png",optimize=True)
