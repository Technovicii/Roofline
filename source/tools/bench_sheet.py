#!/usr/bin/env python3
import argparse
from pathlib import Path
from PIL import Image,ImageFont,ImageDraw,ImageOps
p=argparse.ArgumentParser()
p.add_argument('data',type=Path)
p.add_argument('dest',type=Path)
p.add_argument('--before',default='before-bench')
p.add_argument('--after',default='after-bench')
args=p.parse_args()
deck={
 '铃市': [('0-panorama','钟楼天际线'),('0-street','街巷及立面'),('0-glide','实际滑翔')],
 '旧港': [('1-panorama','灯塔及港湾'),('1-street','码头入口'),('1-glide','灯塔降落线')],
 '云台': [('2-panorama','风塔及列车'),('2-street','站房街道'),('2-first-person','第一人称跑动')],
 '城外': [('escape','F9 逃亡')],
}
font='/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc'
t=lambda size:ImageFont.truetype(font,size,index=2)
args.dest.mkdir(parents=True,exist_ok=True)
for name,records in deck.items():
    panes=[]
    for id,label in records:
        files=[args.data/f'{prefix}-{id}.jpg' for prefix in (args.before,args.after)]
        if any(not f.exists() for f in files):continue
        panes.append((label,files))
    if not panes: continue
    w,h=672,378
    gap,lm,M,T=18,30,22,124
    rowh=h+59
    out=Image.new('RGB',(2*lm+2*w+gap,T+len(panes)*rowh+M),'#111820')
    d=ImageDraw.Draw(out)
    d.text((lm,18),'越脊  /  V7 BETA',fill='#f3b47c',font=t(24))
    d.text((lm,49),name+'  ·  实机画面对照',fill='#edece7',font=t(31))
    for j,heading in enumerate(('V6.4 原版','V7 Beta')):
        d.text((lm+j*(w+gap),94),heading,fill='#9eb4bc',font=t(17))
    for row,(label,files) in enumerate(panes):
        y=T+row*rowh
        for j,f in enumerate(files):
            im=ImageOps.contain(Image.open(f).convert('RGB'),(w,h),Image.Resampling.LANCZOS)
            x=lm+j*(w+gap)
            out.paste(im,(x,y))
        d.text((lm,y+h+9),label,fill='#d6e0e4',font=t(18))
    d.text((lm,T+len(panes)*rowh-9),'相同画质、位置及游戏镜头；均为运行中的 Godot 游戏画面。',fill='#8c9aa3',font=t(15))
    n={'铃市':'Market','旧港':'Harbor','云台':'Station','城外':'Escape'}[name]
    out.save(args.dest/f'Roofline-V7-{n}-AB.jpg',quality=94)
