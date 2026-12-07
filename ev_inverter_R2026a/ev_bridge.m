function [vp, aux, xl_n] = ev_bridge(g, xm, xd, xl, pv)
%EV_BRIDGE  Three-phase two-level bridge: pole voltages, DC current, losses.
%   vp  = pole voltages referred to the negative DC rail
%   aux = [i_inv; i_a; i_b; i_c; p_bridge_dc]
%   xl  = [previous gates(6);
%          E transistor cond(6); E diode cond(6);
%          E transistor switching(6); E diode recovery(6); turn-on count(6)]
%   Switch positions: 1 a+, 2 a-, 3 b+, 4 b-, 5 c+, 6 c-
%#codegen
p = ev_unpack(pv);
vdc = xd(3);
id = xm(1);  iq = xm(2);  th = xm(3);
ph = [0; -2*pi/3; 2*pi/3];
i = id*cos(th + ph) - iq*sin(th + ph);     % positive = into the motor
% temperature-dependent device parameters
aT = (p.TjT - 25)/(p.Th - 25);
aD = (p.TjD - 25)/(p.Th - 25);
V0  = p.V0_25 + aT*(p.V0_H - p.V0_25);
r   = p.r_25  + aT*(p.r_H  - p.r_25);
Vf  = p.Vf_25 + aD*(p.Vf_H - p.Vf_25);
rd  = p.rd_25 + aD*(p.rd_H - p.rd_25);
Eon  = p.Eon_25  + aT*(p.Eon_H  - p.Eon_25);
Eoff = p.Eoff_25 + aT*(p.Eoff_H - p.Eoff_25);
Err  = p.Err_25  + aD*(p.Err_H  - p.Err_25);
kvT = (max(vdc,0)/p.Vref)^p.kv_T;
kvD = (max(vdc,0)/p.Vref)^p.kv_D;

xl_n = xl;
vp = zeros(3,1);
iinv = 0;
izc = 1.0;       % current band for smooth zero crossing during dead time [A]
for j = 1:3
    up = 2*j-1;  lo = 2*j;
    gu = g(up);  gl = g(lo);
    ij = i(j);   a = abs(ij);
    if gu > 0.5 || gl > 0.5
        % one switch gated: forward (transistor) or reverse conduction
        if gu > 0.5
            fwd = ij >= 0;  s = up;
        else
            fwd = ij < 0;   s = lo;
        end
        pT = 0;  pD = 0;
        if fwd
            if p.type == 1
                v = V0 + r*a;
            else
                v = r*a;
            end
            pT = v*a;
        else
            if p.type == 1       % IGBT: current in anti-parallel diode
                v = Vf + rd*a;
                pD = v*a;
            else                 % MOSFET synchronous rectification
                if r*a <= Vf
                    v = r*a;
                    pT = v*a;
                else
                    v = (a + Vf/rd)/(1/r + 1/rd);
                    pT = v*(v/r);
                    pD = v*(a - v/r);
                end
            end
        end
        % device drop as seen at the pole
        if gu > 0.5
            if ij >= 0, vp(j) = vdc - v; else, vp(j) = vdc + v; end
            iinv = iinv + ij;
        else
            if ij >= 0, vp(j) = -v; else, vp(j) = v; end
        end
        xl_n(6+s)  = xl_n(6+s)  + pT*p.dt;
        xl_n(12+s) = xl_n(12+s) + pD*p.dt;
    else
        % dead time: current freewheels through a diode
        v = Vf + rd*a;
        w = max(0, min(1, 0.5 - ij/(2*izc)));   % share of upper diode
        vp(j) = w*(vdc + v) + (1 - w)*(-v);
        iinv = iinv + w*ij;
        xl_n(12+up) = xl_n(12+up) + w*v*a*p.dt;
        xl_n(12+lo) = xl_n(12+lo) + (1 - w)*v*a*p.dt;
    end
    % hard-switching events (soft transitions carry no loss)
    onU  = gu > 0.5 && xl(up) < 0.5;   offU = gu < 0.5 && xl(up) > 0.5;
    onL  = gl > 0.5 && xl(lo) < 0.5;   offL = gl < 0.5 && xl(lo) > 0.5;
    sT = (a/p.Iref)^p.ki_T * kvT;
    sD = (a/p.Iref)^p.ki_D * kvD;
    if ij > 0
        if onU
            xl_n(18+up) = xl_n(18+up) + Eon*sT;
            xl_n(24+lo) = xl_n(24+lo) + Err*sD;
        end
        if offU, xl_n(18+up) = xl_n(18+up) + Eoff*sT; end
    elseif ij < 0
        if onL
            xl_n(18+lo) = xl_n(18+lo) + Eon*sT;
            xl_n(24+up) = xl_n(24+up) + Err*sD;
        end
        if offL, xl_n(18+lo) = xl_n(18+lo) + Eoff*sT; end
    end
    if onU, xl_n(30+up) = xl_n(30+up) + 1; end
    if onL, xl_n(30+lo) = xl_n(30+lo) + 1; end
end
xl_n(1:6) = g;
aux = [iinv; i(1); i(2); i(3); vdc*iinv];
end
