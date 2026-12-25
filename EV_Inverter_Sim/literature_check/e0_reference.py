"""Reference values for checking the zero-current switching-loss change in MATLAB. Writes e0_reference.csv."""
import io,contextlib,numpy as np,pandas as pd
with contextlib.redirect_stdout(io.StringIO()): import check_700V_and_zero_current as c
q=c.q;rows=[]
for d in('sic750','sic1200','sic1700'):
    D=q.DEV[d];g=np.linspace(0,D['Ig'][-1],25);b=np.interp(100,D['Tj'],D['Eon'])*q.PchipInterpolator(D['Ig'],D['sOn'])(g);n=b+c.E0[d]*np.maximum(0,1-g/D['Ig'][1])
    print(d,'E0 %.4f mJ'%(c.E0[d]*1e3),'I1',D['Ig'][1],'P.Ig(1:3)',g[:3].round(2),'P.Eon now mJ',(b[:3]*1e3).round(4),'new',(n[:3]*1e3).round(4))
    for sp,T in((4000,150),(10000,100),(4000,20),(1500,60),(4000,60),(8000,60)):
        a=q.pmsm(d,c.V[d],T,sp);e=q.pmsm(d+'+1',c.V[d],T,sp);rows.append([d,c.V[d],sp,T,a['Pon'],e['Pon'],e['Pon']-a['Pon'],a['Ploss'],e['Ploss'],a['eff'],e['eff'],e['TjT']-a['TjT']])
t=pd.DataFrame(rows,columns='device Vdc speed torque Pon_now_W Pon_new_W added_W loss_now_W loss_new_W eff_now eff_new dTj_K'.split()).round(3);t.to_csv(c.H+'/e0_reference.csv',index=False);print(t.to_string())
