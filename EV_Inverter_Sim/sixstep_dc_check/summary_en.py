"""Draws cause.png and modulation_compare.png again with English text -> cause_en.png, modulation_compare_en.png. Same program as summary.py.
The two pictures show the results before the fix, so the old data in backup_before_sixstep_fix is read (kept on the PC only)."""
import os, re
from matplotlib.figure import Figure; from matplotlib.text import Text
here=os.path.dirname(os.path.abspath(__file__)); old=Figure.savefig
T={'正式控制器（增益 1）':'original controller (gain 1)','增益 1，初始电流取精确稳态值':'gain 1, exact steady-state start current','增益 0.5':'gain 0.5','增益 0.1':'gain 0.1','角度固定（增益 0）':'fixed angle (gain 0)','正式结果的统计时段':'window used for results','时间 (ms)':'Time (ms)','直流分量最大值 (A)':'Largest DC component (A)','800 V SiC，4000 rpm：直流分量随时间的变化':'800 V SiC, 4000 rpm: DC component over time','正式结果，A 相':'before the fix','正确稳态，A 相':'steady state','电流 (A)':'Current (A)','同一工况的 A 相电流':'Phase A current in the same case','逆变器损耗 (kW)':'Inverter loss (kW)','电流 THD (%)':'Current THD (%)','六步方波':'Six-step','实心：正式结果；空心菱形：正确稳态':'filled: before the fix; hollow diamond: correct steady state'}
def save(f,name,**k):
    f.canvas.draw()
    for a in f.axes: a.set_xticks(a.get_xticks(),[T.get(t.get_text(),t.get_text()) for t in a.get_xticklabels()]) if any(t.get_text() in T for t in a.get_xticklabels()) else None
    for t in f.findobj(Text): t.set_text(T.get(t.get_text(),t.get_text())); assert not re.search('[\u4e00-\u9fff]',t.get_text()),t.get_text()
    for a in f.axes:
        if a.get_title().startswith('Phase A'): h,l=a.get_legend_handles_labels(); a.legend(h,[T[x] for x in l],fontsize=8,loc='upper left')
    f.tight_layout(); old(f,name.replace('.png','_en.png'),**k)
Figure.savefig=save
src=open(os.path.join(here,'summary.py'),encoding='utf-8').read().replace("C.to_csv('compare.csv',index=False)","None").replace("'../results/main_all.csv'","'../backup_before_sixstep_fix/results/main_all.csv'").replace("'../all_figures/data/main_077.mat'","'../backup_before_sixstep_fix/all_figures/data/main_077.mat'")
exec(compile(src,os.path.join(here,'summary.py'),'exec'),{'__file__':os.path.join(here,'summary.py'),'__name__':'__main__'})
