function cfg = wide_config()
%WIDE_CONFIG  Main settings with a wider cooling-resistance range.
cfg = ml_config(false);
cfg.k_margin = 1;                      % as in the main result
cfg.outdir   = 'results_wide';
cfg.srcdir   = 'results_ml';
% upper bound of Rhs [K/kW] per device [IGBT, SiC]. 84 is the largest value
% in the cold-plate data. IGBT designs reach the junction-temperature limit
% at the peak point near 40-45, so their range is extended only to 50.
cfg.Rhs_max   = [50 84];
cfg.n_new     = [5 15];                % new designs per modulation [IGBT, SiC]
cfg.Rhs       = [9 84];
end
