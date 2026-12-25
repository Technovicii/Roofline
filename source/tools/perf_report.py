#!/usr/bin/env python3
import argparse,json
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('before',type=Path)
p.add_argument('after',type=Path)
p.add_argument('output',type=Path)
a=p.parse_args()
pre=json.loads(a.before.read_text())['measurements']
post=json.loads(a.after.read_text())['measurements']
names={'0':'铃市','1':'旧港','2':'云台','panorama':'全景','street':'正常街面','first-person':'第一人称跑跳'}
text=["# V7 Beta · 帧时间与渲染负载", "",
"测试环境：Linux，Godot 4.5.1，Mesa llvmpipe 软件 OpenGL。固定 864×486 窗口、相同画质、位置、原生机位和输入。关闭合成间隔限制（本机无可用 V-Sync），60 Hz 脚本模拟保持输入位置可复现。下表的 FPS 由**实际壁钟间隔**算得，不取 HUD 的名义 FPS。CPU 并发占用及缓存状态不完全一致；绝对帧率不能外推到用户的独显或核显。",
"",
"| 场景 | 样本/版本 | 平均 FPS A→B | P50 / P95 / P99 毫秒 A→B | 绘制提交中位数 A→B | 渲染图元中位数 A→B |",
"| --- | ---: | ---: | --- | ---: | ---: |"]
def f(n):return f'{n:,.0f}'
def times(x):return ' / '.join(f(x[k]) for k in ('median_ms','p95_ms','p99_ms'))
for key,x in pre.items():
    if key not in post or 'samples' not in x:continue
    y=post[key]
    label='天际逃亡・连续前进' if key=='escape' else names[key[0]]+'・'+names.get(key[2:],key[2:])
    text.append(f"| {label} | {x['samples']} / {y['samples']} | {x['wall_avg_fps']:.2f} → {y['wall_avg_fps']:.2f} | {times(x)} → {times(y)} | {f(x['draws_median'])} → {f(y['draws_median'])} | {f(x['primitives_median'])} → {f(y['primitives_median'])} |")
text.extend(["","### 读数限制","",
"样本量不用于推断 0.1% Low；每段 P99 仅作当次尖峰提示。软件路径不可把 CPU 和 GPU 时间分开，Godot 的纹理分配计数不是独立显存实测。真实显卡的独立 GPU/CPU 帧时、VRAM、编译尖峰和 Windows 长时间运行均未测。核心玩法验证使用更长输入序列，不能替代独显帧时。","",
"不建议以此表给 RTX 5060 或任何核显承诺 60 FPS。选择「核显优先」时，使用旧有视觉预算接口降低新增细节，不减少任何实体障碍。"])
a.output.write_text('\n'.join(text)+'\n')
