"""North Works, original trim textures. Run in normal Python, with Pillow and NumPy.
No photos, font embedding, external texture sources or runtime generation.
The Noto Sans CJK typeface is only needed when reprinting the service tags.
"""
from pathlib import Path
import os
import numpy as np
from PIL import Image,ImageDraw,ImageFont
root=Path(__file__).resolve().parent.parent
font=os.environ.get('V7_FONT','/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc')
rand=np.random.default_rng(4328)
D=256
G=9
P=D-2*G
cmap=np.zeros((4,4*D,4*D,3),np.uint8)
Y,X=np.mgrid[0:P,0:P]
def noise(nx,ny=None):
    return np.array(Image.fromarray(rand.normal(size=(ny or nx,nx)).astype(np.float32)).resize((P,P),Image.Resampling.BICUBIC))
def mix(a,b,t):
    if isinstance(t,np.ndarray) and t.ndim==2:t=t[:,:,None]
    return np.asarray(a)*(1.-t)+np.asarray(b)*t
def sat(t):return np.clip(t,0.,1.)
def rgb(t):return np.array(tuple(bytes.fromhex(t)),np.float32)
def canvas(t):return np.broadcast_to(rgb(t),(P,P,3)).copy()
def save(i,c,h,rough,metal,ao=1.,em=None,gain=1.):
    # Positive up in Blender; array grows downward.
    dy,dx=np.gradient(h)
    v=np.stack([-dx*gain,dy*gain,np.ones_like(dx)],2)
    n=(v/np.linalg.norm(v,axis=2)[:,:,None]+1.)*127.5
    orm=np.stack(np.broadcast_arrays(ao,rough,metal,h)[:3],2)*255.
    if em is None:em=canvas('000000')
    for k,a in enumerate((c,n,orm,em)):
        cmap[k,(i//4)*D:(i//4+1)*D,i%4*D:(i%4+1)*D]=np.pad(a.clip(0,255).round().astype(np.uint8),((G,G),(G,G),(0,0)),'edge')
cloud=noise(6)*.4+noise(24)*.25+noise(90)*.17+noise(224)*.09
grain=noise(214)
rain=noise(76,4)*.32+noise(163,3)*.12+noise(32,6)*.26
drip=sat((rain-.08)*sat(1.3-1.4*Y/P))
for i,t in ((0,'bc9a7b'),(11,'ac5942')):
    f=Y/(P/15);b=X/(P/7)+(f.astype(int)%2)*.5
    a=rand.standard_normal((16,9))[f.astype(int),b.astype(int)]
    dx=np.minimum(b%1,1-b%1)*P/7
    dy=np.minimum(f%1,1-f%1)*P/15
    lip=sat((np.minimum(dx,dy)-.28+noise(184)*.15)*.65)
    c=mix(rgb('928b81'),rgb(t),lip)
    c*=np.clip(1+.067*a+.08*cloud+.033*grain-.25*drip,.62,1.23)[:,:,None]
    save(i,c,.65*lip+.08*a+.12*cloud+.06*grain,.76-.12*drip,0,.81+.19*lip)
for i,col in [(1,'607888'),(2,'c9905c'),(7,'c8d0c5')]:
    scratch=noise(53,211)*.051+noise(15,228)*.056
    ox=sat(.6*cloud+rain*.37+grain*.07-.31)
    bare=sat((grain*.11+noise(92)*.12+cloud*.36-.5)*4)
    if i==1:bare*=sat(1.4-np.minimum(Y,P-1-Y)/20)+.12
    c=mix(rgb(col),rgb('96513e' if i==1 else '4f756d'),ox*.81)
    c=mix(c,rgb('c6c7be'),bare*.71)
    c*=(1+.077*cloud+.086*rain+.016*grain+.39*scratch-.14*drip)[:,:,None]
    save(i,c,cloud*.038+scratch*.081+.023*grain-.04*ox-.09*bare,.4+.22*ox-.05*rain+.04*grain,(.29 if i==1 else .78)*(1-.71*ox)+bare*.19)
for i,t in ((3,'9ea19f'),(8,'444a52')):
    pore=sat((grain-1.12)*.8)
    if i==3:
        y0=(Y-14)%104;x0=(X-14)%104
        bore=sat(2.9-np.sqrt(np.minimum(y0,104-y0)**2+np.minimum(x0,104-x0)**2))
        seam=sat(1.3-np.abs(X-P*.5))+sat(1.27-np.abs(Y-P*.5))
        age=drip*.65
    else:
        bore=0.
        seam=sat(1.45-np.abs(X%59.5-29.75))*.55+sat(1.4-np.abs(Y%119-59.5))*.61
        age=sat((cloud*.8+.085*noise(7)+.1*rain-.16)*4)
        X2=np.minimum(X,P-1-X);Y2=np.minimum(Y,P-1-Y)
        seam+=sat(3.7-X2)*.62+sat(2.1-Y2)*.49
        # Torch-on roll lips, faded patch, rusty seams and granular binder.
        patch=(X>68)&(X<107)&(Y>25)&(Y<95)
        age+=patch*.146
    wear=cloud*.108+grain*.057-.08*age-.29*bore-.15*seam-.18*pore
    if i==8:
        wear+=.122*patch-.169*age-.078*seam+.058*grain
    save(i,canvas(t)*(1+wear)[:,:,None],wear*.64-.41*bore-.18*seam,.74-(.43 if i==8 else .17)*age+.025*grain,0.,1-.26*bore-.08*pore-.1*seam)
# Backlit glazing. Mullions in the near set are solid geometry in Blender.
for i,t in [(4,'385568'),(5,'da9a5b'),(13,'c4bb9d')]:
    edge=np.minimum(np.minimum(X,Y),np.minimum(P-1-X,P-1-Y))
    tint=.22*(1-Y/P)+.06*noise(6,2)-.09*drip+.03*grain
    base=canvas(t)
    if i==4:
        shade=sat((Y/P-(.57+.12*noise(6,1)+.03*noise(33,1)))*9)
        c=base*(.76+tint-.22*shade)[:,:,None]
        e=rgb('526a85')*sat(.29+.21*tint-.16*shade)[:,:,None]
    else:
        blind=(Y%17<3)*.066
        silhouette=sat((Y/P-(.78+.06*noise(12,1)))*7)*.17
        curtains=(.47-.47*np.cos(np.pi*X/16))*.098+.06*noise(16,2)
        shift=sat(.74+tint-(blind+silhouette+curtains)-.2*sat((Y/P-.44)*6))
        c=base*shift[:,:,None]
        e=(rgb('ffcf8d') if i==5 else rgb('cbe6e8'))*(shift*.85)[:,:,None]
    save(i,c,grain*.009+rain*.006,.355+.05*rain,.018,.75+.25*sat(edge/12),e)
blade=Y%17
lip=sat((blade-1)/4)*sat((17-blade)/2)
save(6,canvas('727e80')*(.36+.67*lip-.09*drip+.021*grain)[:,:,None],lip*1.44+.04*grain,.56-.22*lip,.58,.35+.65*lip)
rot1=(X+Y)%34-17;rot2=(X-Y)%34-17
lug=sat(2.57-np.abs(rot1))*sat(13.-np.abs(rot2))*sat(1.24-np.abs(rot2)/11)
pit=sat((-grain-.52)*.32)
save(9,canvas('717e80')*(1-.1*pit+.52*lug+.05*grain+.09*cloud)[:,:,None],lug*.87+cloud*.13+grain*.062,.45+pit*.09,.61)
# District silhouette: irregular staggered windows across six bays, eight floors.
fy=Y/(P/8);fx=X/(P/6)
shade=rand.uniform(.06,1.,size=(8,6))[fy.astype(int),fx.astype(int)]
span=(fy%1>.34)&(fy%1<.89)&(fx%1>.16)&(fx%1<.84)&(abs(fx%1-.5)>.021)
facade=mix(rgb('485667'),rgb('c5bdab'),span*shade*.56)
save(12,facade,grain*.015-span*.42,.58-.28*span,.18,.85+.15*span,mix(rgb('96aec1'),rgb('f1ab77'),sat(2*shade-.7))*((shade**4*.81+.064)*span)[:,:,None])
# Original cast enamel dated markers. No directional or mission information.
for i,t in [(10,'164052'),(14,'853d2d'),(15,'25504e')]:
    im=Image.new('RGB',(P,P),'#'+t);dr=ImageDraw.Draw(im)
    cream='#e4d6ba';bronze='#dec592'
    def letter(label,y,s,c=cream):
        f=ImageFont.truetype(font,s,index=2)
        dr.text((P/2,y),label,font=f,fill=c,anchor='mm')
    dr.rounded_rectangle((7,7,P-8,P-8),radius=9,outline=cream,width=3)
    for x in (16,P-17):
        for y in (16,P-17):
            dr.ellipse((x-3,y-3,x+3,y+3),fill='#8d9186')
    if i==10:
        letter('云 台 机 务',43,31)
        letter('YUNTAI  ·  DEPOT',77,17,bronze)
        dr.line((26,98,212,98),fill=bronze,width=2)
        letter('定 期 检 修',122,24)
        letter('09  /  18',161,38)
        letter('工 务 班    0 7',201,17,bronze)
    elif i==14:
        letter('铸 件   ·   检 修',44,23)
        letter('W  03',107,57)
        dr.line((26,153,212,153),fill=bronze,width=2)
        letter('WORKS',185,24,bronze)
    else:
        letter('配 电   ·   检 修',44,23)
        letter('E  05',107,57)
        dr.line((26,153,212,153),fill=bronze,width=2)
        letter('ELECTRIC',185,24,bronze)
    c=np.asarray(im).astype(float);lettered=(c[:,:,0]>185).astype(float)
    c=mix(c,rgb('907565'),sat(grain*.29+cloud-.71))
    save(i,c*(1-.22*drip+.032*grain)[:,:,None],.12*lettered+.021*grain,.36+.14*drip,.24)
for i,n in enumerate(('Pigment','NormalGL','ORM','Afterglow')):
    Image.fromarray(cmap[i]).save(root/('NorthWorks_'+n+'.png'))
