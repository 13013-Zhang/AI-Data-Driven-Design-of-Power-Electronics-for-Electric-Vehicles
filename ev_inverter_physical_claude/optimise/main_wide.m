%% MAIN_WIDE  Repeat the surrogate study with a wider cooling-resistance range.
% The 240 designs in results_ml are reused; new designs are simulated only
% above 40 K/kW. Everything is written to results_wide. Run section by
% section (Ctrl+Enter). Needs the same toolboxes as main_optimise.
clear; clc; close all;
addpath(pwd);
cfg = wide_config();
if strcmpi(cfg.engine, 'simulink'), ev_build_model(); end

%% 1. Simulate the new designs (can be interrupted and resumed)
for Vdc = cfg.platforms, wide_data(cfg, Vdc); end

%% 2. Train GPR and ANN, choose by cross-validation, test on the hold-out set
for Vdc = cfg.platforms
    s = load(fullfile(cfg.outdir, sprintf('data_%d.mat', Vdc)));
    M = ml_train(cfg, s.D);
    ml_learning_curve(cfg, s.D, M);
end

%% 3. Optimise on the surrogates
for Vdc = cfg.platforms
    s = load(fullfile(cfg.outdir, sprintf('surrogates_%d.mat', Vdc)));
    wide_optimise(cfg, s.M);
end

%% 4. Verify in Simulink, plot, compare with the 40 K/kW result
for Vdc = cfg.platforms
    a = load(fullfile(cfg.outdir, sprintf('data_%d.mat', Vdc)));
    b = load(fullfile(cfg.outdir, sprintf('surrogates_%d.mat', Vdc)));
    c = load(fullfile(cfg.outdir, sprintf('optimisation_%d.mat', Vdc)));
    V = ml_verify(cfg, a.D, b.M, c.O);
    disp(V.summary)
    L = ml_learning_curve(cfg, a.D, b.M);
    ml_plots(cfg, a.D, b.M, L, c.O, V);
end
wide_compare(cfg);
