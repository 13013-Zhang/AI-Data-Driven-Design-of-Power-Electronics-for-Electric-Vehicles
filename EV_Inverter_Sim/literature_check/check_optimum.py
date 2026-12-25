"""Would a non-zero switching energy at 0 A change the optimisation result? Re-scores the designs already found; nothing is re-optimised or simulated.
Added loss is taken from the Python Model A with SVPWM; DPWM designs get the same added loss (slightly pessimistic for SiC)."""
import os,sys,io,contextlib,numpy as np,pandas as pd
with contextlib.redirect_stdout(io.StringIO()): import check_700V_and_zero_current as c
q=c.q;R=c.H+'/../backup_before_E0/results/opt/';pts=[(1500,60,.2),(4000,60,.4),(8000,60,.4)];V=c.V
def rescore(f,m):
    t=pd.read_csv(R+f);e=[]
    for _,x in t.iterrows():
        M=q.motor(V[x.dev]);M['Ld']*=x.Lscale;M['Lq']*=x.Lscale;d=q.DEV[x.dev];k=dict(fsw=x.fsw,RgOn=d['RgOn']*x.RgOnX,RgOff=d['RgOff']*x.RgOffX)
        po=add=0
        for n,T,w in pts:
            a=q.pmsm(x.dev,V[x.dev],T,n,M,**k);b=q.pmsm(f'{x.dev}+{m}',V[x.dev],T,n,M,**k)
            po+=w*n*T*np.pi/30;add+=w*(b['Ploss']-a['Ploss'])
        e.append(100*po/(po/(x.eff/100)+add))
    return t,np.array(e)
def front(F): return np.array([not((F<=f).all(1)&(F<f).any(1)).any() for f in F])
for f in ('front_GPR_s1_v2.csv','front_GPR_s1_Lfix_v2.csv','front_SIM_s1_v2.csv'):
    for m in(1,2):
        t,e=rescore(f,m);x=t.assign(new=e,drop=t.eff-e);F=np.c_[100-e,t.volume+t.volMotor,t.cost+t.costMotor]
        print(f,f'x{m}',len(t),'designs, still non-dominated',front(F).sum());print(x.groupby('dev').agg(n=('eff','size'),best_now=('eff','max'),best_new=('new','max'),drop_min=('drop','min'),drop_max=('drop','max')).round(3).to_string())
