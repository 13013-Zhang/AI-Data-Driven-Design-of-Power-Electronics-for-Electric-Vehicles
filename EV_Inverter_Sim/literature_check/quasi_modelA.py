"""Quasi-steady re-calculation of Model A losses (same device tables and formulas, no Simulink, current ripple ignored)."""
import re, math, numpy as np
from scipy.interpolate import PchipInterpolator
SRC=None
def load(path):
    global DEV; DEV={}
    txt=open(path,encoding='utf8').read()
    for m in re.finditer(r"case '(\w+)'\n(.*?)(?=\ncase '|\notherwise)",txt,re.S):
        d=dict(np=1,kv=1.35,kvrec=.6,kErecI=.6)
        for line in m.group(2).split('\n'):
            line=line.split('%')[0]
            for k,v in re.findall(r"D\.(\w+)=((?:\[[^\]]*\]|'[^']*'|[^;'\[]+)(?:[*/+][^;]*)?);",line):
                try:
                    if v[0]=="'": d[k]=v.strip("'"); continue
                    w=re.sub(r'\[([^\]]*)\]',lambda q:'np.array(['+(','.join('['+','.join(r.split())+']' for r in q.group(1).split(';')) if ';' in q.group(1) else ','.join(q.group(1).split()))+'])',v)
                    d[k]=eval(w.replace('^','**'),{'np':np})
                except Exception as e: d.setdefault('_bad',[]).append((k,v))
        DEV[m.group(1)]=d
def motor(Vdc,Pr=150e3):
    kv=Vdc/400;kp=Pr/150e3
    return dict(p=4,lam=.075*kv,Ld=.11e-3*kv**2/kp,Lq=.26e-3*kv**2/kp,Rs=8e-3*kv**2/kp,Imax=620*kp/kv)
def op_point(M,Vdc,T,n,Vloss):
    we=n*2*math.pi/60*M['p'];id=np.linspace(-M['Imax'],0,20001)
    iq=T/(1.5*M['p']*(M['lam']+(M['Ld']-M['Lq'])*id));I=np.hypot(id,iq)
    vd=M['Rs']*id-we*M['Lq']*iq;vq=M['Rs']*iq+we*(M['Ld']*id+M['lam']);v=np.hypot(vd,vq)
    ok=(v<=Vdc/math.sqrt(3)*.95-Vloss)&(I<=M['Imax'])
    if not ok.any(): return None
    k=np.flatnonzero(ok)[np.argmin(I[ok])]
    return I[k],v[k],math.atan2(vq[k],vd[k])-math.atan2(iq[k],id[k])
def loss(dev,Vdc,I,V,phi,fsw=10e3,Tf=None,RgOn=None,RgOff=None,tdead=None,Tj=None):
    """I, V: phase peak values. Returns dict of losses (W, six switches) with iterated junction temperature."""
    D=DEV[dev];mos=D['type']=='MOSFET';Tf=D['Tf'] if Tf is None else Tf;fix=Tj is not None
    td=D['tdead'] if tdead is None else tdead;rgn=D['RgOn'] if RgOn is None else RgOn;rgf=D['RgOff'] if RgOff is None else RgOff
    th=(np.arange(720)+.5)*2*np.pi/720
    u=np.array([V*np.cos(th+k) for k in(0,-2*np.pi/3,2*np.pi/3)]);u=u-(u.max(0)+u.min(0))/2
    d=np.clip(.5+u[0]/Vdc,0,1);i=I*np.cos(th-phi);a=np.abs(i);f=np.where(i>0,d,1-d)
    tj=[Tf+35.]*2 if not fix else [Tj]*2
    gn=1-D['kRgOn']+D['kRgOn']*(rgn+D['RgInt'])/(D['RgOn']+D['RgInt']);gf=1-D['kRgOff']+D['kRgOff']*(rgf+D['RgInt'])/(D['RgOff']+D['RgInt'])
    ks=(Vdc/D['Vref'])**D['kv'];kr=(Vdc/D['Vref'])**D['kvrec']
    for _ in range(30):
        ti=lambda y,T:np.interp(T,D['Tj'],y)
        if mos:
            r=ti(D['Rds'],tj[0]);v0=0;d0=ti(D['Vsd0'],tj[1]);rd=(ti(D['Vsd'],tj[1])-d0)/D['Iref']
        else:
            s=(D['V2'][:,1]-D['V2'][:,0])/(D['I2'][1]-D['I2'][0]);v0=ti(D['V2'][:,0]-s*D['I2'][0],tj[0]);r=ti(s,tj[0])
            s=(D['Vd2'][:,1]-D['Vd2'][:,0])/(D['I2'][1]-D['I2'][0]);d0=ti(D['Vd2'][:,0]-s*D['I2'][0],tj[1]);rd=ti(s,tj[1])
        dt=2*td*fsw;vf=d0+rd*a
        if mos: rev=np.maximum(1-f-dt,0);pT=np.mean((f*r*a+rev*np.minimum(r*a,vf))*a);pD=np.mean(dt*vf*a)
        else: pT=np.mean(f*(v0+r*a)*a);pD=np.mean((1-f)*vf*a)
        x=np.minimum(a,D['Ig'][-1])
        on=ks*gn*ti(D['Eon'],tj[0])*PchipInterpolator(D['Ig'],D['sOn'])(x);of=ks*gf*ti(D['Eoff'],tj[0])*PchipInterpolator(D['Ig'],D['sOff'])(x)
        if 'E0' in D: gr=np.linspace(0,D['Ig'][-1],25);on=on+ks*np.interp(x,gr,D['E0']*np.maximum(0,1-gr/D['I1']))   # zero-current (capacitive) term on the same 25-point grid as ev_params; no Rg or Tj scaling
        rc=kr*ti(D['Erec'],tj[1])*(x/D['Iref'])**D['kErecI']
        P=dict(PcondT=3*pT,PcondD=3*pD,Pon=3*fsw*on.mean(),Poff=3*fsw*of.mean(),Prec=3*fsw*rc.mean());tot=sum(P.values())
        if fix: break
        new=[Tf+D['RthT']*tot/6]*2 if mos else [Tf+D['RthT']*(P['PcondT']+P['Pon']+P['Poff'])/6,Tf+D['RthD']*(P['PcondD']+P['Prec'])/6]
        if max(abs(new[0]-tj[0]),abs(new[1]-tj[1]))<.01: break
        tj=[min(z,250) for z in new]
    P.update(Ploss=tot,TjT=tj[0],TjD=tj[1],Pout=1.5*V*I*math.cos(phi));P['eff']=100*P['Pout']/(P['Pout']+tot);return P
def pmsm(dev,Vdc,T,n,M=None,**k):
    M=M or motor(Vdc);D=DEV[dev];td=k.get('tdead') or D['tdead'];f=k.get('fsw',10e3)
    Rb={400:.02,800:.05,1000:.07}[min((400,800,1000),key=lambda z:abs(z-Vdc))]
    o=op_point(M,Vdc,T,n,.58*Rb*abs(T)*n*2*math.pi/60/Vdc+4/math.pi*td*f*Vdc)
    if o is None: return None
    r=loss(dev,Vdc,*o,**k);r['Irms']=o[0]/2**.5;return r
