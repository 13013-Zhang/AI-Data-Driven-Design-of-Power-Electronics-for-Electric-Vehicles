"""First version vs version with gate-resistor limit and motor-inductance penalty. Run from EV_Inverter_Sim: python opt/plot_opt_v2.py"""
import pandas as pd, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
plt.rcParams.update({'font.family':['Segoe UI','DejaVu Sans'],'font.size':11,'axes.edgecolor':'#c2c2c2','axes.labelcolor':'#666666','xtick.color':'#666666','ytick.color':'#191919','text.color':'#191919','axes.spines.top':False,'axes.spines.right':False,'axes.grid':True,'grid.color':'#e7e7e7','axes.axisbelow':True,'axes.titlesize':12,'axes.titleweight':'bold','axes.titlelocation':'left','legend.frameon':False})
O='results/opt/'; BL,OR='#257de0','#f47230'
def first(f,tag,d):
    v=pd.read_csv(O+f); v=v[(v['from']==tag)&(v.dev==d)&(v.ok==1)]; return v.sort_values(['nCap','Lscale']).iloc[0].effSim
D=[('sic1700','1000 V SiC*'),('sic1200','800 V SiC'),('sic750','400 V SiC'),('igbt1200','800 V IGBT'),('igbt750','400 V IGBT')]
f,a=plt.subplots(1,2,figsize=(12.5,4.8)); y=range(len(D))[::-1]
A=[first('verify.csv','GPR_s1',d) for d,_ in D]; B=[pd.read_csv(O+'check_sic1700_strict.csv').eff[0]]+[first('verify_v2.csv','GPR_s1_Lfix_v2',d) for d,_ in D[1:]]
a[0].hlines(y,B,A,color='#c2c2c2',lw=2); a[0].scatter(A,y,s=80,c=OR,ec='white',label='First version',zorder=3); a[0].scatter(B,y,s=80,c=BL,ec='white',label='New version, original motor',zorder=3)
for i,p,q in zip(y,A,B): a[0].annotate(f'{p:.2f}',(p,i),xytext=(9,0),textcoords='offset points',va='center',fontsize=9.5); a[0].annotate(f'{q:.2f}',(q,i),xytext=(-9,0),textcoords='offset points',va='center',ha='right',fontsize=9.5)
a[0].set_yticks(list(y),[n for _,n in D]); a[0].set_xlim(96.2,100.1); a[0].set_ylim(-.6,5.3); a[0].set_xlabel('Average driving efficiency (%), simulated'); a[0].set_title('Efficiency with the fewest capacitors'); a[0].legend(loc='upper left',ncol=2,fontsize=10)
a[0].text(0,-.29,'* 1000 V SiC: gate resistor is outside the AI training range,\n  so this design was set by hand and simulated.',transform=a[0].transAxes,color='#666666',fontsize=9)
S=pd.read_csv(O+'verify_v2.csv'); S=S[(S['from']!='ANN_s1_Lfix_v2')&(S.ok==1)]
for d,n,c,m,k in [('sic1200','800 V SiC',BL,'o',3),('igbt750','400 V IGBT',OR,'s',4)]:
    s=S[(S.dev==d)&(S.nCap==k)].sort_values('costMotor'); a[1].plot(s.costMotor,s.effSim,'-',color=c,lw=2,marker=m,ms=7,mec='white',label=n)
a[1].set_xlabel('Estimated extra motor cost for higher inductance (USD)'); a[1].set_ylabel('Average driving efficiency (%), simulated'); a[1].set_title('What a higher motor inductance buys'); a[1].legend(loc='center right',bbox_to_anchor=(1,.62))
f.tight_layout(); f.savefig(O+'opt_v2_comparison.png',dpi=150,bbox_inches='tight',facecolor='white'); print(A,B)
