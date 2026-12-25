"""512x3x4 angular horizon profile derived directly from our GLBs.
Each 4-row band stores relative height, an approximate horizontal distance,
the prevalence of emissive architecture, and a stroke mask. Stdlib only.
python3 build_headlands.py [output_directory]
"""
import struct,sys,math,zlib,json
from pathlib import Path
OUT=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else Path(__file__).resolve().parent.parent
def chunk(t,d):
    return struct.pack('!I',len(d))+t+d+struct.pack('!I',zlib.crc32(t+d))
def save(path,w,h,data):
    assert len(data)==w*h*4
    body=b''.join(b'\0'+bytes(data[4*w*y:4*w*(y+1)]) for y in range(h))
    path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('!2I5B',w,h,8,6,0,0,0))
                     +chunk(b'IDAT',zlib.compress(body,9))+chunk(b'IEND',b''))
def read(glb):
    raw=glb.read_bytes();l=struct.unpack_from('<I',raw,12)[0];js=json.loads(raw[20:20+l]);blob=raw[28+l:]
    def attr(index,dim):
        a=js['accessors'][index];v=js['bufferViews'][a['bufferView']];pos=v.get('byteOffset',0)+a.get('byteOffset',0)
        assert a['componentType']==5126
        for j in range(a['count']):yield struct.unpack_from('<'+'f'*dim,blob,pos+j*v.get('byteStride',dim*4))
    for m in js['meshes']:
        for p in m['primitives']:
            a=p['attributes'];yield from zip(attr(a['POSITION'],3),attr(a['TEXCOORD_0'],2))
def bake():
    data=[];n=512
    for name in ('market','harbor','station'):
        height=[0.]*n;light=[0.]*n;radius=[660]*n
        for (x,y,z),(u,v) in read(OUT/(name+'.glb')):
            dist=max(math.hypot(x,z),1.)
            i=round(math.atan2(x,-z)*n/math.tau)%n
            height[i]=max(height[i],max(0,y+2)/dist);radius[i]=min(radius[i],dist)
            if u>.89 and y>0:light[i]=max(light[i],(y+2)/dist)
        row=[]
        for i in range(n):
            w=[(i+k)%n for k in (-2,-1,0,1,2)]
            h=max(height[j] for j in w)*.3+max(height[j] for j in w[1:4])*.7
            r=min(radius[j] for j in w[1:4])
            l=max(light[j] for j in w[1:4]);row.extend([min(round(h*576),255),round(r/3),min(round(l*600),255),255])
        data.extend(row*4)
    save(OUT/'headlands.png',512,12,data)
if __name__=='__main__':bake()
