"""Render the ROOFLINE V6.4 boot artwork. Requires Pillow and NumPy."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import numpy as np
import sys

w, h = 1100, 680
x, y = np.meshgrid(np.arange(w),np.arange(h))
light = np.exp(-((x-.73*w)/(.43*w))**2 - ((y-.65*h)/(.52*h))**2)
grain = np.random.default_rng(2026).normal(0,.8,(h,w))
grid = (np.minimum(x%52,y%52)==0) * 2.1
rgba = np.stack([6+light*23+grain+grid,14+light*25+grain+grid,22+light*22+grain+grid],axis=-1)
im=Image.fromarray(np.uint8(np.clip(rgba,0,255))).convert("RGB")
d=ImageDraw.Draw(im)
index = int(sys.argv[2]) if len(sys.argv)>2 else 0
sans=ImageFont.truetype(sys.argv[1],63,index=index)
small=ImageFont.truetype(sys.argv[1],17,index=index)
tiny=ImageFont.truetype(sys.argv[1],13,index=index)
for layer,(base,color) in enumerate([(459,"#213843"),(481,"#1a2832"),(514,"#15222d"),(560,"#101c26")]):
    rng=np.random.default_rng(37+layer)
    ridge=[]
    for xi in range(0,w+40,39):
        yi=round(base - rng.integers(50,165) * np.exp(-((xi-810)/400)**2))
        ridge.append((xi,yi))
    d.polygon(ridge+[(w,h),(0,h)],fill=color)
d.line([(627,471),(801,327),(852,356),(947,276),(1100,401)],width=3,fill="#cb9256")
d.line([(627,471),(735,471),(754,496),(1100,496)],width=1,fill="#5b685e")
d.line([(91,100),(113,68),(139,95),(166,58),(192,95)],width=4,fill="#ffbd73")
d.text((90,184),"R O O F L I N E",font=sans,fill="#f2efe8")
d.text((93,295),"越脊   V6.4   三声收到",font=small,fill="#f1bd87")
d.line([(93,330),(492,330)],width=1,fill="#526369")
d.text((93,595),"ROOFTOP SERIES     •     T H R E E   R E P L I E S",font=tiny,fill="#a0b4b0")
d.text((93,617),"正在载入",font=tiny,fill="#d5e2db")
out=Path(__file__).resolve().parents[1]/"assets/v64-boot.png"
temporary = out.with_suffix(".temp-splash")
im.save(temporary,format="PNG",optimize=True)
temporary.replace(out)
