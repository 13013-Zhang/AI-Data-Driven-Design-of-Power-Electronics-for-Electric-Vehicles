# 比较不同 THD 余量。用法：python compare_margin.py   （在本文件夹运行）
import os,sys,re,numpy as np,pandas as pd
here=os.path.dirname(os.path.abspath(__file__)); R=os.path.dirname(here)
# 超体积（综合得分），越大越好；ref 是参考点：损耗 %、体积 L、成本 $
def hv(P,ref=(10,7,1e4)):
    F=np.unique(np.array(P)/ref,axis=0); F=F[(F<1).all(1)]; F=F[F[:,2].argsort(kind='stable')]; z=np.r_[F[:,2],1]; h=0
    for i in range(len(F)):
        A=F[:i+1,:2]; A=A[np.lexsort((A[:,1],A[:,0]))]; y=1; a=0
        for x,v in A:
            if v<y: a+=(1-x)*(y-v); y=v
        h+=a*(z[i+1]-z[i])
    return h
pts=lambda t:np.c_[100-t.effSim,t.volume+t.volMotor,t.cost+t.costMotor]
V0=pd.read_csv(R+'/results/opt/verify_v2.csv'); D=['igbt750','igbt1200','sic750','sic1200']
def get(k,m,s):
    if m==3 and k in('GPR','ANN'): return V0[V0['from']==f'{k}_s{s}_v2_sample']
    f=f'{R}/feedback_experiment/results/opt/verify_{k}_'+('fb' if m==3 else f'm{m}')+f'_s{s}.csv'
    if k.endswith('fb') and m!=3 or m>6: f=f'{here}/results/opt/verify_{k}_m{m}_s{s}.csv'
    return pd.read_csv(f)
rows=[];bad=[]
for k,M in [('GPR',[3,6,9,12]),('GPRfb',[3]),('ANN',[3,6,9,12,15]),('ANNfb',[3,6,9])]:
    for m in M:
        try: T=[get(k,m,s) for s in range(1,5)]
        except FileNotFoundError as e: print('缺',e.filename); continue
        A=pd.concat(T); A['tot']=A.cost+A.costMotor; P=A[A.ok==1]; ig=A.dev.str.startswith('igbt'); g=[t[t.ok==1] for t in T]
        H=[hv(pts(t)) for t in g]; H2=[hv(pts(t),(5,6,2000)) for t in g]; L=[(100-t.effSim[t.cost+t.costMotor<=1200]).min() for t in g]; C=[(t.cost+t.costMotor)[t.dev.str.startswith('igbt')].min() for t in g]
        r=dict(model=k,margin=m,n=len(A),ok=int(A.ok.sum()),okIGBT=f"{int(A.ok[ig].sum())}/{ig.sum()}",by_seed=' '.join(str(int(t.ok.sum())) for t in T),THDmax=A.THDsim.max(),failNotTHD=int(((A.ok==0)&(A.THDsim<=5)).sum()),HV=np.mean(H),HVmin=min(H),HVmax=max(H),HVnear=np.mean(H2),loss1200=np.mean(L),cheapIGBT=np.mean(C))
        for d in D:
            q=P[P.dev==d]; r[d+'_cost']=q.tot.min() if len(q) else np.nan; r[d+'_effAtCheapest']=q.effSim[q.tot.idxmin()] if len(q) and q.index.is_unique else (q.sort_values('tot').effSim.iloc[0] if len(q) else np.nan); r[d+'_bestEff']=q.effSim.max() if len(q) else np.nan; r[d+'_n']=len(q)
        rows.append(r); b=A[A.ok==0].copy(); b['case']=f'{k}_m{m}'; bad.append(b)
X=pd.DataFrame(rows); X.to_csv(here+'/results/margin_summary.csv',index=False); B=pd.concat(bad); B.to_csv(here+'/results/margin_failed.csv',index=False)
pd.set_option('display.width',250,'display.max_columns',50); print(X.iloc[:,:14].round(4).to_string()); print(X[['model','margin']+[c for c in X if c[:4] in('igbt','sic7','sic1')]].round(2).T.to_string())
print(B.groupby(['case','dev','mod','nCap']).size())
print('\n每个种子：$1200 以内最低损耗 %；750 V IGBT 最高效率')
for k,M in [('GPR',[3,6,9,12]),('ANN',[3,6,9,12,15]),('ANNfb',[3,6,9])]:
    for m in M:
        T=[get(k,m,s) for s in range(1,5)]; T=[t[t.ok==1] for t in T]
        print(k,m,[round((100-t.effSim[t.cost+t.costMotor<=1200]).min(),3) for t in T],[round(t.effSim[t.dev=='igbt750'].max(),2) for t in T])
