"""Why did the 800 V drive-cycle loss look too low? No MATLAB needed; the project model itself is not changed.
1) Model A loss method against Allca-Pekarovic et al. 2024 (doi 10.1109/TTE.2023.3300669), 700 V, 12 kHz.
2) Effect of a non-zero switching energy at 0 A (Model A sets it to 0) on the ROHM drive cycle and on the project's own points.
Writes check_700V.csv, zero_current_effect.csv and check_700V.png next to this file."""
import os,re,math,copy,numpy as np,pandas as pd,matplotlib;matplotlib.use('Agg');import matplotlib.pyplot as plt
import quasi_modelA as q
H=os.path.dirname(os.path.abspath(__file__));q.load(os.path.join(H,'..','config','ev_devices.m'));A=np.array;D=q.DEV
# Energy at 0 A. SiC: Qoss*V = 2*Coss*V^2 at Vref with the Coss table value (assumes Coss ~ V^-0.5; CAB500M17HM3 gives Coss at 1200 V, scaled to 900 V).
# This is the energy of one hard transition per switching period; x2 = both transitions hard. The term does not scale with gate resistance or temperature.
# IGBT: straight line through the first two datasheet curve points back to 0 A (extrapolation only).
E0=dict(sic750=2*1.71e-9*470**2,sic1200=2*1.86e-9*600**2,sic1700=2*1.5e-9*(1200/900)**.5*900**2)
def line(d,k): x,y=D[d]['Ig'],D[d][k];return max(0,y[1]-x[1]*(y[2]-y[1])/(x[2]-x[1]))
def variant(d,m):
    # only the part below the first datasheet current is raised; the curve above it stays exactly as in the model
    z=copy.deepcopy(D[d]);on,of=line(d,'sOn'),line(d,'sOff')
    if d in E0: z['E0']=m*E0[d];z['I1']=z['Ig'][1];D[f'{d}+{m}']=z;return z['E0']*1e3
    i1=z['Ig'][1];x=np.r_[np.linspace(0,i1,11),np.linspace(i1,z['Ig'][-1],60)[1:]]
    for k,e in(('sOn',on),('sOff',of)): z[k]=q.PchipInterpolator(D[d]['Ig'],D[d][k])(x)+m*e*np.maximum(0,1-x/i1)
    z['Ig']=x;D[f'{d}+{m}']=z
    return z['sOn'][0]*z['Eon'][-1]*1e3+z['sOff'][0]*z['Eoff'][-1]*1e3
devs=['igbt750','sic750','igbt1200','sic1200','igbt1700','sic1700']
for d in devs: print(d,'zero-current energy at Vref: x1 %.2f mJ, x2 %.2f mJ'%(variant(d,1),variant(d,2)))
# paper's own modules, Table I. Curve shapes, 25 C values, gate and dead-time values are read by eye or assumed
D['cree']=dict(np=1,kv=1.35,kvrec=.6,kErecI=.6,type='MOSFET',Tj=A([25,175]),Rds=A([4.0,8.3])*1e-3,Vsd0=A([.9,.79]),Vsd=A([.9+300*.003,.79+300*.0045]),Iref=300,Vref=600,
 Eon=A([5.6,5.6])*1e-3,Eoff=A([3.7,3.7])*1e-3,Erec=A([2.8,2.8])*1e-3,Ig=A([0,50,100,200,300,450]),sOn=A([1.2,1.9,2.6,4.05,5.6,8.0])/5.6,sOff=A([.8,1.0,1.35,2.3,3.7,6.4])/3.7,RgOn=2,RgOff=2,RgInt=3,kRgOn=1,kRgOff=1,RthT=.1,RthD=.11,Tf=33,tdead=.5e-6)
z=copy.deepcopy(D['cree']);z['sOn'][0]=z['sOff'][0]=0;D['cree0']=z;g=1-.003*125;h=1-.006*125
D['semix']=dict(np=1,kv=1.35,kvrec=.6,kErecI=.6,type='IGBT',Tj=A([25,150]),I2=[0,600],V2=A([[.9,.9+600*1.5e-3],[.77,.77+600*2.1e-3]]),Vd2=A([[1.3,1.3+600*1.3e-3],[1.08,1.08+600*1.67e-3]]),Iref=600,Vref=600,Eon=A([g,1])*.0745,Eoff=A([g,1])*.0745,Erec=A([h,1])*.040,Ig=A([0,300,600]),sOn=A([0,.5,1]),sOff=A([0,.5,1]),RgOn=1,RgOff=1,RgInt=1,kRgOn=1,kRgOff=1,RthT=.072,RthD=.104,Tf=35,tdead=2e-6)
lit={'IGBT':[(19,255),(48,570),(96,1100),(145,1670),(194,2330),(242,3050),(290,3920)],'SiC':[(4,95),(13,85),(40,97),(50,112),(80,183),(100,262),(123,370),(149,530),(175,710),(197,880)]}
use={'IGBT':('semix','semix','igbt1200','igbt1200+1'),'SiC':('cree','cree0','sic1200','sic1200+1')};rows=[]
for k in lit:
    for I,m in lit[k]: rows.append([k,I,m]+[q.loss(d,700,I*2**.5,100,math.acos(.85),fsw=12e3,Tf=34)['Ploss'] for d in use[k]])
t=pd.DataFrame(rows,columns='inverter Irms_A measured_W paper_module_W paper_module_zero_at_0A_W project_module_now_W project_module_with_zero_current_W'.split()).round(0);t.to_csv(H+'/check_700V.csv',index=False);print(t.to_string())
# drive cycle bins (seconds, rpm, Nm) come from compare_literature.py
src=open(H+'/compare_literature.py',encoding='utf8').read();bins={n:[tuple(map(float,x.split(','))) for x in re.search(rf'^{v}="([^"]+)"',src,re.M).group(1).split(';')] for n,v in(('Nissan Leaf','N'),('BMW i4','B'))}
mea={'Nissan Leaf':(.287,.115),'BMW i4':(.341,.129)};STOP=432;out=[]
def cyc(dev,P,ki):
    M=q.motor(800);e=0
    for s,n,T in P:
        td=2e-6;o=q.op_point(M,800,T,n,.58*.05*T*n*2*math.pi/60/800+4/math.pi*td*10e3*800);e+=s*q.loss(dev,800,o[0]*ki,o[1]/ki,o[2],tdead=td)['Ploss']
    return e/3.6e6
for n,P in bins.items():
    for j,d in enumerate(('igbt1200','sic1200')):
        for m in(0,1,2):
            dv=d+(f'+{m}' if m else '');st=q.loss(dv,800,1e-6,1,0,tdead=2e-6)['Ploss']
            for ki in(1,1.3): r=cyc(dv,P,ki);out.append(['ROHM cycle '+n,d,f'x{m}',f'current x{ki}',mea[n][j],r,r+st*STOP/3.6e6,st])
o=pd.DataFrame(out,columns='case device zero_current_energy setting measured_kWh model_driving_kWh model_with_standstill_kWh standstill_W'.split()).round(4);print(o.to_string())
# project points
V=dict(igbt750=400,sic750=400,igbt1200=800,sic1200=800,igbt1700=1000,sic1700=1000);w=[(1500,60,.2),(4000,60,.4),(8000,60,.4)];pr=[]
for d in devs:
    for f in(10e3,20e3):
        for m in(0,1,2):
            dv=d+(f'+{m}' if m else '');e={(n,T):q.pmsm(dv,V[d],T,n,fsw=f) for n,T in((4000,150),(10000,100),(4000,20),(1500,60),(4000,60),(8000,60),(4000,320))}
            Po=[a*n*T for n,T,a in w];Pi=[a*n*T/(e[n,T]['eff']/100) for n,T,a in w]
            pr.append([d,f/1e3,f'x{m}',e[4000,150]['eff'],e[10000,100]['eff'],e[4000,20]['eff'],100*sum(Po)/sum(Pi),e[4000,320]['TjT']])
p=pd.DataFrame(pr,columns='device fsw_kHz zero_current_energy eff_4000rpm_150Nm eff_10000rpm_100Nm eff_4000rpm_20Nm eff_optimisation_average Tj_4000rpm_320Nm'.split()).round(3);print(p.to_string())
pd.concat([o,p]).to_csv(H+'/zero_current_effect.csv',index=False)

# figure
plt.rcParams.update({'font.family':['Segoe UI','DejaVu Sans'],'font.size':10.5,'axes.edgecolor':'#c2c2c2','axes.labelcolor':'#666666','text.color':'#191919','axes.spines.top':False,'axes.spines.right':False,'axes.grid':True,'grid.color':'#e7e7e7','axes.axisbelow':True,'axes.titlesize':11.5,'axes.titleweight':'bold','axes.titlelocation':'left','legend.frameon':False})
BL,OR,GY='#257de0','#f47230','#8a8a8a';f,ax=plt.subplots(1,3,figsize=(15,4.8),layout='constrained')
for a,k,c,ti in((ax[0],'IGBT',OR,'IGBT, 700 V: method matches'),(ax[1],'SiC',BL,'SiC, 700 V: only light load is too low')):
    u=t[t.inverter==k];a.plot(u.Irms_A,u.measured_W,'o',color=GY,ms=9,mec='white',label='Measured',zorder=3)
    a.plot(u.Irms_A,u.paper_module_zero_at_0A_W,'-',color=c,lw=2,label="Our method, paper's module")
    a.plot(u.Irms_A,u.project_module_now_W,'--',color=c,lw=2,label='Our module (different part)')
    if k=='SiC': a.plot(u.Irms_A,u.project_module_with_zero_current_W,':',color='#191919',lw=2,label='Our module, zero-current loss added')
    a.set(xlabel='Phase current (A rms)',ylabel='Inverter loss (W)',title=ti,ylim=(0,None),xlim=(0,None));a.legend(loc='upper left',fontsize=9.5)
s2=o[(o.device=='sic1200')];lab=['Measured','Model now','+ zero-current\nloss, driving','+ standstill\n(gates on)','+ 30% more\ncurrent'];w=.38
for j,(n,co) in enumerate((('Nissan Leaf','#8bbcf0'),('BMW i4',BL))):
    v=s2[s2.case=='ROHM cycle '+n].set_index(['zero_current_energy','setting']);y=[mea[n][1],v.loc[('x0','current x1'),'model_driving_kWh'],v.loc[('x1','current x1'),'model_driving_kWh'],v.loc[('x1','current x1'),'model_with_standstill_kWh'],v.loc[('x1','current x1.3'),'model_with_standstill_kWh']]
    ax[2].bar(np.arange(5)+(j-.5)*(w+.02),y,w,color=co,label=n)
    for i,e in enumerate(y): ax[2].text(i+(j-.5)*(w+.02),e+.002,f'{e:.3f}',ha='center',fontsize=8.5)
ax[2].set_xticks(range(5),lab,fontsize=9);ax[2].grid(axis='x',visible=False);ax[2].set(ylabel='SiC loss over drive cycle (kWh)',title='800 V SiC cycle: what could close the gap',ylim=(0,.17));ax[2].legend(loc='upper left',ncols=2)
f.savefig(H+'/check_700V.png',dpi=160,facecolor='white')
