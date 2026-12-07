%% MAIN_RUN_ALL  EV traction inverter study (MATLAB/Simulink R2026a)
% Put this folder as the current folder and run section by section (Ctrl+Enter).
clear; clc; close all;
addpath(pwd);

%% 1. Build the Simulink model from code
ev_build_model();

%% 2. Verification A: Simulink model vs plain script loop (same equations)
c = ev_config('dt_target', 100e-9, 'n_tj', 1, 'n_meas', 2);
S = ev_setup(c);
Ysl = ev_sim_simulink(S, 'ev_inverter_model');
Ysc = ev_sim_script(S);
n = min(size(Ysl,1), size(Ysc,1));
cols = [2 5 6 7 8 9 12];           % vdc, phase currents, id, iq, torque
dev = max(max(abs(Ysl(1:n,cols) - Ysc(1:n,cols)), [], 1)./max(abs(Ysc(1:n,cols)), [], 1));
fprintf('Max. relative difference Simulink vs script: %.2e\n', dev);

%% 3. Single case with waveforms
[r, w] = ev_run_case(ev_config('Vdc', 800, 'dev', 'SiC', 'mod', 'SVPWM'));
disp(r)
figure; subplot(3,1,1); plot(w.t*1e3, w.iabc); ylabel('i_{abc} (A)'); grid on
subplot(3,1,2); plot(w.t*1e3, w.vdc); ylabel('v_{dc} (V)'); grid on
subplot(3,1,3); plot(w.t*1e3, w.Te); ylabel('T_e (Nm)'); xlabel('Time (ms)'); grid on

%% 4. Full test matrix
quick  = false;          % true = coarse and fast trial run
engine = 'simulink';     % 'script' runs without the Simulink model
studies = {'S1_validation','S2_modulation','S3_fsw','S4_loadmap', ...
           'S5_dcutil','S6_cdc','S7_deadtime','S8_transient'};
t0 = tic;
for k = 1:numel(studies)
    ev_run_study(studies{k}, engine, quick, 'results');
end
fprintf('All studies finished in %.1f min\n', toc(t0)/60);

%% 5. Figures
ev_plot_results('results');
