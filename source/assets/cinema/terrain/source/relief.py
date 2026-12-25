"""USGS terrain data courtesy of the U.S. Geological Survey; Mapzen Terrain Tiles
(see docs/CINEMA-TERRAIN.md). This is a collage, not a geodetic reconstruction.
Run with system Python 3, Pillow and numpy before exporting the Blender source.
"""
from pathlib import Path
from PIL import Image
import numpy as np
from math import tau
HERE=Path(__file__).resolve().parent
def area(x,y):
    def tile(x,y):
        a=np.array(Image.open(HERE/f'tile_{x}_{y}.png')).astype('f')
        return a[:,:,0]*256.+a[:,:,1]+a[:,:,2]/256.-32768.
    return np.block([[tile(x+i,y+j) for i in range(2)] for j in range(2)])
def read(h,x,y):
    x,y=[np.clip(t,0,h.shape[0]-1.001) for t in (x,y)]
    i=x.astype('i');j=y.astype('i')
    a=x-i;b=y-j
    return (1-b)*(h[j,i]*(1-a)+h[j,i+1]*a)+b*(h[j+1,i]*(1-a)+h[j+1,i+1]*a)
def damp(x):
    t=np.clip(x,0,1)
    return t*t*(3-2*t)
def peak(x,y,s):
    return np.exp((np.cos(x-y)-1.)/(s*s))
N=2048
M=256
A=np.arange(N,dtype='f')[None,:]/N*tau
def shape(i):
    north=area(334,705); sierra=area(343,791); peaks=area(393,746)
    r=np.linspace(472.,1152.,M,dtype='f')[:,None]
    # Three distinct watershed transects. The foreground pier, pass and
    # railway stage need different negative space toward the player's horizon.
    a=A+(.0,.84,-.95)[i]
    f=(r-472.)/680.
    q=70.+f*165.
    near=read(north,254.+q*np.sin(a),255.-q*np.cos(a))
    b=a+(1.4,2.2,3.9)[i]
    middle=read(sierra,256.+q*np.sin(b),255.-q*np.cos(b))
    # Distant glacial escarpment; rock peaks back the northern rail line.
    z=(r-875.)/277.
    c=A+(-.202,-.93,.061)[i]
    summit=read(peaks,251.-np.clip(z,0,1)*207.+19.*np.sin(2.*c),
                245.+218.*np.sin(c*1.+.035))
    upper=read(north,242.+207.*np.sin(c+1.),255.-207.*np.cos(c+1.))
    summit=(summit-1940.)/2120.
    summit=summit*damp((np.cos(c)+.15)*3.)+upper/2800.*(1.-damp((np.cos(c)+.15)*3.))
    n=np.maximum(.0,(near-310.)/2170.)
    m=np.maximum(.0,(middle-1270.)/2050.)
    n*=damp((r-481.-14*np.sin(A*4.)+11*np.cos(7*A))/91.)
    n*=1.-damp((r-582.)/107.)
    m*=damp((r-632.)/135.)*(1.-damp((r-785.)/153.))
    # Softer shoulders reflect the variable depth of the cirques.
    # Long foreland ridges and shallow coastal strata are not glacial spires.
    weathered=summit.copy()
    for d in (2,4,5,7,11):
        weathered=(np.roll(weathered,d,1)+np.roll(weathered,-d,1)+2.*weathered)*.25
    rubble=(.41,.69,.52)[i]
    relief=np.maximum(.0,summit*(1.-rubble)+weathered*rubble)
    s=relief*damp((r-886.)/146.)
    # A port with a bay rather than a closed mountain bowl.
    if i==0:
        H=145*n+254*m+465*s
        H*=1.-.27*peak(A,.63,.24)-.17*peak(A,3.5,.35)
    if i==1:
        H=86*n+122*m+162*s
        H*=1.-.75*peak(A,-.34,.45)-.65*peak(A,2.04,.38)
    if i==2:
        H=147*n+210*m+396*s
        H*=1.-.14*peak(A,.38,.23)-.16*peak(A,-2.53,.5)
    # Dense detail follows the original geology, not a collection of
    # evenly spaced triangulated peaks. Never touch the playable radius.
    # Retain smaller incisions on high, optically flattened escarpments.
    # Three more USGS elevation samples minus their low-pass envelopes.
    # All angles closed periodically; the source never wraps across a cut.
    for j,(source,angle,ray,amp) in enumerate([
        (north,1.9+3*A+.218*i,58.+145*f,23.),
        (sierra,3.1+7*A-.463*i,146.+35*np.sin(8*f+A*2),13.),
        (peaks,1.4+11*A,145.+23*np.cos(3*A+15*f),8.)
    ]):
        t=read(source,255.+ray*np.sin(angle),254.-ray*np.cos(angle))
        high=t-(np.roll(t,3,1)+np.roll(t,-3,1)+2*t)/4.
        H+=amp*(.74,.42,.62)[i]*np.tanh(high/154.)*damp((r-530.)/537.)*damp(H/75.)
    return r, np.array(H-6.5,dtype='f')
def sample_polar(h,x,z):
    u=np.arctan2(x,-z)*(N/tau)
    j=(np.hypot(x,z)-472.)*((M-1)/680.)
    i=np.floor(u).astype('i'); a=u-i
    q=np.clip(np.floor(j).astype('i'),0,M-2); b=np.clip(j-q,0,1)
    k=i%N;l=(k+1)%N
    v=(h[q,k]*(1-a)+h[q,l]*a)*(1-b)+b*(h[q+1,k]*(1-a)+h[q+1,l]*a)
    return np.where((j>=0)&(j<=M-1),v,-10.)
def atlas(r,h,i):
    ca,sa=np.cos(A),np.sin(A)
    x=r*sa; z=-r*ca
    # Differential basis at every atlas texel, in actual game metres.
    dr=np.gradient(h,680./(M-1),axis=0)
    dt=(np.roll(h,-1,1)-np.roll(h,1,1))/(2*tau*r/N)
    dx=dr*sa+dt*ca; dz=-dr*ca+dt*sa
    m=np.sqrt(1+dx**2+dz**2)
    # Directional visibility tested along the matching early/late key.
    yaw=np.radians((33.,-17.,156.)[i]); alt=np.radians((25.,10.3,23.)[i])
    oc=np.zeros_like(h)
    for d in (4.,8.,14.,22.,34.,49.,70.,93.,125.,160.,210.,270.,350.,440.,560.):
        y=sample_polar(h,x+np.sin(yaw)*d,z-np.cos(yaw)*d)
        oc=np.maximum(oc,(y-h)/d-np.tan(alt))
    lit=1.-damp(oc*3.5)
    # Cavity shading samples a family of neighbour wedges at two scales.
    bowl=np.zeros_like(h)
    for d in (3,9,21):
        bowl+=np.maximum(0,np.roll(h,+d,axis=1)+np.roll(h,-d,axis=1)+
            h[np.clip(np.arange(M)+d,0,M-1),:]+h[np.clip(np.arange(M)-d,0,M-1),:]-4*h)/(d*7.)
    return np.stack([.5-.5*dx/m,.5-.5*dz/m,lit,1./(1.+bowl)],axis=-1)
def png(path,arr):
    Image.fromarray(np.round(np.clip(arr*255,0,255)).astype('uint8')).save(path)
if __name__=='__main__':
    coasts=[]
    for i,k in enumerate(['market','harbor','station']):
        r,h=shape(i)
        print(k,h.min(),h.max(),np.percentile(np.max(h/r,axis=0),[1,50,99]),flush=True)
        np.save(HERE/(k+'.npy'),h)
        png(HERE.parent/(k+'_gradient.png'),atlas(r,h,i))
        crest=np.max((h+2.)/r,axis=0); ridge=r[np.argmax((h+2.)/r,axis=0),0]
        shore=np.stack([crest/.44,ridge/1200.,np.zeros_like(crest)],axis=-1)
        coasts.extend([shore]*4)
    png(HERE.parent/'skyline.png',np.stack(coasts,axis=0))
