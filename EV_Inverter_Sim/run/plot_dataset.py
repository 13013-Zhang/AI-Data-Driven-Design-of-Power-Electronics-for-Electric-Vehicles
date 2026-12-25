"""Analysis figures for results/dataset_all.csv. Run from EV_Inverter_Sim:  python run/plot_dataset.py
"Matched" = 4000-12000 rpm, 40-120 kW output, 8-20 kHz, so devices and modulations are compared under similar conditions."""
import numpy as np, pandas as pd, matplotlib; matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.colors import LinearSegmentedColormap
plt.rcParams.update({'font.family':['Segoe UI','DejaVu Sans'],'font.size':11,'axes.edgecolor':'#c2c2c2','axes.labelcolor':'#666666','xtick.color':'#666666','ytick.color':'#666666','text.color':'#191919',
 'axes.spines.top':False,'axes.spines.right':False,'axes.grid':True,'grid.color':'#e7e7e7','axes.axisbelow':True,'axes.titlesize':12,'axes.titleweight':'bold','axes.titlelocation':'left','figure.dpi':150,'legend.frameon':False})
BL,OR='#257de0','#f47230'; O='results/analysis/'
T=pd.read_csv('results/dataset_all.csv'); V=T[T.valid==1].copy()
V['kW']=V.Pout/1e3; V['loss']=100-V.eff; V['sic']=V.dev.str.startswith('sic')
load=V.kW.between(40,120); M=V[load&(V.speed>=4000)&V.fsw.between(8000,20000)]; W=M[M['mod']!='SIXSTEP']
D=['igbt750','sic750','igbt1200','sic1200','igbt1700','sic1700']; N=dict(zip(D,['400 V  Si IGBT','400 V  SiC','800 V  Si IGBT','800 V  SiC','1000 V  Si IGBT','1000 V  SiC'])); MD=['SIXSTEP','DPWM','SVPWM','THIPWM','SPWM']
def dot(ax,x,y,c,label=None,txt=None,side=False):
    q=np.percentile(x,[25,50,75]); ax.plot([q[0],q[2]],[y,y],color=c,lw=3,alpha=.45,solid_capstyle='round'); ax.plot(q[1],y,'o',ms=9,color=c,mec='white',mew=1.5,label=label)
    if txt and side: ax.annotate(txt.format(q[1]),(q[2],y),xytext=(8,0),textcoords='offset points',va='center',fontsize=10)
    elif txt: ax.annotate(txt.format(q[1]),(q[1],y),xytext=(0,9),textcoords='offset points',ha='center',fontsize=10)
    return q
def save(f,n): f.savefig(O+n,bbox_inches='tight',facecolor='white'); plt.close(f)
# 1 devices
f,ax=plt.subplots(figsize=(8,4.2))
for k,d in enumerate(D): x=W[W.dev==d].eff; q=dot(ax,x,-k,OR if 'igbt' in d else BL,txt='{:.1f}%'); print('dev',d,len(x),q.round(2))
ax.set_yticks([-k for k in range(6)],[N[d] for d in D]); ax.grid(axis='y',visible=False); ax.set_ylim(-5.5,.7); ax.set_xlabel('Inverter efficiency (%)'); ax.set_title('Efficiency by device under matched conditions\n(dot = median, bar = middle 50% of designs)'); save(f,'1_device_efficiency.png')
# 2 modulation
f,a=plt.subplots(1,2,figsize=(11,4.4),sharey=True)
for ax,c,t,s in((a[0],'loss','Loss (% of input power)','{:.2f}'),(a[1],'THDi','Phase current THD (%)','{:.1f}')):
    for k,m in enumerate(MD):
        for sic,dy,col in((False,.17,OR),(True,-.17,BL)): x=M[(M['mod']==m)&(M.sic==sic)&(~M.dev.str.contains('1700'))][c]; q=dot(ax,x,-k+dy,col,label=('SiC' if sic else 'Si IGBT') if k==0 else None,txt=s,side=True); print(c,m,sic,len(x),q.round(2))
    ax.set_xlabel(t); ax.grid(axis='y',visible=False); ax.set_ylim(-4.6,.8); ax.set_xlim(left=0)
a[0].set_yticks([-k for k in range(5)],['Six-step','DPWM','SVPWM','THIPWM','SPWM']); a[0].set_title('Loss by modulation'); a[1].set_title('Current distortion by modulation'); a[1].legend(loc='lower right'); f.suptitle('Matched conditions, 400 V and 800 V devices',x=.07,ha='left',color='#666666',fontsize=11); f.tight_layout(); save(f,'2_modulation.png')
# 3 switching frequency
f,a=plt.subplots(1,3,figsize=(12,4),sharey=True); X=V[load&(V.speed>=4000)&(V.speed<=9000)&(V['mod']!='SIXSTEP')]; e=np.array([4,8,12,16,20,28,40])*1e3
for ax,(v,p) in zip(a,(('400 V',('igbt750','sic750')),('800 V',('igbt1200','sic1200')),('1000 V',('igbt1700','sic1700')))):
    for d,c in zip(p,(OR,BL)):
        x=X[X.dev==d]; b=pd.cut(x.fsw,e); g=x.groupby(b,observed=True).agg(f=('fsw','median'),lo=('loss',lambda s:s.quantile(.25)),m=('loss','median'),hi=('loss',lambda s:s.quantile(.75)),n=('loss','size')); g=g[g.n>=8]
        ax.fill_between(g.f/1e3,g.lo,g.hi,color=c,alpha=.15,lw=0); ax.plot(g.f/1e3,g.m,'-o',color=c,lw=2,ms=6,mec='white',label='Si IGBT' if 'igbt' in d else 'SiC'); print('fsw',d,g.round(2).to_string())
    ax.set_title(v); ax.set_xlabel('Switching frequency (kHz)'); ax.set_xlim(0,40)
a[0].set_ylabel('Loss (% of input power)'); a[0].set_ylim(0,10); a[0].legend(loc='upper right'); f.suptitle('PWM only, 40-120 kW, 4000-9000 rpm (line = median, band = middle 50% of designs)',x=.05,ha='left',color='#666666',fontsize=11); f.tight_layout(); save(f,'3_switching_frequency.png')
# 4 efficiency map
cm=LinearSegmentedColormap.from_list('b',['#cce3fd','#6aabf1','#257de0','#0e3d7e']); sp=np.array([1,2.5,4,6,8,10,12])*1e3; tq=np.array([20,40,70,110,160,220,320])
f,a=plt.subplots(1,2,figsize=(12,4.6),sharey=True)
for ax,d in zip(a,('igbt1200','sic1200')):
    x=V[(V.dev==d)&(V['mod']!='SIXSTEP')]; H=np.full((6,6),np.nan)
    for i in range(6):
        for j in range(6):
            s=x[x.torque.between(tq[i],tq[i+1])&x.speed.between(sp[j],sp[j+1])].eff
            if len(s)>=3: H[i,j]=s.median()
    im=ax.pcolormesh(range(7),range(7),H,cmap=cm,vmin=92,vmax=99.5,edgecolors='white',lw=2); ax.grid(False); print(d,np.round(H,1))
    for i in range(6):
        for j in range(6):
            if H[i,j]==H[i,j]: ax.text(j+.5,i+.5,f'{H[i,j]:.1f}',ha='center',va='center',color='white' if H[i,j]>96 else '#191919',fontsize=10)
    ax.set_xticks(range(7),[f'{int(s)}' for s in sp]); ax.set_yticks(range(7),tq); ax.set_xlabel('Motor speed (rpm)'); ax.set_title(N[d]); ax.spines[:].set_visible(False)
a[0].set_ylabel('Torque (Nm)'); f.colorbar(im,ax=a,label='Median efficiency (%)',pad=.02); save(f,'4_efficiency_map.png')
# 5 infeasible
f,ax=plt.subplots(figsize=(8,4.2))
for k,d in enumerate(D):
    x=V[V.dev==d]; h=100*(x.TjOK==0).mean(); c=100*(x.capOK==0).mean(); print('infeasible',d,round(h,1),round(c,1),round(100*(x.feasible!=1).mean(),1))
    for v,dy,col,l in((h,.19,OR,'Overheating'),(c,-.19,BL,'Capacitor overload')): ax.barh(-k+dy,v,.34,color=col,label=l if k==0 else None); ax.text(v+.3,-k+dy,f'{v:.1f}%',va='center',fontsize=10)
ax.set_yticks([-k for k in range(6)],[N[d] for d in D]); ax.grid(axis='y',visible=False); ax.set_xlabel('Share of designs (%)'); ax.set_title('Why designs were rejected'); ax.legend(loc='lower right'); save(f,'5_rejected_designs.png')
# 6 drivers: rank correlation within each device, averaged over devices, PWM only
inp={'fsw':'Switching frequency','nCap':'Number of capacitors','RgOnX':'Turn-on gate resistor','RgOffX':'Turn-off gate resistor','Lscale':'Motor inductance','speed':'Motor speed','torque':'Torque'}; out={'eff':'Efficiency','TjT':'Transistor\ntemperature','THDi':'Current\nTHD','IcapRms':'Capacitor\ncurrent','dVdcPct':'Bus voltage\nripple','volume':'Volume','cost':'Cost'}
x=V[V['mod']!='SIXSTEP']; C=sum(x[x.dev==d][list(inp)+list(out)].corr('spearman').loc[list(inp),list(out)] for d in D)/6; print(C.round(2).to_string())
f,ax=plt.subplots(figsize=(9.5,4.8)); dv=LinearSegmentedColormap.from_list('d',['#dc3c3d','#efefef','#257de0']); ax.pcolormesh(range(8),range(8),C.values[::-1],cmap=dv,vmin=-1,vmax=1,edgecolors='white',lw=2); ax.grid(False)
for i in range(7):
    for j in range(7): v=C.values[::-1][i,j]; ax.text(j+.5,i+.5,f'{v:+.2f}',ha='center',va='center',color='white' if abs(v)>.6 else '#191919',fontsize=10)
ax.set_xticks(np.arange(7)+.5,out.values()); ax.set_yticks(np.arange(7)+.5,list(inp.values())[::-1]); ax.spines[:].set_visible(False); ax.tick_params(length=0); ax.set_title('What each design choice affects\n(rank correlation: +1 rises together, -1 opposite, 0 no link)'); save(f,'6_what_matters.png')
