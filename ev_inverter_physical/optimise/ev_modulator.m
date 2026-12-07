function [g, um, xg_n] = ev_modulator(t, ref, xg, pv)
%EV_MODULATOR  Zero-sequence injection, triangular carrier and dead time.
%   modid: 1 SPWM, 2 THIPWM, 3 SVPWM, 4 DPWMMAX, 5 DPWMMIN,
%          6 DPWM0, 7 DPWM1, 8 DPWM2
%   g  = gate signals [a+; a-; b+; b-; c+; c-]
%   um = final modulating signals of legs a, b, c
%   xg = [previous command(3); remaining dead-time steps(3)]
%#codegen
p = ev_unpack(pv);
u = ref(1:3);
al = u(1);  be = (u(2) - u(3))/sqrt(3);
u0 = 0;
if p.modid == 2
    M = sqrt(al^2 + be^2);
    u0 = -(M/6)*cos(3*atan2(be, al));
elseif p.modid == 3
    u0 = -(max(u) + min(u))/2;
elseif p.modid == 4
    u0 = 1 - max(u);
elseif p.modid == 5
    u0 = -1 - min(u);
elseif p.modid >= 6
    % generalised discontinuous PWM: clamp window shifted +30/0/-30 degrees
    delta = (p.modid - 7)*pi/6;   % -30 deg DPWM0, 0 DPWM1, +30 deg DPWM2
    th = atan2(be, al) - delta;
    ur = cos(th + [0; -2*pi/3; 2*pi/3]);
    [~, j] = max(abs(ur));
    if ur(j) >= 0
        u0 = 1 - u(j);
    else
        u0 = -1 - u(j);
    end
end
um = max(-1, min(1, u + u0));
% compensation only on legs that are actually switching
free = double(abs(um) < 0.999);
um = max(-1, min(1, um + ref(4:6).*free));
um(um >  0.999999) =  1;
um(um < -0.999999) = -1;
% symmetric triangular carrier, valley at t = 0, evaluated at mid-step
k = round(t/p.dt);
n = mod(k, 2*p.Nhalf);
if n < p.Nhalf
    c = -1 + 2*(n + 0.5)/p.Nhalf;
else
    c =  1 - 2*(n - p.Nhalf + 0.5)/p.Nhalf;
end
g = zeros(6,1);
xg_n = xg;
for j = 1:3
    cmd = double(um(j) > c);
    tmr = xg(3+j);
    if k > 0 && cmd ~= xg(j)
        tmr = p.ndead;
    end
    if tmr > 0
        tmr = tmr - 1;            % both switches off
    else
        g(2*j-1) = cmd;
        g(2*j)   = 1 - cmd;
    end
    xg_n(j)   = cmd;
    xg_n(3+j) = tmr;
end
end
