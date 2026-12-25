"""Compare Model A losses with published measurements, before and after the low-current SiC switching loss (E0) was added. No MATLAB needed.
Run from anywhere: python compare_literature.py
Writes check_python_vs_simulink.csv, comparison.csv, cycle_breakdown.csv and comparison.png next to this file. Older versions (ripple ignored, before E0) are in before_E0/."""
import os,math,numpy as np,pandas as pd,matplotlib;matplotlib.use('Agg');import matplotlib.pyplot as plt
import quasi_modelA as q
H=os.path.dirname(os.path.abspath(__file__));R=os.path.join(H,'..');SRC=os.path.join(R,'config','ev_devices.m')
# 0. Python re-calculation (current ripple included) against current Simulink Model A results
q.load(SRC,1);z=[]
g=lambda f:pd.read_csv(f).query("model=='A' and mod=='SVPWM' and load=='PMSM' and Vdc>=400 and ok==1 and TjOK==1 and dev!='simos650'")
for src,m in (('main_all',g(f'{R}/results/main_all.csv')),('fsw_all',g(f'{R}/results/fsw_all.csv')),('16 literature points',pd.read_csv(H+'/simulink_16cases.csv').assign(fsw=10e3))):
    for _,x in m.iterrows():
        lit16=src[0]=='1';p=q.pmsm_r(x.dev,x.Vdc,x.torque,x.speed,fsw=x.fsw,tdead=2e-6 if lit16 and x.Vdc==800 else None);sl=x.loss_W if lit16 else x.Ploss
        z.append((src,x.dev,x.Vdc,x.fsw,x.speed,x.torque,sl,p['Ploss'],x.eff,p['eff'],x.Tj if lit16 else x.TjT,p['TjT']))
z=pd.DataFrame(z,columns='source dev Vdc fsw speed torque loss_simulink_W loss_python_W eff_simulink eff_python Tj_simulink Tj_python'.split());z['loss_error_pct']=100*(z.loss_python_W/z.loss_simulink_W-1);z['eff_error']=z.eff_python-z.eff_simulink
z.round(3).to_csv(H+'/check_python_vs_simulink.csv',index=False)
print(z.groupby(['source','dev']).agg(n=('dev','size'),loss_min=('loss_error_pct','min'),loss_max=('loss_error_pct','max'),eff_min=('eff_error','min'),eff_max=('eff_error','max')).round(2).to_string())
rows=[];add=lambda *r:rows.append(r)
# 1. Su et al. 2022, doi 10.3390/en15197025, Fig. 3a and 4a: speed where each measured efficiency contour crosses a torque (read by eye, about +-100 rpm)
C={'igbt750':[(200,96,2150),(200,97,3050),(150,95,1650),(150,96,2100),(150,97,2800),(150,98,4300),(100,96,2000),(100,97,2800),(100,98,4150),(50,97,2900),(50,98,4350)],
   'sic750':[(200,97,1850),(200,98,2450),(150,97,1650),(150,98,2200),(150,99,4500),(100,97,1200),(100,98,2050),(100,99,3750),(50,98,1300),(50,99,2800)]}
M=q.motor(400);par={};bef={}
for e0,S in((0,bef),(1,par)):
    q.load(SRC,e0)
    for d,L in C.items(): S[d]=[(e,q.pmsm_r(d,420,T,n,M)['eff'],T) for T,e,n in L]
for d,L in C.items():
    for (T,e,n),o,p in zip(L,bef[d],par[d]): add('Su 2022',d,f'420 V, 10 kHz, {n} rpm, {T} Nm','efficiency %',e,o[1],p[1],'read from chart')
# 2. Umegami et al. 2023 (ROHM), doi 10.3390/wevj14040112, Fig. 4 printed values, kWh over WLTC low+medium+high+low+medium (22.86 km)
# (seconds, rpm, Nm) operating-point bins from WLTC class 3b (github.com/ankostis/wltp) and the vehicle data in Table 2 of the paper; standstill and gearbox loss left out
N="21,633,50.4;16,592,82.3;21,506,67.1;56,1533,83.3;56,1487,66;134,1459,22;173,1478,6.9;88,2542,38.3;51,2473,52.4;72,2565,21.3;84,2598,6.5;94,1531,52.6;62,1457,37.9;53,539,22.9;90,798,7.6;37,621,38;49,2413,67.3;14,697,97.7;37,3396,51;41,3436,35.9;132,3519,21.8;177,3472,8.1;41,2418,82.6;8,1425,97;2,1332,109.3;10,2393,94.2;21,3252,67.3;39,4322,36.1;69,4413,22.1;98,4399,7.4;3,4142,66.2;18,3348,81.7;9,4272,47.4;8,5123,36.6;42,5498,23.2;61,5326,8.3;4,2523,107;2,780,108.1;59,6382,20.3;15,6291,9.8"
B="9,259,83.9;15,509,110.5;12,667,94.4;36,1501,112.7;34,1600,124.9;70,1502,81.6;79,1446,37.3;106,1434,22.4;59,2513,52.3;54,2455,66.2;38,2508,37.5;65,2625,22.6;71,2535,6.4;132,1457,7.4;42,558,37.3;64,830,7.4;50,664,21.3;61,1474,67.4;34,1455,96.5;37,2480,81.5;25,585,53.4;26,619,67;11,591,127.3;9,799,143.3;36,1433,53;39,2384,97;27,3444,67;31,3465,51.8;79,3458,36.8;114,3470,22.3;138,3441,8.4;12,3294,80.6;4,1448,142.3;2,1294,153.6;21,2439,112.1;5,2561,140.4;21,2514,123.6;15,3295,97.1;40,4497,38.3;67,4299,21.6;79,4470,8;8,4239,62.3;12,3349,113.1;16,4379,51.8;37,5452,23.6;39,5369,5.6;2,2262,151.9;1,954,154.7;2,3262,123;1,4269,82.9;15,5355,33.2;50,6246,21.3;2,6047,30.5;11,6189,9.9;2,5129,52.6"
lit={'Nissan Leaf':[.287,.138,.219,.115],'BMW i4':[.341,.154,.238,.129]};mod={};old={};STOP=432;bd=[]
for nm,S in(('Nissan Leaf',N),('BMW i4',B)):
    P=[tuple(map(float,x.split(','))) for x in S.split(';')];cyc=lambda d,kI=1:sum(t*q.pmsm_r(d,800,T,n,tdead=2e-6,kI=kI)['Ploss'] for t,n,T in P)/3.6e6
    q.load(SRC,0);old[nm]=[cyc(d) for d in('igbt1200','sic1200')];q.load(SRC,1);mod[nm]=[cyc(d) for d in('igbt1200','sic1200')]
    # possible explanations for the rest: gates kept switching at standstill (432 s, one hard transition per period), 30 % more motor current
    st=[0,3*10e3*q.E0NEW['sic1200']*(800/600)**1.35*STOP/3.6e6];hi=[cyc(d,1.3) for d in('igbt1200','sic1200')]
    for k,(d,m) in enumerate((('igbt1200',lit[nm][0]),('sic1200',lit[nm][3]))): bd.append((nm,d,m,old[nm][k],mod[nm][k],mod[nm][k]+st[k],hi[k]+st[k]))
    add('Umegami 2023','igbt1200',f'800 V, 10 kHz, drive cycle, {nm}','inverter loss kWh',lit[nm][0],old[nm][0],mod[nm][0],'printed on chart')
    for k,gn in((1,'2G'),(2,'3G'),(3,'4G')): add('Umegami 2023','sic1200',f'800 V, 10 kHz, drive cycle, {nm}, ROHM SiC {gn}','inverter loss kWh',lit[nm][k],old[nm][1],mod[nm][1],'printed on chart')
bd=pd.DataFrame(bd,columns='vehicle device measured_kWh before_E0 after_E0 plus_standstill_switching plus_30pct_current'.split());bd['share_of_measured_before']=bd.before_E0/bd.measured_kWh;bd['share_of_measured_after']=bd.after_E0/bd.measured_kWh;bd['gap_closed']=(bd.after_E0-bd.before_E0)/(bd.measured_kWh-bd.before_E0)
bd.round(4).to_csv(H+'/cycle_breakdown.csv',index=False);print(bd.round(3).to_string())
# 3. Yildirim et al. 2022, doi 10.3390/electronics11091438, Fig. 17 (read by eye, about +-0.03): 750 V, 480 V line-line, pf 0.81, CAS300M17BM2
Y=[(31,99.37),(63,99.29),(94,99.21),(125,99.10),(150,99.00),(165,98.85),(185,98.62)];ym=[];yo=[]          # motor inductance not given, so ripple is ignored for items 3 and 4
yf=lambda k:q.loss('sic1200',750,k*1e3/(3**.5*480)*2**.5,480/3**.5*2**.5,math.acos(.81))['eff']
q.load(SRC,0);yo=[yf(k) for k,_ in Y];q.load(SRC,1);ym=[yf(k) for k,_ in Y]
for (k,e),o_,v in zip(Y,yo,ym): add('Yildirim 2022','sic1200',f'750 V, 10 kHz, {k} kVA','efficiency %',e,o_,v,'read from chart')
# 4. Ricardo 2024, doi 10.2172/2368796, Fig. 11 power-analyser screen: 598 V, 213.64 kW, 422 A rms; switching frequency not stated for this test
I=421.9*2**.5;V=300;ph=math.acos(213640/(1.5*V*I))
for f in(10e3,20e3):
    e=[(q.load(SRC,k),q.loss('sic1200',598,I,V,ph,fsw=f)['eff'])[1] for k in(0,1)];add('Ricardo 2024','sic1200',f'598 V, 213.6 kW, 422 A rms, {f/1e3:g} kHz assumed','efficiency %',98.564,*e,'printed in report')
o=pd.DataFrame(rows,columns='source model_device condition quantity published model_before_E0 model_now how_read'.split());o['difference_before']=o.model_before_E0-o.published;o['difference_now']=o.model_now-o.published;o.round(3).to_csv(H+'/comparison.csv',index=False,encoding='utf-8-sig')
for (s,d),x in o.groupby(['source','model_device']): print(s,d,*['%s: mean %+.3f, range %+.3f to %+.3f |'%(k,x[c].mean(),x[c].min(),x[c].max()) for k,c in(('before','difference_before'),('now','difference_now'))])
# figure
plt.rcParams.update({'font.family':['Segoe UI','DejaVu Sans'],'font.size':10.5,'axes.edgecolor':'#c2c2c2','axes.labelcolor':'#666666','text.color':'#191919','axes.spines.top':False,'axes.spines.right':False,'axes.grid':True,'grid.color':'#e7e7e7','axes.axisbelow':True,'axes.titlesize':11.5,'axes.titleweight':'bold','axes.titlelocation':'left','legend.frameon':False})
BL,OR,GY='#257de0','#f47230','#666666';f,x=plt.subplots(1,3,figsize=(15,4.8),layout='constrained')
x[0].plot([94.5,99.6],[94.5,99.6],color='#999999',lw=1);x[0].fill_between([94.5,99.6],[94,99.1],[95,100.1],color='#eeeeee',zorder=0)
for d,c,k,l in(('igbt750',OR,'s','Si IGBT'),('sic750',BL,'o','SiC')): x[0].plot([p[0] for p in par[d]],[p[1] for p in par[d]],k,color=c,mec='white',ms=9,label=l)
x[0].set(xlim=(94.5,99.6),ylim=(94.5,99.6),xlabel='Measured efficiency (%)',ylabel='Model efficiency (%)',title='420 V motor drive: close match');x[0].text(97.2,95.0,'Grey band: ±0.5 points',color=GY,fontsize=9.5);x[0].legend(loc='upper left')
pos=0;tk=[];tl=[]
for nm in lit:
    for j,(n,L,o_,v) in enumerate((('Si IGBT',lit[nm][0],old[nm][0],mod[nm][0]),('SiC (best)',lit[nm][3],old[nm][1],mod[nm][1]))):
        bars=[(-.19,L,'#8a8a8a',.34),(.19,v,OR,.34)] if j==0 else [(-.29,L,'#8a8a8a',.27),(0,o_,'#a9cdf5',.27),(.29,v,BL,.27)]
        for w,h,c,wd in bars: x[1].bar(pos+w,h,wd,color=c);x[1].text(pos+w,h+.005,f'{h:.3f}',ha='center',fontsize=8.5)
        tk.append(pos);tl.append(n+'\n'+nm);pos+=1
    pos+=.3
x[1].set_xticks(tk,tl);x[1].grid(axis='x',visible=False);x[1].set(ylabel='Inverter loss over drive cycle (kWh)',title='800 V drive cycle: SiC gap smaller, still there',ylim=(0,.42))
from matplotlib.patches import Patch
x[1].legend(handles=[Patch(color='#8a8a8a',label='Measured'),Patch(color=OR,label='Model, Si IGBT'),Patch(color='#a9cdf5',label='Model, SiC, before change'),Patch(color=BL,label='Model, SiC, now')],loc='upper center',fontsize=9,ncols=2,columnspacing=.9,handlelength=1.2)
x[2].plot(*zip(*Y),'o-',color='#8a8a8a',lw=2,ms=7,mec='white',label='Measured (300 A module)');x[2].plot([s for s,_ in Y],ym,'o-',color=BL,lw=2,ms=7,mec='white',label='Model (different 400 A module)');x[2].set(ylim=(98,100),xlabel='Output (kVA)',ylabel='Efficiency (%)',title='750 V SiC: gap grows with load');x[2].legend(loc='lower left')
f.savefig(H+'/comparison.png',dpi=160,facecolor='white')
