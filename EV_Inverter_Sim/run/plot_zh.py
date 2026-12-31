"""把首页用到的几张英文图画成中文版。数据和画法与原程序相同，只换文字；不改原来的英文图和 CSV。
在 EV_Inverter_Sim 里运行：python run/plot_zh.py
结果：results/figures/zh/*.png 和 literature_check/zh/comparison.png"""
import os, re, sys, pandas as pd, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
from matplotlib.figure import Figure; from matplotlib.text import Text
KEEP={'04_modelA_vs_modelB.png','06_ai_accuracy.png','09_best_designs_v2.png','11_ai_vs_simulation_only.png','12_sensitivity.png','comparison.png'}
W={ # 整句
'Efficiency':'效率','Current distortion (THD)':'电流畸变（THD）','Junction temperature':'结温','Model B minus model A (percentage points)':'模型 B 减模型 A（百分点）','Model B minus model A (°C)':'模型 B 减模型 A（°C）','Test case number':'工况编号',
'Transistor temperature':'晶体管温度','Diode temperature':'二极管温度','Current distortion':'电流畸变','Capacitor current':'电容电流','DC voltage ripple':'母线电压波动','Random forest':'随机森林','Linear formula':'线性公式','Average error (% of the error of a simple linear formula)':'平均误差（占简单线性公式误差的 %）','AI prediction error on 447 unseen designs':'AI 对 447 个没见过的设计的预测误差','Designs that break a limit':'不合格的设计数','Finding the 18 bad designs':'找出 18 个不合格设计',
'Inverter plus estimated extra motor cost (USD)':'逆变器成本加估算的电机附加成本（美元）','Average driving efficiency (%), AI prediction':'平均行驶效率（%），AI 预测','Average driving efficiency (%), simulated':'平均行驶效率（%），仿真','Switching frequency (kHz)':'开关频率（kHz）','Settings the optimiser chose':'优化选出的设置',
'Best designs from 4 random starts each':'各用 4 个随机起点得到的最好设计','Simulation only\n(840 designs simulated)':'只用仿真\n（仿真 840 个设计）','ANN\n(20 designs simulated)':'ANN\n（仿真 20 个设计）','GPR\n(20 designs simulated)':'GPR\n（仿真 20 个设计）','Overall quality from simulated results (higher is better)':'按仿真结果算的综合得分（越高越好）','Score of each random start':'每个随机起点的得分','The AI methods also need the 3,000 training simulations once.':'AI 方法另外需要一次性的 3000 次训练仿真。',
'Efficiency of the cheapest design':'最便宜设计的效率','Its cost':'它的成本',
'Measured efficiency (%)':'实测效率（%）','Model efficiency (%)':'模型效率（%）','420 V motor drive: close match':'420 V 电机驱动：很接近','Grey band: ±0.5 points':'灰色带：±0.5 个百分点','Inverter loss over drive cycle (kWh)':'行驶工况的逆变器损耗（kWh）','800 V drive cycle: SiC gap smaller, still there':'800 V 行驶工况：SiC 差距变小，但还在','Measured':'实测','Model, Si IGBT':'模型，Si IGBT','Model, SiC, before change':'模型，SiC，修改前','Model, SiC, now':'模型，SiC，现在','Measured (300 A module)':'实测（300 A 模块）','Model (different 400 A module)':'模型（另一种 400 A 模块）','Output (kVA)':'输出（kVA）','Efficiency (%)':'效率（%）','750 V SiC: gap grows with load':'750 V SiC：负载越大差距越大'}
P=[(r'^The two models agree closely in all (\d+) test cases$',r'两个模型在全部 \1 个工况中都很接近'),(r'^First comparison \((\d+) cases\)$',r'第一次对比（\1 个工况）'),(r'^Optimised designs \((\d+) cases\)$',r'优化后的设计（\1 个工况）'),(r'^([\d.e+-]+) points$',r'\1 个百分点'),(r'^(\d+) found$',r'找到 \1'),(r'^(\d+) missed$',r'漏掉 \1'),(r'^(\d+) best designs from 4 random starts$',r'4 个随机起点得到的 \1 个最好设计'),(r'^mostly (\w+)$',r'多数用 \1'),(r'^Simulation only \((\d+) designs\)$',r'只用仿真（\1 个设计）'),(r'^GPR, checked by simulation \((\d+) designs\)$',r'GPR，经仿真检查（\1 个设计）'),(r'^mean ([\d.]+)$',r'平均 \1'),(r'^A missing marker means this device type is not among the best designs in that case\.(.*)$',lambda m:'没有标记：该情况下最好的设计里没有这种器件。'+('空心标记：仿真时刚好有一项超限。' if m[1] else '')),(r'^SiC \(best\)\n(.*)$',r'SiC（最好）'+'\n'+r'\1')]
OK=re.compile(r'^[\s\d.,%°$−+\-/:=–]*$|^(\d+ V )?(Si IGBT|SiC|Si MOSFET)( \(\d+\))?$|^(GPR|ANN|RF)$|^[\d.]+ (°C|A)$|^Si IGBT\n.*$|^\$\\mathdefault')
P+=[(r'^Main result$','主要结果'),(r'^Coolant (.*)$',r'冷却液 \1'),(r'^Thermal resistance (.*)$',r'热阻 \1'),(r'^Switching loss ([+-].*)$',r'开关损耗 \1'),(r'^Module and capacitor price (.*)$',r'模块和电容价格 \1'),(r'^SiC module price (.*)$',r'SiC 模块价格 \1'),(r'^More city driving$','市区驾驶更多'),(r'^More highway driving$','高速驾驶更多'),(r'^THD limit (.*)$',r'THD 限值 \1'),(r'^DC ripple limit (.*)$',r'母线波动限值 \1'),(r'^Voltage rise time (.*)$',r'电压上升时间 \1'),(r'^Motor inductance penalty x(.*)$',r'电机电感代价 ×\1'),(r'^SiC low-current switching loss x2$','SiC 小电流开关损耗 ×2')]
miss=set()
def tr(s):
    if s in W: return W[s]
    for a,b in P:
        if re.match(a,s): return re.sub(a,b,s)
    if s and not OK.match(s) and not re.search('[\u4e00-\u9fff]',s): miss.add(s)
    return s
old=Figure.savefig; csv=pd.DataFrame.to_csv
def save(f,name,**k):
    n=os.path.basename(name)
    if n not in KEEP: return
    f.canvas.draw()
    for a in f.axes:
        for g,s,l in ((a.get_xticks,a.set_xticks,a.get_xticklabels),(a.get_yticks,a.set_yticks,a.get_yticklabels)):
            t=[x.get_text() for x in l()]; u=[tr(x) for x in t]
            if t!=u: s(g(),u)
    for t in f.findobj(Text): t.set_text(tr(t.get_text()))
    if n!='comparison.png': f.tight_layout()
    d=os.path.join(os.path.dirname(name),'zh'); os.makedirs(d,exist_ok=True); old(f,os.path.join(d,n),**k); print('zh',n)
up=matplotlib.RcParams.update
def update(self,*a,**k): up(self,*a,**k); self['font.family']=['Microsoft YaHei','Segoe UI','DejaVu Sans']; self['axes.unicode_minus']=False
matplotlib.RcParams.update=update
Figure.savefig=save; pd.DataFrame.to_csv=lambda self,*a,**k: csv(self) if not a else None
for p in ('run/plot_tables.py','literature_check/compare_literature.py'):
    p=os.path.abspath(p); sys.path.insert(0,os.path.dirname(p)); exec(compile(open(p,encoding='utf-8').read(),p,'exec'),{'__file__':p,'__name__':'__main__'})
if miss: print('没有翻译：',ascii(sorted(miss)))
