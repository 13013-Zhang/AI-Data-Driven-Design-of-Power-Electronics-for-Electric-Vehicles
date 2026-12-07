function Y = ev_sim_script(S)
%EV_SIM_SCRIPT  Runs the same block functions in a plain loop (no Simulink).
%   Y has one row per logged sample, identical in layout to the model log.
sz = ev_sizes();
pv = S.pv;  dt = S.p.dt;
xc = S.xc0;  xg = S.xg0;  xl = S.xl0;  xm = S.xm0;  xd = S.xd0;  xa = S.xa0;
Y = zeros(S.j1 + 1, sz.y);
row = 0;
for k = 0:S.nsteps-1
    t = k*dt;
    [ref, xc]     = ev_controller(t, xm, xd, xc, pv);
    [g, um, xg]   = ev_modulator(t, ref, xg, pv);
    [vp, aux, xl] = ev_bridge(g, xm, xd, xl, pv);
    xd_n          = ev_dclink(aux, xd, pv);
    [xm_n, Te]    = ev_pmsm(vp, xm, pv);
    [y, xa]       = ev_logger(t, xm, xd, ref, um, g, vp, aux, xl, Te, xa, pv);
    if mod(k, S.dec) == 0
        row = row + 1;
        Y(row,:) = y.';
    end
    xd = xd_n;  xm = xm_n;
end
end
