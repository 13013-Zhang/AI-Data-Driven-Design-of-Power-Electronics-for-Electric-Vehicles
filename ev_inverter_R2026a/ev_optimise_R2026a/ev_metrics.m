function r = ev_metrics(S, Y)
%EV_METRICS  Performance indices over the measurement window.
p = S.p;  d = S.d;  c = S.c;
a = S.j0 + 1;  b = S.j1 + 1;                 % log rows
t = Y(:,1);  Tw = t(b) - t(a);
w = (a+1):b;                                 % samples inside the window
dI = Y(b,18:24) - Y(a,18:24);                % exact integrals
dE = Y(b,25:48) - Y(a,25:48);                % 24 loss energies
dN = Y(b,49:54) - Y(a,49:54);                % turn-on counts
Pac = dI(2)/Tw;
PcT = sum(dE(1:6))/Tw;    PcD = sum(dE(7:12))/Tw;
PsT = sum(dE(13:18))/Tw;  PsD = sum(dE(19:24))/Tw;
Pcap  = p.Resr*dI(5)/Tw;
fdev  = mean(dN)/Tw;                         % actual turn-on rate per switch
Pgate = 6*d.Qg*d.dVg*fdev;
Ploss = PcT + PcD + PsT + PsD + Pcap + Pgate;
r.Vdc_class = c.Vdc;  r.device = c.dev;  r.module = d.name;  r.modulation = c.mod;
r.fsw_kHz = c.fsw/1e3;  r.speed_rpm = c.speed;  r.torque_cmd = c.torque;
r.Cdc_uF = p.Cdc*1e6;   r.tdead_us = p.ndead*p.dt*1e6;  r.dtc = c.dtc;
r.P_out_kW = Pac/1e3;
r.eta_pct  = 100*Pac/(Pac + Ploss);
r.P_loss_W = Ploss;
r.P_cond_T_W = PcT;  r.P_cond_D_W = PcD;  r.P_sw_T_W = PsT;  r.P_sw_D_W = PsD;
r.P_cap_W = Pcap;    r.P_gate_W = Pgate;
r.f_dev_kHz = fdev/1e3;
% junction temperatures from the most heavily loaded position
eT = (dE(1:6) + dE(13:18))/Tw;   eD = (dE(7:12) + dE(19:24))/Tw;
% reference temperature rises with the total semiconductor loss when Rhs > 0
Tref = c.Tcool + c.Rhs*(PcT + PcD + PsT + PsD);
if d.type == 2                               % MOSFET and body diode share a die
    r.Tj_T_C = Tref + d.RthT*max(eT + eD);
    r.Tj_D_C = r.Tj_T_C;
else
    r.Tj_T_C = Tref + d.RthT*max(eT);
    r.Tj_D_C = Tref + d.RthD*max(eD);
end
r.Tj_ok = double(max(r.Tj_T_C, r.Tj_D_C) <= d.Tjmax);
% current distortion: least-squares fundamental, everything else is distortion
we = p.we;
H = [cos(we*t(w)) sin(we*t(w)) ones(numel(w),1)];
ia = Y(w,5);   x = H\ia;   res = ia - H*x;
I1 = hypot(x(1),x(2));
r.I_rms_A   = sqrt(dI(4)/Tw);
r.I1_peak_A = I1;
r.THD_i_pct = 100*sqrt(mean(res.^2))/(I1/sqrt(2));
% line-voltage fundamental and weighted THD (interval averages of v_ab)
vab = diff(Y(a:b,18))./diff(t(a:b));
tm  = (t(a:b-1) + t(a+1:b))/2;
Hv  = [cos(we*tm) sin(we*tm) ones(numel(tm),1)];
xv  = Hv\vab;  V1 = hypot(xv(1),xv(2));
rv  = vab - Hv*xv;
N = numel(rv);  X = abs(fft(rv))*2/N;
f = (0:N-1).'/(N*(t(a+1) - t(a)));
sel = f > 1.5*S.fe & f < f(end)/2;
r.V1_ll_peak_V = V1;
r.WTHD_pct = 100*sqrt(sum((X(sel).*S.fe./f(sel)).^2))/V1;
r.M = V1/sqrt(3)/(mean(Y(w,2))/2);       % modulation index referred to Vdc/2
% power factor angle between fundamental phase voltage and current
phv = atan2(-xv(2), xv(1)) - pi/6;       % v_a lags v_ab by 30 deg
phi = phv - atan2(-x(2), x(1));
r.phi_deg = mod(phi*180/pi + 180, 360) - 180;
r.Te_mean_Nm     = dI(7)/Tw;
r.Te_err_pct     = 100*(r.Te_mean_Nm - c.torque)/c.torque;
r.Te_ripple_pct  = 100*(max(Y(w,12)) - min(Y(w,12)))/abs(r.Te_mean_Nm);
r.Vdc_mean_V     = mean(Y(w,2));
r.Vdc_ripple_Vpp = max(Y(w,2)) - min(Y(w,2));
r.I_cap_rms_A    = sqrt(dI(5)/Tw);
r.Vcm_rms_V      = sqrt(dI(6)/Tw);
r.Vcm_peak_V     = max(abs(Y(w,15)));
% 90 % rise time of the switching-period average of i_q after a torque step
r.t_rise_ms = NaN;
if p.t_step < t(end) && p.iq2 ~= p.iq1
    n = max(1, round(1/p.fsw/(t(2) - t(1))));
    iqf = filter(ones(n,1)/n, 1, Y(:,9));
    k90 = find(t >= p.t_step & (iqf - p.iq1)/(p.iq2 - p.iq1) >= 0.9, 1);
    if ~isempty(k90), r.t_rise_ms = 1e3*(t(k90) - p.t_step); end
end
if p.t_step < t(end), r.torque_cmd = c.torque2;  r.Te_err_pct = 100*(r.Te_mean_Nm - c.torque2)/c.torque2; end
% consistency check: DC power into bridge = AC power + conduction loss
r.balance_err_pct = 100*(dI(3)/Tw - Pac - PcT - PcD)/Pac;
end
