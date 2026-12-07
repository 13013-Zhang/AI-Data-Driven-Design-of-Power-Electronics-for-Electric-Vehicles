function a = ev_analytic(S, r)
%EV_ANALYTIC  Closed-form losses and capacitor current for sinusoidal PWM,
%   used as an independent check of the switching simulation.
%   Valid for: SPWM, linear modulation, negligible dead time and ripple.
%   Operating point (I, M, phi, Vdc, Tj) is taken from the simulation result.
d = S.d;  I = r.I1_peak_A;  M = r.M;  cp = cosd(r.phi_deg);
Tj = r.Tj_used_C;  x = (Tj - 25)/(d.Th - 25);
lerp = @(u,v) u + x*(v - u);
V0 = lerp(d.V0_25, d.V0_H);  rr = lerp(d.r_25, d.r_H);
Vf = lerp(d.Vf_25, d.Vf_H);  rd = lerp(d.rd_25, d.rd_H);
fsw = S.p.fsw;
if d.type == 1
    PT = V0*I*(1/(2*pi) + M*cp/8) + rr*I^2*(1/8 + M*cp/(3*pi));
    PD = Vf*I*(1/(2*pi) - M*cp/8) + rd*I^2*(1/8 - M*cp/(3*pi));
    a.P_cond_W = 6*(PT + PD);
else
    % synchronous rectification, body diode never conducts when r*I < Vf
    a.P_cond_W = 6*rr*I^2/4;
end
kvT = (r.Vdc_mean_V/d.Vref)^d.kv_T;  kvD = (r.Vdc_mean_V/d.Vref)^d.kv_D;
Esw = lerp(d.Eon_25, d.Eon_H) + lerp(d.Eoff_25, d.Eoff_H);
Er  = lerp(d.Err_25, d.Err_H);
% half-wave average of (I sin / Iref)^k over a full period
th = linspace(0, pi, 2001);
mT = trapz(th, (I*sin(th)/d.Iref).^d.ki_T)/(2*pi);
mD = trapz(th, (I*sin(th)/d.Iref).^d.ki_D)/(2*pi);
a.P_sw_W = 6*fsw*(Esw*kvT*mT + Er*kvD*mD);
% DC-link capacitor RMS current (Kolar & Round, 2006)
Irms = I/sqrt(2);
a.I_cap_rms_A = Irms*sqrt(2*M*(sqrt(3)/(4*pi) + cp^2*(sqrt(3)/pi - 9*M/16)));
end
