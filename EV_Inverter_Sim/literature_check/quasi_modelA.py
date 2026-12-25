"""Quasi-steady re-calculation of Model A losses (same device tables and formulas, no Simulink, current ripple ignored)."""
import re, math, numpy as np
from scipy.interpolate import PchipInterpolator
SRC=None
E0NEW=dict(sic750=2*1.71e-9*470**2,sic1200=2*1.86e-9*600**2,sic1700=2*1.5e-9*(1200/900)**.5*900**2)   # J at 0 A and Vref, same as D.E0 in ev_devices.m (2026-12-25)
def load(path,e0=0):
    """e0=0: model before the low-current switching loss was added; e0=1: current model."""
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
        if e0 and m.group(1) in E0NEW: d['E0']=e0*E0NEW[m.group(1)];d['I1']=d['Ig'][1]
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
def ripple(M,Vdc,I,V,phi,n,fsw,ns=200):
    """Phase currents over one fundamental period including the switching ripple (dq inductances, SVPWM, ideal switches).
    Returns i(3,t), upper-switch state g(3,t). theta: current angle reference as in loss(): v=V cos, i=I cos(.-phi)."""
    f1=n/60*M['p'];nc=max(6,round(fsw/f1));N=nc*ns;t=np.arange(N)/N;th=2*np.pi*t;k3=A3
    x=(t*nc)%1;c=(np.floor(t*nc+1e-9)+.5)/nc
    s=V*np.cos(2*np.pi*c+k3);s=s-(s.max(0)+s.min(0))/2;tri=1-4*np.abs(x-.5);g=(s/(Vdc/2)>-tri)
    v=g*Vdc;v=v-v.mean(0);e=v-V*np.cos(2*np.pi*c+k3)
    b=phi_d(M,I,V,phi,n)                                  # angle of the d axis relative to the voltage vector
    a=th-b+k3;ed=2/3*(e*np.cos(a)).sum(0);eq=-2/3*(e*np.sin(a)).sum(0);dt=1/f1/N
    r=[]
    for y,L in((ed,M['Ld']),(eq,M['Lq'])):
        y=y.reshape(nc,ns);y=y-y.mean(1,keepdims=True);z=np.cumsum(y,1)*dt/L;r.append((z-z.mean(1,keepdims=True)).ravel())
    return I*np.cos(th-phi+k3)+r[0]*np.cos(a)-r[1]*np.sin(a),g
A3=np.array([[0],[-2*np.pi/3],[2*np.pi/3]])
def phi_d(M,I,V,phi,n):
    """Voltage-vector angle measured from the d axis (rad)."""
    we=n*2*math.pi/60*M['p'];best=None
    for g in np.linspace(math.pi/2,math.pi,3601):         # current angle from d axis (motoring, id<=0)
        id,iq=I*math.cos(g),I*math.sin(g);vd=M['Rs']*id-we*M['Lq']*iq;vq=M['Rs']*iq+we*(M['Ld']*id+M['lam']);d=abs(math.atan2(vq,vd)-g-phi)
        if best is None or d<best[0]: best=(d,math.atan2(vq,vd))
    return best[1]
def loss_ripple(dev,Vdc,I,V,phi,n,M,fsw=10e3,Tf=None,tdead=None):
    """Like loss(), default gate resistors, but conduction and switching use the current with ripple, with the same commutation rule as fcn_inverter.m."""
    D=DEV[dev];mos=D['type']=='MOSFET';Tf=D['Tf'] if Tf is None else Tf;td=D['tdead'] if tdead is None else tdead
    i,g=ripple(M,Vdc,I,V,phi,n,fsw);a=np.abs(i);fw=g==(i>0);sw=g!=np.roll(g,1,1);hard=sw&fw;soft=sw&~fw;T1=60/(n*M['p']);nT=i.shape[1];dt=2*td*fsw
    ks=(Vdc/D['Vref'])**D['kv'];kr=(Vdc/D['Vref'])**D['kvrec'];tj=[Tf+20.]*2;gr=np.linspace(0,D['Ig'][-1],25)
    pn,pf=(PchipInterpolator(D['Ig'],D[k])(gr) for k in('sOn','sOff'));ah=np.minimum(a[hard],gr[-1]);so=np.minimum(a[soft],gr[-1])
    fc=nT/max(1,round(fsw*T1));scale=fsw*T1/max(1,round(fsw*T1))      # correct rounding of switching periods per cycle
    for _ in range(40):
        ti=lambda y,T:np.interp(T,D['Tj'],y)
        if mos: r=ti(D['Rds'],tj[0]);v0=0;d0=ti(D['Vsd0'],tj[1]);rd=(ti(D['Vsd'],tj[1])-d0)/D['Iref']
        else:
            s=(D['V2'][:,1]-D['V2'][:,0])/(D['I2'][1]-D['I2'][0]);v0=ti(D['V2'][:,0]-s*D['I2'][0],tj[0]);r=ti(s,tj[0])
            s=(D['Vd2'][:,1]-D['Vd2'][:,0])/(D['I2'][1]-D['I2'][0]);d0=ti(D['Vd2'][:,0]-s*D['I2'][0],tj[1]);rd=ti(s,tj[1])
        vf=d0+rd*a
        if mos: ch=np.where(fw,r*a,np.minimum(r*a,vf));pT=(1-dt)*np.mean(ch*a)*3;pD=dt*np.mean(vf*a)*3
        else: pT=np.mean(np.where(fw,(v0+r*a)*a,0))*3;pD=np.mean(np.where(fw,0,vf*a))*3
        on=ti(D['Eon'],tj[0])*pn+(D['E0']*np.maximum(0,1-gr/D['I1']) if 'E0' in D else 0);of=ti(D['Eoff'],tj[0])*pf;rc=ti(D['Erec'],tj[1])*(gr/D['Iref'])**D['kErecI']
        P=dict(PcondT=pT,PcondD=pD,Pon=scale*ks*np.interp(ah,gr,on).sum()/T1,Poff=scale*ks*np.interp(so,gr,of).sum()/T1,Prec=scale*kr*np.interp(ah,gr,rc).sum()/T1);tot=sum(P.values())
        new=[Tf+D['RthT']*tot/6]*2 if mos else [Tf+D['RthT']*(P['PcondT']+P['Pon']+P['Poff'])/6,Tf+D['RthD']*(P['PcondD']+P['Prec'])/6]
        if max(abs(new[0]-tj[0]),abs(new[1]-tj[1]))<.01: break
        tj=[min(z,250) for z in new]
    P.update(Ploss=tot,TjT=tj[0],TjD=tj[1],Pout=1.5*V*I*math.cos(phi));P['eff']=100*P['Pout']/(P['Pout']+tot);return P
def pmsm_r(dev,Vdc,T,n,M=None,fsw=10e3,tdead=None,kI=1):
    """pmsm() with ripple. kI scales the motor current at the same torque (voltage kept), as in the earlier sensitivity test."""
    M=M or motor(Vdc);td=tdead or DEV[dev]['tdead'];Rb={400:.02,800:.05,1000:.07}[min((400,800,1000),key=lambda z:abs(z-Vdc))]
    o=op_point(M,Vdc,T,n,.58*Rb*abs(T)*n*2*math.pi/60/Vdc+4/math.pi*td*fsw*Vdc)
    if o is None: return None
    if kI!=1: o=(o[0]*kI,o[1],o[2])
    return loss_ripple(dev,Vdc,*o,n,M,fsw=fsw,tdead=td)
