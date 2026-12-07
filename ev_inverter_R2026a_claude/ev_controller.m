function [ref, xc_n] = ev_controller(t, xm, xd, xc, pv)
%EV_CONTROLLER  Digital field-oriented current control.
%   Executes at every carrier peak and valley (double update). The result is
%   applied one control period later (computation delay of a real DSP).
%   xc = [int_d; int_q; u_next(3); u_now(3); comp_next(3); comp_now(3)]
%#codegen
p = ev_unpack(pv);
xc_n = xc;
k = round(t/p.dt);
if t >= p.t_step
    idr = p.id2;  iqr = p.iq2;
else
    idr = p.id1;  iqr = p.iq1;
end
if mod(k, p.Nhalf) == 0
    Tc  = p.Nhalf*p.dt;
    vdc = max(xd(3), 50);
    id = xm(1);  iq = xm(2);  th = xm(3);
    ed = idr - id;  eq = iqr - iq;
    % PI + cross-coupling and back-EMF feed-forward
    vd = p.Kpd*ed + xc(1) - p.we*p.Lq*iq;
    vq = p.Kpq*eq + xc(2) + p.we*(p.Ld*id + p.psi);
    vmax = p.umax*vdc/2;
    mag  = sqrt(vd^2 + vq^2);
    sc = 1;
    if mag > vmax, sc = vmax/mag; end
    vds = sc*vd;  vqs = sc*vq;
    % integrators with back-calculation anti-windup
    xc_n(1) = xc(1) + Tc*p.Kid*(ed + (vds - vd)/p.Kpd);
    xc_n(2) = xc(2) + Tc*p.Kiq*(eq + (vqs - vq)/p.Kpq);
    % inverse Park with 1.5-period delay compensation
    tha = th + p.we*1.5*Tc;
    ph  = [0; -2*pi/3; 2*pi/3];
    u   = (vds*cos(tha + ph) - vqs*sin(tha + ph))/(vdc/2);
    % dead-time compensation from the predicted reference current
    ia   = idr*cos(tha + ph) - iqr*sin(tha + ph);
    comp = p.dtc * 2*(p.ndead*p.dt)*p.fsw * max(-1, min(1, ia/10));
    xc_n(6:8)   = xc(3:5);     % previous result becomes active
    xc_n(12:14) = xc(9:11);
    xc_n(3:5)   = u;
    xc_n(9:11)  = comp;
end
ref = zeros(8,1);
ref(1:3) = xc_n(6:8);
ref(4:6) = xc_n(12:14);
ref(7) = idr;  ref(8) = iqr;
end
