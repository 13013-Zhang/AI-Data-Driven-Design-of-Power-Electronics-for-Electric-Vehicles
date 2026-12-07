function [id, iq] = ev_op_point(m, T, we, vlim)
%EV_OP_POINT  Minimum-current (MTPA) references with field weakening.
%   Searches id <= 0 and keeps the smallest current whose steady-state
%   voltage magnitude does not exceed vlim [V peak, phase].
idv = linspace(-m.Imax, 0, 20001);
iqv = T ./ (1.5*m.pp*(m.psi + (m.Ld - m.Lq)*idv));
vd  = m.Rs*idv - we*m.Lq*iqv;
vq  = m.Rs*iqv + we*(m.Ld*idv + m.psi);
Is  = hypot(idv, iqv);
ok  = (hypot(vd,vq) <= vlim) & (Is <= m.Imax);
if ~any(ok)
    error('ev_op_point: %.0f Nm at we = %.0f rad/s is outside the voltage/current limit.', T, we);
end
Is(~ok) = Inf;
[~, k] = min(Is);
id = idv(k);  iq = iqv(k);
end
