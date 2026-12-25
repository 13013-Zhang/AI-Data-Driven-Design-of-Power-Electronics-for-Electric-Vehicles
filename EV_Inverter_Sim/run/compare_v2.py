"""Second version: GPR designs re-checked by simulation vs simulation-only search. Hypervolume uses the same rule as ev_nsga2 (reference: loss 10%, 7 L, $10000; volume and cost include the motor penalty)."""
import pandas as pd, numpy as np
O='results/opt/'
def hv(P):
    F=np.unique(np.array(P)/[10,7,1e4],axis=0); F=F[(F<1).all(1)]; F=F[F[:,2].argsort(kind='stable')]; z=np.r_[F[:,2],1]; h=0
    for i in range(len(F)):
        A=F[:i+1,:2]; A=A[np.lexsort((A[:,1],A[:,0]))]; y=1; a=0
        for x,v in A:
            if v<y: a+=(1-x)*(y-v); y=v
        h+=a*(z[i+1]-z[i])
    return h
pts=lambda t,e: np.c_[100-t[e],t.volume+t.volMotor,t.cost+t.costMotor]
if __name__=='__main__':
    S=pd.read_csv(O+'front_SIM_s1_v2.csv'); V=pd.read_csv(O+'verify_v2.csv'); G=V[(V['from']!='ANN_s1_Lfix_v2')&(V.ok==1)]
    print('SIM recomputed',hv(pts(S,'eff')),'hist',pd.read_csv(O+'hist_SIM_s1_v2.csv').hypervolume.iloc[-1])
    print('GPR sample resimulated',len(V[V['from']=='GPR_s1_v2_sample']),hv(pts(V[V['from']=='GPR_s1_v2_sample'],'effSim')),'all GPR s1 checked',len(G),hv(pts(G,'effSim')),'same by AI',hv(pts(G,'effAI')))
    for d in ['igbt750','igbt1200','sic750','sic1200','sic1700','igbt1700']:
        s,g=S[S.dev==d],G[G.dev==d]
        for n in sorted(set(s.nCap)|set(g.nCap)):
            f=lambda t,e:[f'{a:.2f}@${b:.0f}' for a,b in sorted(zip(t[t.nCap==n][e],(t.cost+t.costMotor)[t.nCap==n]),key=lambda q:q[1])]
            print(d,n,'SIM',f(s,'eff'),'| GPR',f(g,'effSim'))
