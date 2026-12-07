function [xm_n, Te] = ev_pmsm(vp, xm, pv)
%EV_PMSM  Interior PM synchronous machine in the rotor frame, constant speed.
%   xm = [id; iq; theta_e].  The star point floats (zero sequence removed).
%#codegen
p = ev_unpack(pv);
id = xm(1);  iq = xm(2);  th = xm(3);
va = (2*vp(1) - vp(2) - vp(3))/3;          % alpha
vb = (vp(2) - vp(3))/sqrt(3);              % beta
thm = th + 0.5*p.we*p.dt;
vd =  va*cos(thm) + vb*sin(thm);
vq = -va*sin(thm) + vb*cos(thm);
idn = id + p.dt/p.Ld*(vd - p.Rs*id + p.we*p.Lq*iq);
iqn = iq + p.dt/p.Lq*(vq - p.Rs*iq - p.we*(p.Ld*idn + p.psi));
Te = 1.5*p.pp*(p.psi*iq + (p.Ld - p.Lq)*id*iq);
xm_n = [idn; iqn; mod(th + p.we*p.dt, 2*pi)];
end
