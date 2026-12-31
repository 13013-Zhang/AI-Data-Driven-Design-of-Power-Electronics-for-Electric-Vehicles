"""汇总：正式结果与正确稳态的对比表 compare.csv，原因图 cause.png，受影响的调制对比图 modulation_compare.png"""
import glob, os, numpy as np, pandas as pd, scipy.io as sio, matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
os.chdir(os.path.dirname(os.path.abspath(__file__))); plt.rcParams.update({'font.sans-serif':['Microsoft YaHei'],'axes.unicode_minus':False,'font.size':9})
M=pd.read_csv('../results/main_all.csv'); L=lambda f,v:sio.loadmat(f,squeeze_me=True,struct_as_record=False)[v]
rows=[]
for f in sorted(glob.glob('data/fix_main_*.mat')):
    r=L(f,'R'); o=M[M.case==int(r.case)].iloc[0]; d={'case':int(r.case),'Vdc':o.Vdc,'dev':o.dev,'speed':int(o.speed),'torque':o.torque}
    for k in ['Te','TeRipple','THDi','I1pk','Irms','Ipk','Ploss','eff','TjT','TjD','IcapRms','dVdc']:
        d[k+'_old']=o[k] if k in o else np.nan; d[k+'_new']=getattr(r,k)
    d['dc_new']=r.dcMax; rows.append(d)
C=pd.DataFrame(rows).dropna(axis=1,how='all'); C['Ploss_change_pct']=100*(C.Ploss_new/C.Ploss_old-1); C['eff_change_pp']=C.eff_new-C.eff_old; C.to_csv('compare.csv',index=False)
print(C.groupby('speed')[['Ploss_change_pct','eff_change_pp']].agg(['min','max']))
for s,g in C.groupby('speed'):
    for k in ['THDi','Ipk','TjT','TeRipple']: print(s,k,'old',g[k+'_old'].round(2).tolist(),'new',g[k+'_new'].round(2).tolist())
f,a=plt.subplots(1,2,figsize=(11,3.8))
for n,l,c in [('exp1_loop1','正式控制器（增益 1）','#c0392b'),('exp2_x0exact','增益 1，初始电流取精确稳态值','#e08e0b'),('exp2_gain0.5','增益 0.5','#7f8c8d'),('exp2_gain0.1','增益 0.1','#2980b9'),('exp1_loop0','角度固定（增益 0）','#27ae60')]:
    S=L(f'data/{n}.mat','S'); k=S.t<=60; a[0].semilogy(S.t[k],np.maximum(S.D[k],.05),'-o',ms=2.5,color=c,label=l)
a[0].axvspan(15,30,color='k',alpha=.08); a[0].text(15.5,.13,'正式结果的统计时段',fontsize=8); a[0].set(xlabel='时间 (ms)',ylabel='直流分量最大值 (A)',title='800 V SiC，4000 rpm：直流分量随时间的变化'); a[0].set_ylim(.1,3000); a[0].legend(fontsize=7.5,loc='upper left'); a[0].grid(alpha=.3)
r=L('data/fix_main_077.mat','R'); o=L('../all_figures/data/main_077.mat','W'); n=round(1/o.f1/o.Ts)
a[1].plot(np.arange(2*n)*o.Ts*1e3,o.y[-2*n:,0],color='#c0392b',label='正式结果，A 相'); a[1].plot(np.arange(2*n)*r.Ts*1e3,r.y[-2*n:,0],color='#27ae60',label='正确稳态，A 相'); a[1].axhline(0,color='k',lw=.5)
a[1].set(xlabel='时间 (ms)',ylabel='电流 (A)',title='同一工况的 A 相电流'); a[1].legend(fontsize=8); a[1].grid(alpha=.3); f.tight_layout(); f.savefig('cause.png',dpi=170)
q=M[(M.load=='PMSM')&(M.speed==4000)&(M.torque==150)]; mods=['SIXSTEP','SPWM','THIPWM','SVPWM','DPWM']; f,a=plt.subplots(1,2,figsize=(11,3.8))
for d,l,c in [('igbt750','400 V IGBT','#e08e0b'),('sic750','400 V SiC','#2980b9'),('igbt1200','800 V IGBT','#c0392b'),('sic1200','800 V SiC','#27ae60')]:
    u=q[q.dev==d].set_index('mod').loc[mods]; g=C[(C.dev==d)&(C.speed==4000)].iloc[0]
    for x,k,z in [(a[0],'Ploss',1e-3),(a[1],'THDi',1)]: x.plot(range(5),u[k]*z,'o',color=c,label=l); x.plot(0.12,g[k+'_new']*z,'D',mfc='none',color=c)
for x,t in zip(a,['逆变器损耗 (kW)','电流 THD (%)']): x.set_xticks(range(5),['六步方波']+mods[1:]); x.set_ylabel(t); x.grid(alpha=.3); x.set_ylim(0)
a[1].axhline(5,color='r',lw=1); a[0].legend(fontsize=8,title='实心：正式结果；空心菱形：正确稳态',title_fontsize=8); f.tight_layout(); f.savefig('modulation_compare.png',dpi=170)
