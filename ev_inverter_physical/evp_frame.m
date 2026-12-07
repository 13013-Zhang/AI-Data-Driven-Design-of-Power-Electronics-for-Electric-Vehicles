function [xm, xd, aux, Te] = evp_frame(iabc, ang, vdc, ib, iinv, thoff, pv)
%EVP_FRAME  Sensor signals -> the variables used by the phase-1 functions.
%   ang is the measured mechanical shaft angle, thoff the electrical offset
%   found by evp_calibrate.
%#codegen
p = ev_unpack(pv);
th = mod(p.pp*ang + thoff, 2*pi);
ph = [0; -2*pi/3; 2*pi/3];
id =  2/3*sum(iabc.*cos(th + ph));
iq = -2/3*sum(iabc.*sin(th + ph));
Te = 1.5*p.pp*(p.psi*iq + (p.Ld - p.Lq)*id*iq);
xm  = [id; iq; th];
xd  = [ib; vdc; vdc];
aux = [iinv; iabc(1); iabc(2); iabc(3); vdc*iinv];
end
