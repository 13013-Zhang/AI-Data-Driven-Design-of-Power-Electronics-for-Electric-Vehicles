%% MAIN_PHYSICAL  Physical-component (Simscape) version of the inverter study
% Copy these files into the phase-1 folder and run section by section.
clear; clc; close all; addpath(pwd);

%% 1. Build both circuits and calibrate the shaft angle
evp_build_model('SiC');
evp_build_model('IGBT');
evp_calibrate('SiC');
evp_calibrate('IGBT');

%% 2. One case per device against phase 1 (send me this output)
if exist('ev_inverter_model.slx','file') == 0, ev_build_model(); end
for d = {'SiC','IGBT'}
    c = ev_config('dev',d{1}, 'dt_target',100e-9, 'n_tj',1, 'n_meas',2, 't_settle',12e-3);
    tic; a = ev_run_case(c);  t1 = toc;
    tic; b = evp_run_case(c); t2 = toc;
    n = {'eta_pct';'P_loss_W';'P_cond_T_W';'P_cond_D_W';'P_sw_T_W';'P_sw_D_W'; ...
         'I_rms_A';'THD_i_pct';'V1_ll_peak_V';'phi_deg';'Te_mean_Nm'; ...
         'Vdc_ripple_Vpp';'I_cap_rms_A';'balance_err_pct'};
    va = cellfun(@(f) a.(f), n);  vb = cellfun(@(f) b.(f), n);
    fprintf('\n===== 400 V %s =====\n', d{1});
    disp(table(va, vb, vb - va, 'RowNames', n, ...
        'VariableNames', {'phase1','physical','difference'}));
    fprintf('Torque sensor %.2f Nm, dq formula %.2f Nm\n', b.Te_sensor_Nm, b.Te_mean_Nm);
    fprintf('Run time: phase 1 %.1f s, physical %.1f s (first run includes compile)\n', t1, t2);
end

%% 3. Full test matrix, 170 cases (restartable; see help evp_run_all)
evp_run_all('full');          % or evp_run_all('fast'), shorter

%% 4. Compare with phase 1 (needs the phase-1 'results' folder here), then plot
evp_compare('results', 'results_physical');
ev_plot_results('results_physical');
