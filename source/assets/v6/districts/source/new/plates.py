"""Finish samples and bilingual, hand-set wayfinding. Textures are packed inside each .blend.
No network access. Pillow, NumPy, DejaVu Sans Bold and Noto Sans CJK SC are needed only to regenerate."""
from pathlib import Path
from PIL import Image,ImageFont,ImageDraw,ImageFilter
import random
from math import sin,cos,pi
import numpy as np
SIGNS={
'silverline':[
('银 线 商 区','SILVERLINE  /  UPPER TERRACE','S.2'),
('迁 居 咨 询','NORTHBANK   •   WELCOME CENTRE','01'),
('天空竞速赛','AERIAL CIRCUIT    /   START','02'),
('上 升 风 道','UPDRAFT   /   AERIAL EXCHANGE','03'),
('空 中 连 廊','HIGH WALK   /   DISTRICT 7','04'),
('临 海 天 台','OVERLOOK   /   WEST TERRACE','05'),
('终 点 平 台','FINISH   /   SEA DECK','06'),
('北岸新城  ·  安居计划','NORTHBANK  /  TOMORROW IS HERE','N')],
'glasssea':[
('南 栈','NANZHAN   /   SALT FLATS','N.3'),
('雷 击 遗 址','WEATHER SURVEY  /  RELIC','01'),
('玻 璃 海','GLASS SEA   /   LOWLANDS','02'),
('低 空 极 光','OBSERVATION   /   AURORA','03'),
('低 温 盐 层','SALT MANTLE  /  RESERVE','04'),
('白 岭 支 路','BAILING   /   JUNCTION','05'),
('白 岭','BAILING   /   HILL ROAD','06'),
('旧 南 栈','INDUSTRIAL ZONE   /   CLOSED','X')],
'relay':[
('中 央 联 络 站','CENTRAL RELAY   /   PUBLIC HALL','C.4'),
('听 证 大 厅','PUBLIC HEARING   /   SHELTER','01'),
('调 度 档 案','DISPATCH RECORDS   /   EAST','02'),
('阅 览 窗 口','OPEN ARCHIVE   /   WEST','03'),
('协 调 办 公 室','RELOCATION COORDINATOR','04'),
('高 地 通 道','HIGHLAND   /   EVACUATION','05'),
('避 难 大 厅','SHELTER   /   OBSERVATION DECK','06'),
('应 急 物 资','EMERGENCY   /   SUPPLIES','+')],
'northbank':[
('北 岸 新 城','NORTHBANK   /   AUTUMN','N.9'),
('雁回声音档案室','YANHUI   /   SOUND ARCHIVE','01'),
('回湾老面馆','HUIWAN   /   NOODLES','02'),
('白 岭 公 园','BAILING   /   KITE PARK','03'),
('海 角 栈 道','SEAFRONT   /   GLASS SEA','04'),
('北 岸 站','NORTHBANK   /   DEPARTURES','05'),
('开 往 北 方','NORTHBOUND   /   PLATFORM 1','06'),
('下 午  15:20','1   /   TO THE INTERIOR  •  ON TIME','→')]}
def arr(c):return np.array([int(c[i:i+2],16) for i in (0,2,4)],dtype=np.float32)
def ss(z,art):
    im=Image.new('RGB',(1024,2048),'#152638')
    d=ImageDraw.Draw(im)
    def font(sz,zh=False):
        if zh:
            for p in (Path('/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc'),Path('C:/Windows/Fonts/msyhbd.ttc')):
                if p.exists():return ImageFont.truetype(str(p),sz,index=2 if 'Noto' in p.name else 0)
        return ImageFont.truetype('DejaVuSans-Bold.ttf',sz)
    base,accent,dark={
        'silverline':('173650','6FF3E0','0F2535'),
        'glasssea':('302F54','D6ACF1','1B2749'),
        'relay':('123D48','F6B769','142C3C'),
        'northbank':('0E4D51','FFE4A1','142E32')
    }[z]
    for i,(cn,en,code) in enumerate(SIGNS[z]):
        top=i*256
        bg,hi,low=('#'+base,'#'+accent,'#'+dark)
        if z=='northbank' and i in [1,2]:bg,hi,low=('#723726','#FFE3A1','#492922')
        if z=='silverline' and i==7:bg,hi,low=('#115564','#FFF6AA','#0D374A')
        d.rectangle((0,top,1023,top+255),fill=bg)
        d.rectangle((0,top+1,243,top+254),fill=low)
        d.rectangle((244,top+34,247,top+222),fill=hi)
        d.rectangle((0,top+249,1023,top+255),fill=hi)
        d.text((122,top+112),code,fill=hi,font=font(105 if len(code)<=2 else 82),anchor='mm')
        d.text((122,top+193),'YANHUI',fill='#F4F4EC',font=font(25),anchor='mm')
        ft=font(84 if len(cn)<7 else 78,True)
        d.text((283,top+85),cn,fill='#FFFCF2',font=ft,anchor='lm')
        d.text((288,top+192),en,fill=hi,font=font(30),anchor='lm')
        for j in range(3):
            x=926+j*19;y=top+99
            d.line([(x,y+13),(x+16,y-14),(x+32,y+13)],fill=hi,width=5)
    im.save(art['sign'])
def make(z,path):
    keys=('pave','relief','sign','glass','veil','leaf','tide')
    art={k:path/(z+'_'+k+('.png' if k in ['veil','leaf','sign'] else '.jpg')) for k in keys}
    seed=list(SIGNS.keys()).index(z)
    r=np.random.default_rng(428+seed);rng=random.Random(539+seed)
    ss(z,art)
    n=768
    X,Y=np.meshgrid(np.arange(n)/n,np.arange(n)/n)
    def noise(w,h=None):
        if h is None:h=w
        return np.asarray(Image.fromarray(r.standard_normal((h,w)).astype('f')).resize((n,n),Image.Resampling.BICUBIC))
    def conv(a):return Image.fromarray(np.clip(a,0,255).astype('uint8'))
    def smooth(t):return np.clip(t,0,1)
    def save(k,a,q=89):conv(a).save(art[k],quality=q,subsampling=0)
    # A weathered tile, mechanically cut with bronze inlay and stamped plate corners.
    cloudy=noise(14)*2.8+noise(26)*1.7+noise(54)*1.9+noise(127)*2.5+noise(420)*3.3
    fine=noise(740)
    body=arr(['B1C1CA','5F8899','9A9C97','B4AC97'][seed])
    surf=body+(cloudy+fine*4.35)[:,:,None]
    relief=cloudy*.07+fine*.177
    if z=='glasssea':
        f=np.ones_like(X)*10;g=f.copy()
        for u,v in r.random((24,2)):
            xt=np.minimum(np.abs(X-u),1-np.abs(X-u));yt=np.minimum(np.abs(Y-v),1-np.abs(Y-v))
            d=np.sqrt(xt*xt+yt*yt)
            g=np.minimum(g,np.maximum(f,d));f=np.minimum(f,d)
        grain=g-f
        seams=np.exp(-grain*58)
        magma=noise(3)*.38+noise(7)*.31+noise(17)*.13+noise(40)*.05
        surf=arr('54799C')+(cloudy*.61+fine*1.61)[:,:,None]+seams[:,:,None]*arr('6E7075')+magma[:,:,None]*np.array([-59,42,18])
        surf[np.logical_and(grain<.0025,noise(20)>.14)]=arr('E1FAFC')
        relief=relief*.25+seams*2.21
    else:
        u,v=[np.mod(t*4,1) for t in [X,Y]]
        joint=np.minimum(np.minimum(u,1-u),np.minimum(v,1-v))*n/4
        surf+=np.repeat(np.repeat(r.normal(0,5,(4,4)),n//4,axis=0),n//4,axis=1)[:,:,None]
        relief-=3.3*np.exp(-joint/1.3)
        surf-=np.exp(-joint/1.18)[:,:,None]*73
        if z=='silverline':
            corner=np.sqrt(np.square(np.minimum(u,1-u)-.052)+np.square(np.minimum(v,1-v)-.052))
            surf[corner<.016]=arr('668091');surf[corner<.010]=arr('99AAB6')
            surf[(abs(u-.5)<.002) & (abs(v-.5)<.18)]=arr('C0D1D6')
            relief[corner<.016]-=3.3
        if z=='relay':
            surf[np.abs(u-.053)<.003]=arr('BC8D59')
            surf[noise(600)>1.8]+=23.
        if z=='northbank':
            surf+=noise(80,20)[:,:,None]*4
            surf[noise(610)<-1.72]-=19.
    save('pave',surf,90)
    gy,gx=np.gradient(relief)
    d=np.sqrt(1+gx*gx+gy*gy)
    save('relief',np.stack([-.62*gx/d,.62*gy/d,1./d],axis=-1)*126+128,89)
    # Low evening reflections on a repeated curtain-wall sheet. A few lit interiors
    # sit *behind* the aluminium spacer grid, not painted over the frame.
    sky,mid,base=[('5488B1','FFCAA2','375975'),('24375D','B492A8','17253C'),('365661','AFBCC5','1C344A'),('4694AE','F4BB7B','365A62')][seed]
    col=lambda k:arr(k)
    skyf=smooth((.575-Y)/.51)[:,:,None]
    pane=col(mid)+(col(sky)-col(mid))*skyf
    pane+=np.minimum(0,.59-Y)[:,:,None]*44.
    im=conv(pane)
    draw=ImageDraw.Draw(im)
    for k in range(37):
        x=rng.randint(-20,n);w=rng.randint(9,60);top=rng.randint(389,635)
        c=tuple(np.clip(col(base)+rng.randint(-8,24),0,255).astype('uint8'))
        draw.rectangle((x,top,x+w,n),fill=c)
        if k%2:draw.rectangle((x+w*.47,top-rng.randint(9,38),x+w*.47+2,top),fill=c)
        for floor in range(top+8,n,11):
            if rng.random()<.38:draw.line((x+2,floor,x+w-2,floor),fill=tuple(min(255,j+20) for j in map(int,c)))
    a=np.asarray(im.filter(ImageFilter.GaussianBlur(2.1))).astype('f')
    for x in range(0,n,64):
        for y in range(0,n,96):
            a[y:y+96,x:x+64]+=rng.uniform(-11,14)
            if rng.random()<.24:a[y+9:y+15,x+8:x+56]=arr('FCD79A')*.7+a[y+9:y+15,x+8:x+56]*.3
            if rng.random()<.23:a[y+69:y+86,x+12:x+51]*=.76
            if z=='glasssea' and rng.random()<.16:a[y:y+89,x:x+64]*=.3
    a+=noise(25,4)[:,:,None]*5.6
    a[:,::64]=arr(base);a[:,1::64]=arr('B0B9BB')
    a[::96,:]=arr(base);a[1::96,:]=arr('A8B3B8');a[2::96,:]=arr(base)
    for j in range(83,96):a[j::96,:]*=.7
    save('glass',a,92)
    # The water is intentionally shallow and horizontally streaked.
    basewater=arr(['3F7085','4C6F93','375562','428C94'][seed])
    sea=noise(21,188)*8+noise(53,396)*6+noise(7,30)*4+noise(137,676)*5
    aa=basewater+sea[:,:,None];aa[sea>28]+=52
    save('tide',aa,86)
    if z=='glasssea':
        h,w=256,768
        v,u=np.meshgrid(np.arange(h)/h,np.arange(w)/w,indexing='ij')
        x=u*2*pi
        y=v+.055*np.sin(2*x)+.016*np.sin(5*x)
        band=np.exp(-abs(y-.76)*6)*smooth((1-y)*5)*smooth(y*4)
        light=1.05+.26*np.sin(x*59+np.cos(x*12))+.10*np.sin(x*117)+.11*np.sin(x*27)+.29*np.sin(x*4)
        a=band*light*smooth(u*13)*smooth((1-u)*13)*216
        rgb=arr('56E5EA')+(arr('B077F6')-arr('56E5EA'))*smooth((.68-y)*2)[:,:,None]
        conv(np.concatenate([rgb,a[:,:,None]],axis=2)).save(art['veil'])
    # Ginkgo spray atlas. Angular leaf fans rather than radial star billboards.
    if z=='northbank':
        im=Image.new('RGBA',(512,512),(205,161,35,0));d=ImageDraw.Draw(im)
        for i in range(390):
            a=rng.random()*2*pi;rad=rng.random()**.52
            x=256+195*rad*cos(a);y=256+182*rad*sin(a)
            w=rng.uniform(12,34)
            edge=rng.uniform(-2.9,2.9)
            c=rng.choice(['#CA811D','#DFA228','#F1C448','#FCD134','#F5D774','#FFC635','#D18521','#AD881D'])
            pts=[(x,y)]+[(x+w*(.79 if k==3 else 1)*cos(edge+k*.28),y+w*(.79 if k==3 else 1)*sin(edge+k*.28)) for k in range(7)]
            d.polygon(pts,fill=c)
        im.save(art['leaf'])
    return art
