%% MAIN_OPTIMISE  Surrogate modelling and multi-objective optimisation
% Needs: Simulink, Statistics and Machine Learning Toolbox, Global
% Optimization Toolbox. Run section by section (Ctrl+Enter).
clear; clc; close all;
addpath(pwd);

%% 0. Settings
cfg = ml_config(false);        % FIRST run with true (pipeline check), then false

%% 1. Check toolboxes, build the model, estimate the run time
need = {'fitrgp','fitrnet','gamultiobj'};
for k = 1:numel(need)
    if isempty(which(need{k})), error('Function %s not found (toolbox missing).', need{k}); end
end
if strcmpi(cfg.engine, 'simulink'), ev_build_model(); end
[~, info] = ml_eval_design(cfg, 400, [10 5 20 3 2]);
nd = cfg.n_per_combo*numel(cfg.mods)*numel(cfg.devices)*numel(cfg.platforms);
fprintf('One design: %.0f s. Data set of %d designs: about %.1f h.\n', ...
    info.time_s, nd, nd*info.time_s/3600);

%% 2. Simulation data set (can be interrupted and resumed)
for Vdc = cfg.platforms, ml_generate_data(cfg, Vdc); end

%% 3. Train and test the surrogates
for Vdc = cfg.platforms
    s = load(fullfile(cfg.outdir, sprintf('data_%d.mat', Vdc)));
    M = ml_train(cfg, s.D);
    ml_learning_curve(cfg, s.D, M);
end

%% 4. Optimise on the surrogates
for Vdc = cfg.platforms
    s = load(fullfile(cfg.outdir, sprintf('surrogates_%d.mat', Vdc)));
    ml_optimise(cfg, s.M);
end

%% 5. Verify with the original simulation, summarise and plot
for Vdc = cfg.platforms
    a = load(fullfile(cfg.outdir, sprintf('data_%d.mat', Vdc)));
    b = load(fullfile(cfg.outdir, sprintf('surrogates_%d.mat', Vdc)));
    c = load(fullfile(cfg.outdir, sprintf('optimisation_%d.mat', Vdc)));
    V = ml_verify(cfg, a.D, b.M, c.O);
    disp(V.summary)
    L = ml_learning_curve(cfg, a.D, b.M);
    ml_plots(cfg, a.D, b.M, L, c.O, V);
end
fprintf('Results are in the folder "%s".\n', cfg.outdir);
