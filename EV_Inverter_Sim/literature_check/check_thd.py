"""Switching-ripple current THD of a two-level SVPWM inverter with an R-L-back-EMF motor, compared with small-motor measurements. No MATLAB.
Ideal switches, constant inductance, no dead time, no sensor error: this isolates the switching ripple, which is almost all of the THD in Model A."""
import numpy as np,csv,os
def thd(Vdc,L,fsw,f1,I1,V1,phi):
    """V1: phase voltage peak, phi: voltage leads current (rad). Current THD (%) from the voltage error integral over 1 fundamental period."""
    n=max(1,round(fsw/f1));f=n*f1;N=n*400;t=np.arange(N)/N/f1;th=2*np.pi*f1*t
    u=np.array([V1*np.cos(th+k) for k in(0,-2*np.pi/3,2*np.pi/3)]);u=u-(u.max(0)+u.min(0))/2
    c=np.floor(t*f+1e-9)/f;s=np.array([V1*np.cos(2*np.pi*f1*(c+.5/f)+k) for k in(0,-2*np.pi/3,2*np.pi/3)]);s=s-(s.max(0)+s.min(0))/2
    x=(t-c)*f;tri=1-4*np.abs(x-.5)          # -1..1, sampled once per switching period
    g=(s/(Vdc/2)>-tri).astype(float)*Vdc-Vdc/2;v=g[0]-g.mean(0)
    H=np.fft.rfft(v)/N*2;h=np.arange(len(H));H[0]=0;Ih=np.abs(H[1:])/(2*np.pi*f1*h[1:]*L);return 100*np.sqrt((Ih[1:]**2).sum())/I1
if __name__=='__main__':
    rows=[]
    # project motor, 400 V, 10 kHz, 4000 rpm/150 Nm: Model A in Simulink reports about 2.8 %
    import quasi_modelA as q
    q.load(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','config','ev_devices.m'))
    for V,sp,T in((400,4000,150),(800,4000,150),(800,10000,100)):
        M=q.motor(V);I,U,ph=q.op_point(M,V,T,sp,5);L=2/(1/M['Ld']+1/M['Lq']);r=[thd(V,x,10e3,sp/60*4,I,U,ph) for x in(M['Ld'],L,M['Lq'])]
        rows.append([f'project motor {V} V {sp} rpm {T} Nm',10,'',*np.round(r,2)])
    # Applied Sciences 16(13) 6698, Tables 1 and 2 (measured), 1000 rpm, 58 V, 15.394 uH, 0.195 ohm, 20 poles.
    # Flux linkage is not given; derived from rated torque 2.22 Nm at 16 A peak. Bracket: phase voltage 20 % lower / nominal / 20 % higher
    we=1000/60*2*np.pi*10;lam=2.22/(1.5*10*16)
    for f,m,I in((25,13.99,14.68),(50,10.83,16.03),(99,7.26,16.04)):
        vq=we*lam+.195*I;vd=we*15.394e-6*I;V=np.hypot(vq,vd);ph=np.arctan2(vd,vq);rows.append(['slotless PMSM 58 V 1000 rpm',f,m]+[round(thd(58,15.394e-6,f*1e3,we/2/np.pi,I,V*k,ph),2) for k in(.8,1,1.2)])
    # Electronics 15(22) 5383, Table and Fig. 17 caption (measured), 310 V, 3.325 mH, 0.92 ohm, 0.342 Wb, 4 pole pairs, 800 rpm, 4.0 A fundamental
    we=800/60*2*np.pi*4;vq=we*.342+.92*4;vd=we*3.325e-3*4;V=np.hypot(vq,vd);ph=np.arctan2(vd,vq)
    rows.append(['servo PMSM 310 V 800 rpm 4 A',10,'2.27-2.79']+[round(thd(310,3.325e-3,10e3,we/2/np.pi,4,V*k,ph),2) for k in(.8,1,1.2)])
    for r in rows: print(*r,sep=' | ')
    # calc_1..3: project motor = Ld / mean / Lq; small motors = phase voltage x0.8 / x1 / x1.2
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'check_thd.csv'),'w',newline='',encoding='utf-8-sig') as f: w=csv.writer(f);w.writerow('case fsw_kHz measured_THD_pct calc_1 calc_2 calc_3'.split());w.writerows(rows)
