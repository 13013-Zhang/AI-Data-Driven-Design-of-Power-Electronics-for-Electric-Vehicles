function ml_write_designs(file, cfg, Vdc, X, Y)
%ML_WRITE_DESIGNS  Designs with objectives and constraint values (no margins).
[obj, g, z] = ml_assess(cfg, Vdc, X, Y);
R = [];
for k = 1:size(X,1)
    r = struct('device', cfg.devices{X(k,5)}, 'modulation', cfg.mods{X(k,4)}, ...
        'fsw_kHz', X(k,1), 'N_cap', X(k,2), 'Rhs_K_per_kW', X(k,3), ...
        'eta_weighted_pct', z.eta(k), 'volume_cm3', obj(k,2), 'cost_USD', obj(k,3), ...
        'Tj_max_C', z.Tj(k), 'ripple_pct', z.ripple_pct(k), 'Icap_A', z.Icap(k), ...
        'feasible', double(all(g(k,:) <= 0)));
    if isempty(R), R = r; else, R(end+1) = r; end %#ok<AGROW>
end
if ~isempty(R), ev_write_csv(file, R); end
end
