function cfg = ml_config(quick)
%ML_CONFIG  Settings of the surrogate / optimisation stage.
%   cfg = ml_config(false)  full study;  ml_config(true)  short pipeline check
if nargin < 1, quick = false; end
cfg.quick     = quick;
cfg.platforms = [400 800];
cfg.devices   = {'IGBT','SiC'};
cfg.mods      = ev_mod_list();
% design variables  x = [fsw_kHz, N_cap, Rhs_K_per_kW, mod_id, dev_id]
cfg.fsw_kHz = [5 20; 5 40];          % one row per device: IGBT, SiC
cfg.Ncap    = [2 10; 3 12];          % parallel capacitors, one row per platform
cfg.Rhs     = [9 40];                % cooling-path resistance [K/kW]
% operating points (ASSUMED duty weighting, not a certified drive cycle)
cfg.op_name   = {'urban','cruise','peak'};
cfg.op_speed  = [2000 5000 4000];    % [rpm]
cfg.op_torque = [  60   60  180];    % [Nm]
cfg.op_weight = [ 0.4  0.4  0.2];
% constraints (ASSUMED design limits)
cfg.lim.Tj_margin  = 10;             % Tj <= Tj,max - margin [K]
cfg.lim.ripple_pct = 5;              % DC-link peak-to-peak ripple [% of Vdc]
cfg.lim.te_err_pct = 2;              % torque error at every operating point [%]
cfg.lim.thd_pct    = 5;              % current THD at the peak point [%]
% simulation settings used for every data point and every verification
cfg.engine    = 'simulink';          % 'simulink' or 'script'
cfg.dt_target = 100e-9;
cfg.n_tj      = 5;
cfg.tj_tol    = 2;
% data set
cfg.seed        = 1;
cfg.n_per_combo = 15;                % designs per (device, modulation): 240 per platform
cfg.test_frac   = 0.15;
cfg.kfold       = 5;
% surrogate candidates
cfg.gpr_kernels = {'ardmatern52','ardsquaredexponential'};
cfg.ann_layers  = {[16 16], [32 32], 64};
cfg.ann_lambda  = [1e-4 1e-3];
cfg.ann_iter    = 1000;
% optimisation
cfg.k_margin    = 2;                 % constraint margin = k_margin * CV RMSE
cfg.pop         = 60;
cfg.gens        = 100;
cfg.n_verify    = 24;                % Pareto designs re-simulated per platform
cfg.outdir      = 'results_ml_k2';
if quick
    cfg.n_per_combo = 3;   cfg.kfold = 3;
    cfg.gpr_kernels = {'ardmatern52'};
    cfg.ann_layers  = {[16 16]};   cfg.ann_lambda = 1e-3;  cfg.ann_iter = 300;
    cfg.pop = 30;  cfg.gens = 30;  cfg.n_verify = 6;
    cfg.outdir = 'results_ml_quick';
end
end
