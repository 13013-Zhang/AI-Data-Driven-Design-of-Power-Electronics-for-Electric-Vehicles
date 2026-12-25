"""Figures comparing AI-based and simulation-only NSGA-II. Run from EV_Inverter_Sim: python opt/plot_opt.py"""
import pandas as pd, numpy as np, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
plt.rcParams.update({'font.family':['Segoe UI','DejaVu Sans'],'font.size':11,'axes.edgecolor':'#c2c2c2','axes.labelcolor':'#666666','xtick.color':'#666666','ytick.color':'#666666','text.color':'#191919','axes.spines.top':False,'axes.spines.right':False,'axes.grid':True,'grid.color':'#e7e7e7','axes.axisbelow':True,'axes.titlesize':12,'axes.titleweight':'bold','axes.titlelocation':'left','figure.dpi':150,'legend.frameon':False})
O='results/opt/'; BL,OR,AQ='#257de0','#f47230','#00b894'
def hv(F):
    F=np.asarray(F)/[10,7,1e4]; F=F[(F<1).all(1)]; F=F[F[:,2].argsort()]; z=np.r_[F[:,2],1]; h=0
    for i in range(len(F)):
        A=F[:i+1,:2]; A=A[np.lexsort((A[:,1],A[:,0]))]; y=1; a=0
        for p,q in A:
            if q<y: a+=(1-p)*(y-q); y=q
        h+=a*(z[i+1]-z[i])
    return h
V=pd.read_csv(O+'verify.csv'); V=V[V.ok==1]; S=pd.read_csv(O+'front_SIM_s1.csv'); H=pd.read_csv(O+'hist_SIM_s1.csv')
sets={'ANN (checked)':(V[V['from']=='ANN_s1'].rename(columns={'effSim':'eff'}),OR,'s'),'GPR (checked)':(V[V['from']=='GPR_s1'].rename(columns={'effSim':'eff'}),BL,'o'),'Simulation only':(S,AQ,'^')}
f,a=plt.subplots(1,2,figsize=(12.5,4.8))
for n,(T,c,m) in sets.items():
    h=hv(np.c_[100-T.eff,T.volume,T.cost]); print(n,len(T),round(h,4))
    U=T[T.cost<3000]; a[0].scatter(U.cost,U.eff,s={'s':150,'o':50,'^':75}[m],c=c,marker=m,ec='white',lw=1.2,label=n,zorder=3)
    if n!='Simulation only': a[1].axhline(h,color=c,lw=2,ls='--',label=n)
a[0].set_xlabel('Cost (USD); 1000 V SiC (about $9,700) not shown'); a[0].set_ylabel('Average driving efficiency (%), simulated'); a[0].set_title('Best 400 V and 800 V designs, all simulated'); a[0].legend(loc='center left'); a[0].annotate('SiC',(1150,99.62),color='#666666'); a[0].annotate('IGBT',(900,98.12),color='#666666'); a[0].set_ylim(97.1,99.8)
a[1].plot(H.seconds/60,H.hypervolume,'-o',color=AQ,ms=6,mec='white',lw=2,label='Simulation only'); a[1].set_xlabel('Simulation-only run time (min)'); a[1].set_ylabel('Overall quality (hypervolume, higher is better)'); a[1].set_title('Quality reached over time'); a[1].legend(loc='lower right'); a[1].text(0,-.24,'ANN and GPR lines are final results; their own preparation and search time is not shown.',transform=a[1].transAxes,color='#666666',fontsize=9)
f.tight_layout(); f.savefig(O+'opt_comparison.png',bbox_inches='tight',facecolor='white'); print(H.tail(3)); print(S.to_string())
