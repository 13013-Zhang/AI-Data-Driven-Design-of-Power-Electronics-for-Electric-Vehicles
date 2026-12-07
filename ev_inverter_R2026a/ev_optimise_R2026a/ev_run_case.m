function [r, w, S] = ev_run_case(c, engine, mdl)
%EV_RUN_CASE  Simulate one case with electro-thermal iteration.
%   engine: 'simulink' (default) or 'script'
if nargin < 2 || isempty(engine), engine = 'simulink'; end
if nargin < 3 || isempty(mdl), mdl = 'ev_inverter_model'; end
S = ev_setup(c);
names = ev_param_names();
iT = find(strcmp(names,'TjT'));  iD = find(strcmp(names,'TjD'));
for it = 1:max(1, c.n_tj)
    if strcmpi(engine, 'simulink')
        Y = ev_sim_simulink(S, mdl);
    else
        Y = ev_sim_script(S);
    end
    r = ev_metrics(S, Y);
    r.Tj_used_C = S.pv(iT);
    r.n_sim = it;                            % simulator calls used so far
    change = max(abs([min(r.Tj_T_C,200) - S.pv(iT), min(r.Tj_D_C,200) - S.pv(iD)]));
    if c.tj_tol > 0 && change < c.tj_tol, break; end
    % temperatures for the next pass (limited to avoid extrapolation)
    S.pv(iT) = min(r.Tj_T_C, 200);  S.p.TjT = S.pv(iT);
    S.pv(iD) = min(r.Tj_D_C, 200);  S.p.TjD = S.pv(iD);
end
w.t = Y(:,1);       w.vdc = Y(:,2);    w.ibatt = Y(:,3);  w.iinv = Y(:,4);
w.iabc = Y(:,5:7);  w.id = Y(:,8);     w.iq = Y(:,9);
w.idref = Y(:,10);  w.iqref = Y(:,11); w.Te = Y(:,12);
w.va0 = Y(:,14);    w.vcm = Y(:,15);    w.um_a = Y(:,16); w.ga = Y(:,17);
w.vab_avg = [0; diff(Y(:,18))./diff(Y(:,1))];
w.t_step = S.p.t_step;  w.j0 = S.j0;  w.j1 = S.j1;  w.fe = S.fe;  w.label = ev_label(c);
end
