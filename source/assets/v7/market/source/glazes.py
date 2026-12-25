"""铃市 / Brine & lacquer. Original, reproducible material maps; no outside imports.
python glazes.py       # Python 3.11+, numpy, scipy, Pillow
Packed ORM uses glTF swizzle: R=local AO, G=roughness, B=metalness.
Tangent-normal Y is up (OpenGL). Atlas order embedded in bellwork.py.
"""
import numpy as np
from scipy.ndimage import map_coordinates as sample, gaussian_filter as blur
from PIL import Image
from pathlib import Path
O=Path(__file__).resolve().parent.parent
D=384; rng=np.random.default_rng(17365099)
s=np.mgrid[0:D,0:D].astype('float32')/D
def noise(f,fy=None,uv=None):
    a=fy or f;b=f
    uv=uv if uv is not None else s
    return sample(rng.normal(0,1,(a,b)).astype('float32'),(uv[0]*a,uv[1]*b),order=3,mode='grid-wrap')
def sat(x):return np.clip(x,0,1)
def broad(s1=1.):
    return np.sum([noise(int(4*2**i*s1))*0.69**i for i in range(7)],axis=0)/1.6
def curve(x,a=0,b=1):
    q=sat((x-a)/(b-a))
    return q*q*(3-2*q)
def v(x):return np.stack([x,x,x],axis=-1)
def normal(height,fine=.6):
    # Heights in texels at face coverage, across the whole tile (not atlas discontinuities).
    h=blur(height,fine,mode='wrap')
    dx=(np.roll(h,-1,axis=1)-np.roll(h,1,axis=1))*.5
    dy=(np.roll(h,-1,axis=0)-np.roll(h,1,axis=0))*.5
    n=np.stack((-dx,dy,np.ones_like(dx)),axis=-1)
    return .5+.5*n/np.linalg.norm(n,axis=2,keepdims=True)
def write(stem,images):
    field=np.concatenate([np.concatenate(images[i:i+4],axis=1) for i in range(0,len(images),4)],axis=0)
    pixels=(sat(field)*255+.5).astype('uint8')
    Image.fromarray(pixels).save(O/(stem+'.png'),compress_level=9)
paint=[];orm=[];relief=[]
def store(color,height,roughness,metal=0,ao=1,fine=.55):
    local=1.-.14*sat(blur(height,3,mode='wrap')-height)-.061*sat(blur(height,11,mode='wrap')-height)
    rough=np.broadcast_to(roughness,(D,D))
    paint.append(v(color) if color.ndim==2 else color)
    relief.append(normal(height,fine))
    orm.append(np.stack([sat(local*ao),sat(rough),sat(np.broadcast_to(metal,(D,D)))],axis=-1))
def cedar():
    # Longitudinal cutting with low-contrast annual rings, tight knots and age checks.
    long=s+.003*np.stack((noise(5,7),noise(2,3)))
    for j,k in ((.287,.356),(.55,.81),(.87,.26)):
        dy=(s[0]-j+.5)%1-.5;dx=(s[1]-k+.5)%1-.5
        long[0]-=dy*.87*np.exp(-dy*dy*275-dx*dx*36)
    grain=noise(6,83,long)*.63+noise(19,153,long)*.43
    split=curve(noise(6,244,long),-1.42,-2.39)
    soft=.31*np.sin(long[0]*(2*np.pi*22)+noise(3,9))
    checks=curve(noise(9,172,long),1.72,2.25)*curve(noise(8,32),0,1.6)
    rain=.12*curve(noise(12,48),.41,1.56)
    gray=.922+.081*grain+.068*soft+noise(78)*.018-.33*split+rain-.37*checks
    store(v(gray)*[1.,.977,.91],.15*grain+.23*soft-.64*split-.89*checks,.586+.078*grain+rain)
def brick():
    x,y=s[1],s[0]
    y=(y+noise(13)*.0016)*9
    x=(x+noise(9)*.0021)*4 + .5*(np.floor(y)%2)
    edge=np.minimum(np.abs(x-np.rint(x))/4,np.abs(y-np.rint(y))/9)
    mortar=curve(edge,.008,.0024)
    tooth=noise(298);scale=broad()
    stones=rng.uniform(.704,1.055,(9,4))[np.floor(y).astype(int)%9,np.floor(x).astype(int)%4]
    salt=.07*curve(scale,.2,1.4)
    gray=stones+tooth*.026+salt+scale*.024
    store(v(gray)*(1-v(mortar))*[1.,.94,.836]+v(mortar*(.46+tooth*.045)),scale*.22-2.4*mortar+.15*tooth,.78-.036*scale,ao=1-.172*mortar)
def copper():
    grain=broad();spots=sat(curve(grain,.02,1.7)*.88+.23*curve(noise(164),1.22,2.22))
    hair=curve(noise(35,255),1.86,2.77)
    old=.941-.064*grain+.045*noise(145)+.174*hair
    store(v(old)*(1-v(spots))*[1.,.954,.888]+v(spots)*[.364,.745,.744],grain*.25-spots*.32-.33*hair,
           .394+.118*grain+.216*spots-.175*hair,.716-.568*spots)
def stone():
    grit=noise(384);void=curve(grit,-1.24,-2.15)
    tone=broad();salt=curve(tone,.24,1.94)
    store(.891+.073*tone+grit*.029-.242*void+.04*salt,.299*tone+grit*.133-.677*void,.782+.06*tone-.11*salt)
def lacquer():
    rub=broad();grain=noise(6,115);chip=curve(rub+.18*grain,1.62,2.36)
    store(v(.89+.027*rub+.036*grain+.027*noise(127))*(1-v(chip))+v(chip)*[.57,.475,.373],.122*rub+.066*grain-1.04*chip,
          .402+.091*rub+chip*.213,.028)
def glass():
    # Old ribbed transom glass. Soot collects under the cames instead of ringing every highlight.
    run=noise(153,7);grit=noise(271)
    ice=np.sin((s[1]+noise(11,5)*.0012)*np.pi*46)
    stain=curve(run,.44,1.94)*curve(noise(33),.19,1.1)
    store(v(.96+.039*run+.015*grit+.023*ice-.26*stain)*[.94,1.,.987],.26*ice+.023*run+.163*stain,
            .242+.11*run+.245*stain,.084)
def linen():
    warp=np.sin(s[0]*2*np.pi*128);weft=np.cos(s[1]*2*np.pi*112)
    thread=warp*weft
    raw=noise(171)
    store(.953+.042*thread+.043*raw+.048*noise(12),.069*thread+.041*raw,.815+.081*thread,fine=.42)
def glaze():
    tint=broad();grain=noise(375)
    pits=curve(grain,1.32,2.21)*curve(tint,.3,1.47)
    store(.933-.284*pits+.048*tint+.016*grain,.243*tint-.66*pits,.323+.072*tint+.162*pits,.027)
def cobble():
    """Staggered sawn courts. RGB = value, height-driven roughness, cavity.
    A second global field in world metres moves the runoff per building."""
    d=768
    rng2=np.random.default_rng(713)
    y,x=np.mgrid[0:d,0:d]/d
    y1=(y+.0007*sample(rng2.normal(0,1,(37,37)),(y*37,x*37),mode='grid-wrap'))*12
    x1=(x+.0006*sample(rng2.normal(0,1,(27,27)),(y*27,x*27),mode='grid-wrap'))*6+.5*(np.floor(y1)%2)
    grout=np.minimum(np.abs(x1-np.rint(x1))/6,np.abs(y1-np.rint(y1))/12)
    a0=curve(grout,.0041,.0011);a=curve(grout,.0099,.0001)
    shade=rng2.uniform(.699,.934,(12,6))[np.floor(y1).astype(int)%12,np.floor(x1).astype(int)%6]
    pores=rng2.normal(0,1,shade.shape)
    sediment=sum(sample(rng2.normal(0,1,(n,n)),(y*n,x*n),mode='grid-wrap')*.66**i for i,n in enumerate([4,8,16,32,64,128,256]))
    lich=curve(sediment,1.41,2.3)
    g=.962*shade+pores*.029-.266*a0-.058*a+.047*sediment+.061*lich
    r=.69+.14*a+.051*sediment
    z=shade+.055*sediment-.477*a-.085*a0
    write('court', [np.stack([g,r,z],axis=-1)])
if __name__=='__main__':
    for f in (cedar,brick,copper,stone,lacquer,glass,linen,glaze): f()
    write('glaze',paint);write('glaze_relief',relief);write('glaze_orm',orm)
    cobble()
