function [r, w, S] = evp_run_case(c)
%EVP_RUN_CASE  Same electro-thermal iteration as ev_run_case, physical model.
persistent offs
if isempty(offs), offs = struct(); end
key = upper(c.dev);
if ~isfield(offs, key), offs.(key) = evp_calibrate(c.dev, 400); end
% the machine starts from zero current here, so allow a longer settling time
c.t_settle = max(c.t_settle, 12e-3);
S = ev_setup(c);
names = ev_param_names();
iT = find(strcmp(names,'TjT'));  iD = find(strcmp(names,'TjD'));
for it = 1:max(1, c.n_tj)
    [Y, tsens] = evp_sim(S, ['evp_inverter_' key], evp_vars(S, offs.(key)));
    if size(Y,1) < S.j1 + 1, error('Simulation ended early.'); end
    r = ev_metrics(S, Y);
    r.Tj_used_C = S.pv(iT);
    r.Te_sensor_Nm = mean(tsens(S.j0+1:S.j1+1));   % independent check
    S.pv(iT) = min(r.Tj_T_C, 200);  S.p.TjT = S.pv(iT);
    S.pv(iD) = min(r.Tj_D_C, 200);  S.p.TjD = S.pv(iD);
end
w.t = Y(:,1);       w.vdc = Y(:,2);    w.ibatt = Y(:,3);  w.iinv = Y(:,4);
w.iabc = Y(:,5:7);  w.id = Y(:,8);     w.iq = Y(:,9);
w.idref = Y(:,10);  w.iqref = Y(:,11); w.Te = Y(:,12);
w.va0 = Y(:,14);    w.vcm = Y(:,15);   w.um_a = Y(:,16);  w.ga = Y(:,17);
w.vab_avg = [0; diff(Y(:,18))./diff(Y(:,1))];
w.t_step = S.p.t_step;  w.j0 = S.j0;  w.j1 = S.j1;  w.fe = S.fe;  w.label = ev_label(c);
end
