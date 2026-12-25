"""Figures for result tables that had no figure yet. Run from EV_Inverter_Sim: python run/plot_tables.py   -> results/figures/"""
import os, glob, numpy as np, pandas as pd, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
from matplotlib.colors import LinearSegmentedColormap
from matplotlib.ticker import FuncFormatter, NullFormatter
plt.rcParams.update({'font.family':['Segoe UI','DejaVu Sans'],'font.size':11,'axes.edgecolor':'#c2c2c2','axes.labelcolor':'#666666','xtick.color':'#666666','ytick.color':'#191919','text.color':'#191919','axes.spines.top':False,'axes.spines.right':False,'axes.grid':True,'grid.color':'#e7e7e7','axes.axisbelow':True,'axes.titlesize':12,'axes.titleweight':'bold','axes.titlelocation':'left','legend.frameon':False})
R='results/'; O=R+'opt/'; F=R+'figures/'; os.makedirs(F,exist_ok=True); BL,OR,AQ,YE,GY='#257de0','#f47230','#00b894','#f2a600','#666666'
BLUES=LinearSegmentedColormap.from_list('b',['#cce3fd','#84b9f3','#257de0','#0e3d7e'])
N={'simos100':'48 V Si MOSFET','igbt750':'400 V Si IGBT','sic750':'400 V SiC','simos650':'400 V Si MOSFET','igbt1200':'800 V Si IGBT','sic1200':'800 V SiC','igbt1700':'1000 V Si IGBT','sic1700':'1000 V SiC'}
M=['SIXSTEP','SPWM','THIPWM','SVPWM','DPWM']; plain=FuncFormatter(lambda v,_:f'{v:g}')
col=lambda d: BL if d.startswith('sic') else OR
mk={'750':'o','1200':'s','1700':'^'}; mark=lambda d: mk[d.replace('sic','').replace('igbt','')]
def save(f,n): f.savefig(F+n,dpi=150,bbox_inches='tight',facecolor='white'); plt.close(f); print(n)
parts=lambda s: pd.concat([pd.read_csv(p) for p in sorted(glob.glob(R+s))])
m=pd.read_csv(R+'main_all.csv')

# 1 loss breakdown
q=m[(m['mod']=='SVPWM')&(m.load=='PMSM')&(m.speed==4000)].set_index('dev').loc[list(N)[::-1]]; f,a=plt.subplots(figsize=(10,4.6)); left=np.zeros(len(q))
for c,n,k in [(['PcondT'],'Transistor conduction',BL),(['Pon','Poff'],'Transistor switching',OR),(['PcondD'],'Diode conduction',AQ),(['Prec'],'Diode recovery',YE)]:
    v=100*q[c].sum(axis=1).values/q.Pout.values; a.barh(range(len(q)),v,left=left,height=.55,color=k,edgecolor='white',linewidth=1.5,label=n); left+=v
for i,v in enumerate(left): a.text(v+.06,i,f'{v:.2f}%',va='center',fontsize=10)
a.set_yticks(range(len(q)),[N[d] for d in q.index]); a.grid(axis='y',visible=False); a.set_xlabel('Inverter loss (% of output power)'); a.set_title('Where the loss comes from (SVPWM, 10 kHz, 4000 rpm)'); a.legend(loc='upper right',bbox_to_anchor=(1,.75)); a.text(0,-.2,'48 V runs at a much smaller load (5 Nm instead of 150 Nm).',transform=a.transAxes,color=GY,fontsize=9.5); save(f,'01_loss_breakdown.png')

# 2 junction temperature
f,ax=plt.subplots(1,3,figsize=(14,4.8),sharey=True,layout='constrained'); m['Tj']=m[['TjT','TjD']].max(axis=1)
for a,(l,s,t) in zip(ax,[('RL',4000,'Resistor-inductor load'),('PMSM',4000,'Motor, 4000 rpm'),('PMSM',10000,'Motor, 10000 rpm')]):
    z=m[(m.load==l)&(m.speed==s)].pivot(index='dev',columns='mod',values='Tj').loc[list(N),M]; h=a.imshow(z,cmap=BLUES,vmin=m.Tj.min(),vmax=m.Tj.max(),aspect='auto')
    for i in range(8):
        for j in range(5): v=z.values[i,j]; a.text(j,i,f'{v:.0f}',ha='center',va='center',fontsize=10,color='white' if v>m.Tj.min()+.42*(m.Tj.max()-m.Tj.min()) else '#191919')
    a.set_xticks(range(5),['Six-step']+M[1:],fontsize=9.5); a.set_yticks(range(8),N.values()); a.set_title(t); a.grid(False); a.set_xticks(np.arange(.5,5),minor=True); a.set_yticks(np.arange(.5,8),minor=True); a.grid(which='minor',color='white',lw=2); a.tick_params(which='both',length=0); a.spines[:].set_visible(False)
f.colorbar(h,ax=ax,label='Hottest junction temperature (°C)',pad=.01); save(f,'02_junction_temperature.png')

# 3 switching-frequency trade-off
w=parts('fsw_part*.csv').sort_values('fsw'); f,ax=plt.subplots(1,3,figsize=(13,4.4),sharey=True)
for a,(v,ds) in zip(ax,[(400,['igbt750','sic750']),(800,['igbt1200','sic1200']),(1000,['igbt1700','sic1700'])]):
    for d in ds:
        s=w[w.dev==d]; y=100*s.Ploss/s.Pout; a.plot(s.THDi,y,'-',marker='s' if d[0]=='i' else 'o',color=col(d),lw=2,ms=7,mec='white',label='Si IGBT' if d[0]=='i' else 'SiC')
        for x,yy,k in zip(s.THDi,y,s.fsw): 
            if k in(5000,15000,30000): a.annotate(f'{k/1e3:g} kHz',(x,yy),xytext=(4,8),textcoords='offset points',fontsize=9,color=GY)
    a.set_yscale('log'); a.yaxis.set_major_formatter(plain); a.yaxis.set_minor_formatter(NullFormatter()); a.set_yticks([.3,.5,1,2,5,10,20]); a.set_xlim(.5,6.9); a.set_title(f'{v} V'); a.set_xlabel('Current distortion THD (%)')
ax[0].set_ylabel('Inverter loss (% of output power)'); ax[0].legend(loc='lower left'); f.suptitle('Faster switching gives cleaner current but more loss',x=.01,ha='left',fontweight='bold',fontsize=13); f.tight_layout(); save(f,'03_frequency_tradeoff.png')

# 4 model A vs model B
v=parts('validate_part*.csv'); v['Tj']=v[['TjT','TjD']].max(axis=1); A=v[v.model=='A'].set_index('case').sort_index(); B=v[v.model=='B'].set_index('case').sort_index(); c=pd.read_csv(O+'check_modelB_v2.csv')
S=[('First comparison',len(A),BL,'o',{'eff':(A.eff,B.eff),'THD':(A.THDi,B.THDi),'Tj':(A.Tj,B.Tj)}),('Optimised designs',len(c),OR,'s',{'eff':(c.effA,c.effB),'THD':(c.THDA,c.THDB),'Tj':(c.TjA,c.TjB)})]
f,ax=plt.subplots(1,3,figsize=(13,4.6))
for a,k,t,u in zip(ax,['eff','THD','Tj'],['Efficiency','Current distortion (THD)','Junction temperature'],['percentage points','percentage points','°C']):
    a.axhline(0,color='#8a8a8a',lw=1); n=0
    for name,cnt,co,mm,D in S: x,y=D[k]; y=y.values-x.values; a.scatter(np.arange(1,cnt+1)+n,y,s=48,c=co,marker=mm,ec='white',label=f'{name} ({cnt} cases)',zorder=3); n+=cnt; print(name,k,np.abs(y).max())
    q=max(abs(np.array(a.get_ylim()))); a.set_ylim(-q,q); a.set_title(t); a.set_ylabel(f'Model B minus model A ({u})'); a.set_xlabel('Test case number')
f.legend(*ax[0].get_legend_handles_labels(),loc='lower center',ncol=2,bbox_to_anchor=(.5,-.07)); f.suptitle('The two models agree closely in all 35 test cases',x=.01,ha='left',fontweight='bold',fontsize=13); f.tight_layout(); save(f,'04_modelA_vs_modelB.png')

# 5 dataset
d=pd.read_csv(R+'dataset_all.csv'); d=d[d.valid==1]; K=['igbt750','sic750','igbt1200','sic1200','igbt1700','sic1700']; f,ax=plt.subplots(1,2,figsize=(13,4.8))
b=ax[0].boxplot([d[d.dev==k].eff for k in K[::-1]],orientation='horizontal',widths=.5,patch_artist=True,whis=(5,95),showfliers=False,medianprops=dict(color='white',lw=2))
for p,k in zip(b['boxes'],K[::-1]): p.set(facecolor=col(k),edgecolor=col(k))
for e in b['whiskers']+b['caps']: e.set(color='#8a8a8a')
ax[0].set_yticks(range(1,7),[N[k] for k in K[::-1]]); ax[0].grid(axis='y',visible=False); ax[0].set_xlabel('Efficiency (%)'); ax[0].set_title(f'Efficiency of {len(d)} simulated designs'); ax[0].text(0,-.2,'Box: middle half of the designs. Lines: 5% to 95%. White line: median.',transform=ax[0].transAxes,color=GY,fontsize=9.5)
off={'igbt750':(0,-17,'center'),'sic750':(0,9,'center'),'igbt1200':(4,-17,'right'),'sic1200':(-4,-17,'left'),'igbt1700':(0,9,'center'),'sic1700':(0,9,'center')}
for k in K:
    s=d[d.dev==k].groupby('nCap')[['cost','volume']].first(); ax[1].plot(s.cost,s.volume,'-',marker=mark(k),color=col(k),lw=1.2,ms=7,mec='white'); e=s.iloc[-1] if off[k][1]>0 else s.iloc[0]; ax[1].annotate(N[k],(e.cost,e.volume),xytext=off[k][:2],textcoords='offset points',ha=off[k][2],fontsize=9.5)
ax[1].set_xscale('log'); ax[1].set_xticks([700,1000,2000,5000,10000],['$700','$1,000','$2,000','$5,000','$10,000']); ax[1].xaxis.set_minor_formatter(NullFormatter()); ax[1].set_xlim(500,14000); ax[1].set_ylim(2.6,7); ax[1].set_xlabel('Inverter cost (log scale)'); ax[1].set_ylabel('Inverter volume (L)'); ax[1].set_title('Cost and volume (each point adds one capacitor)'); f.tight_layout(); save(f,'05_dataset_overview.png')

# 6 AI errors
e=pd.read_csv(R+'ml/ml_errors.csv').pivot(index='target',columns='model',values='MAE'); T=[('loss','Efficiency','points'),('TjT','Transistor temperature','°C'),('TjD','Diode temperature','°C'),('THDi','Current distortion','points'),('IcapRms','Capacitor current','A'),('dVdcPct','DC voltage ripple','points')][::-1]
f,ax=plt.subplots(1,2,figsize=(13,4.4),width_ratios=[2,1]); a=ax[0]
for i,(k,n,u) in enumerate(T):
    for g,co,o in [('ANN',OR,-.17),('GPR',BL,.17)]: r=100*e.loc[k,g]/e.loc[k,'Linear']; a.barh(i+o,r,height=.3,color=co,label=g if i==0 else None); a.text(r+.5,i+o,f'{e.loc[k,g]:.2g} {u}',va='center',fontsize=9.5)
a.set_yticks(range(6),[t[1] for t in T]); a.grid(axis='y',visible=False); a.set_xlim(0,26); a.set_xlabel('Average error (% of the error of a simple linear formula)'); a.set_title('AI prediction error on 447 unseen designs'); a.legend(loc='lower right')
g=pd.read_csv(R+'ml/ml_feasibility.csv').set_index('model').loc[['Linear','ANN','GPR']]; a=ax[1]; a.barh(range(3),g.caught,height=.45,color=BL); a.barh(range(3),g.missed,left=g.caught,height=.45,color='#c2c2c2',edgecolor='white')
for i,(c_,s_) in enumerate(zip(g.caught,g.missed)): a.text(c_/2,i,f'{c_} found',ha='center',va='center',color='white'); s_ and a.text(18.3,i,f'{s_} missed',va='center',fontsize=10)
a.set_yticks(range(3),['Linear formula','ANN','GPR']); a.set_xlim(0,23); a.grid(axis='y',visible=False); a.set_xlabel('Designs that break a limit'); a.set_title('Finding the 18 bad designs'); f.tight_layout(); save(f,'06_ai_accuracy.png')

# 7 convergence
f,ax=plt.subplots(1,2,figsize=(13,4.6))
for a,t,sets in [(ax[0],'First version',[('ANN',OR,[f'ANN_s{i}' for i in range(1,5)]),('GPR',BL,['GPR_s1']),('Simulation only',AQ,['SIM_s1'])]),(ax[1],'Second version (main result)',[('ANN',OR,['ANN_s1_v2']),('GPR',BL,[f'GPR_s{i}_v2' for i in range(1,5)]),('Simulation only',AQ,['SIM_s1_v2'])])]:
    for n,co,L in sets:
        if n[0]=='S' and pd.read_csv(O+f'hist_{L[0]}.csv').gen.iloc[-1]<20: continue      # not finished yet
        for i,x in enumerate(L): h=pd.read_csv(O+f'hist_{x}.csv'); a.plot(h.evals,h.hypervolume,color=co,lw=2,alpha=1 if len(L)==1 else .75,label=(n+(f' ({len(L)} random starts)' if len(L)>1 else '')) if i==0 else None)
    a.set_xscale('log'); a.xaxis.set_major_formatter(FuncFormatter(lambda v,_:f'{v:,.0f}')); a.set_title(t); a.set_xlabel('Designs evaluated (log scale)'); a.set_ylabel('Overall quality (higher is better)'); a.legend(loc='lower right')
f.text(.01,-.03,'ANN and GPR curves use the AI\'s own predictions. The two versions have different limits and cost rules, so compare curves only within a panel.',color=GY,fontsize=9.5); f.tight_layout(); save(f,'07_optimisation_progress.png')

# 8 AI vs simulation for optimised designs
V=pd.concat([pd.read_csv(O+x) for x in ['verify.csv','verify_v2.csv','verify_v3.csv']]).drop_duplicates(['dev','mod','fsw','nCap','RgOnX','RgOffX','Lscale','from']); f,ax=plt.subplots(1,2,figsize=(12.5,5)); print('verified',len(V),V.groupby(V['from'].str[:3]).ok.agg(['sum','size']).to_dict())
for a,x,y,t in [(ax[0],'effSim','effAI','Average driving efficiency (%)'),(ax[1],'THDsim','THDAI','Highest current distortion THD (%)')]:
    for g,co,mm in [('ANN',OR,'s'),('GPR',BL,'o')]: s=V[V['from'].str.startswith(g)]; a.scatter(s[x],s[y],s=44,c=co,marker=mm,ec='white',alpha=.85,label=f'{g} ({len(s)} designs)',zorder=3)
    l=[min(V[x].min(),V[y].min()),max(V[x].max(),V[y].max())]; p=.05*(l[1]-l[0]); l=[l[0]-p,l[1]+p]; a.plot(l,l,'--',color='#8a8a8a',lw=1); a.set_xlim(l); a.set_ylim(l); a.set_aspect('equal'); a.set_xlabel('Simulated'); a.set_ylabel('Predicted by AI'); a.set_title(t)
ax[1].axvline(5,color='#191919',lw=1); ax[1].text(5.02,ax[1].get_ylim()[0]+.03,' limit 5%',fontsize=9.5,color=GY); ax[0].legend(loc='upper left'); f.tight_layout(); save(f,'08_ai_vs_simulation.png')

# 9 best designs of version 2
P=pd.concat([pd.read_csv(O+f'front_GPR_s{i}_v2.csv') for i in range(1,5)]); P['tot']=P.cost+P.costMotor; D=['igbt750','sic750','igbt1200','sic1200']; f,ax=plt.subplots(1,2,figsize=(13,4.8)); rng=np.random.default_rng(0)
for k in D: s=P[P.dev==k]; ax[0].scatter(s.tot,s.eff,s=26,c=col(k),marker=mark(k),ec='white',lw=.4,alpha=.8,label=f'{N[k]} ({len(s)})')
ax[0].set_xlabel('Inverter plus estimated extra motor cost (USD)'); ax[0].set_ylabel('Average driving efficiency (%), AI prediction'); ax[0].set_title(f'{len(P)} best designs from 4 random starts'); ax[0].legend(loc='center right',bbox_to_anchor=(1,.42),markerscale=1.6)
for i,k in enumerate(D[::-1]): s=P[P.dev==k]; ax[1].scatter(s.fsw/1e3,i+rng.uniform(-.2,.2,len(s)),s=22,c=col(k),marker=mark(k),ec='white',lw=.4,alpha=.8); ax[1].text(18.6,i,'mostly '+s['mod'].mode()[0],va='center',fontsize=9.5,color=GY)
ax[1].set_yticks(range(4),[N[k] for k in D[::-1]]); ax[1].set_xlim(9,21.2); ax[1].grid(axis='y',visible=False); ax[1].set_xlabel('Switching frequency (kHz)'); ax[1].set_title('Settings the optimiser chose'); f.tight_layout(); save(f,'09_best_designs_v2.png')

# 10 strict vs relaxed limit
def pick(fn,tag,k): x=pd.read_csv(O+fn); x=x[(x['from']==tag)&(x.dev==k)&(x.ok==1)].sort_values('nCap'); return x.iloc[0]
f,a=plt.subplots(figsize=(9,3.8)); D=['igbt750','igbt1200','sic750','sic1200']
for i,k in enumerate(D):
    s,r=pick('verify_v2.csv','GPR_s1_Lfix_v2',k),pick('verify_v3.csv','GPR_s1_Lfix_v3',k); assert s.nCap==r.nCap; a.plot([s.effSim,r.effSim],[i,i],color='#c2c2c2',lw=2); a.scatter(s.effSim,i,s=90,c=BL,ec='white',zorder=3,label='Strict limit (main result)' if i==0 else None); a.scatter(r.effSim,i,s=45,c=OR,marker='s',ec='white',zorder=4,label='Relaxed limit' if i==0 else None); a.annotate(f'{s.effSim:.2f}'+('' if abs(s.effSim-r.effSim)<.005 else f' → {r.effSim:.2f}'),(r.effSim,i),xytext=(10,0),textcoords='offset points',va='center',fontsize=10)
a.set_yticks(range(4),[N[k] for k in D]); a.set_ylim(-.6,3.6); a.set_xlim(96.5,99.9); a.grid(axis='y',visible=False); a.set_xlabel('Average driving efficiency (%), simulated'); a.set_title('Effect of the voltage-rise-speed (dv/dt) limit'); a.legend(loc='lower right'); f.tight_layout(); save(f,'10_dvdt_limit.png')

# 11 GPR (checked by simulation) vs simulation-only search, second version
X=pd.read_csv(O+'front_SIM_s1_v2.csv'); G=pd.read_csv(O+'verify_v2.csv'); G=G[G['from'].str.startswith('GPR')&(G.ok==1)]; f,ax=plt.subplots(1,2,figsize=(13,4.9))
for t,e,co,mm,n in [(X,'eff',AQ,'^','Simulation only'),(G,'effSim',BL,'o','GPR, checked by simulation')]: ax[0].scatter(t.cost+t.costMotor,t[e],s=60,c=co,marker=mm,ec='white',label=f'{n} ({len(t)})',zorder=3)
ax[0].set_ylim(95.8,99.9); ax[0].text(1240,99.55,'SiC',color=GY); ax[0].text(880,98.1,'Si IGBT',color=GY); ax[0].set_xlabel('Inverter plus estimated extra motor cost (USD)'); ax[0].set_ylabel('Average driving efficiency (%), simulated'); ax[0].set_title('Best designs found, all simulated'); ax[0].legend(loc='lower right')
h=pd.read_csv(O+'hist_SIM_s1_v2.csv'); ax[1].plot(h.evals,h.hypervolume,'-^',color=AQ,lw=2,ms=6,mec='white',label='Simulation only')
for i in range(1,5): g=pd.read_csv(O+f'hist_GPR_s{i}_v2.csv'); ax[1].plot(g.evals,g.hypervolume,color=BL,lw=2,alpha=.75,label='GPR (4 random starts, AI prediction)' if i==1 else None)
ax[1].set_xscale('log'); ax[1].xaxis.set_major_formatter(FuncFormatter(lambda v,_:f'{v:,.0f}')); ax[1].set_xlabel('Designs evaluated (log scale)'); ax[1].set_ylabel('Overall quality (higher is better)'); ax[1].set_title('AI can afford to try many more designs'); ax[1].legend(loc='lower right'); f.tight_layout(); save(f,'11_ai_vs_simulation_only_v2.png')
