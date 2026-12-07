function T = evp_validate()
%EVP_VALIDATE  Representative cases, phase-1 model against physical model.
%   Both models run with identical settings. Progress is saved after every
%   case in results_physical/validate.mat, so it can be stopped (Ctrl+C) and
%   restarted. Delete that file to start again from the beginning.
base = {'dt_target',100e-9, 'n_meas',2, 'n_tj',2, 't_settle',12e-3};
list = {
 'base 400 SiC',          {}
 'base 400 IGBT',         {'dev','IGBT'}
 'base 800 SiC',          {'Vdc',800}
 'base 800 IGBT',         {'Vdc',800,'dev','IGBT'}
 'DPWM1 400 SiC',         {'mod','DPWM1'}
 'DPWM2 800 IGBT',        {'Vdc',800,'dev','IGBT','mod','DPWM2'}
 '40 kHz 400 SiC',        {'fsw',40e3}
 '40 kHz 800 IGBT',       {'Vdc',800,'dev','IGBT','fsw',40e3}
 'SPWM at voltage limit', {'mod','SPWM','speed',5000,'torque',160}
 'small C 800 SiC',       {'Vdc',800,'Cdc',100e-6}
 'no dead-time comp',     {'dev','IGBT','dtc',0}
 'light load 400 SiC',    {'speed',1500,'torque',40}
 'torque step 400 SiC',   {'torque',90,'torque2',180,'t_step',12e-3}
};
cols = {'eta_pct','P_loss_W','Tj_T_C','THD_i_pct','Te_mean_Nm', ...
        'Vdc_ripple_Vpp','I_cap_rms_A','t_rise_ms','balance_err_pct'};
outdir = 'results_physical';
if ~exist(outdir,'dir'), mkdir(outdir); end
file = fullfile(outdir, 'validate.mat');
n = size(list,1);
A = cell(n,1);  B = cell(n,1);
if exist(file,'file'), L = load(file); A = L.A; B = L.B; end
if exist('ev_inverter_model.slx','file') == 0, ev_build_model(); end
for k = 1:n
    if ~isempty(B{k}), continue, end
    fprintf('\n[%d/%d] %s\n', k, n, list{k,1});
    c = ev_config(base{:}, list{k,2}{:});
    t0 = tic;
    try
        A{k} = ev_run_case(c);
        B{k} = evp_run_case(c);
    catch err
        fprintf('FAILED: %s\n', err.message);
        continue
    end
    save(file, 'A', 'B');
    fprintf('done in %.1f min: eta %.4f / %.4f %%, THD %.3f / %.3f %%\n', toc(t0)/60, ...
        A{k}.eta_pct, B{k}.eta_pct, A{k}.THD_i_pct, B{k}.THD_i_pct);
end
% long-format comparison table
rows = {};
for k = 1:n
    if isempty(B{k}), continue, end
    for j = 1:numel(cols)
        a = A{k}.(cols{j});  b = B{k}.(cols{j});
        if isnan(a) && isnan(b), continue, end
        rows(end+1,:) = {list{k,1}, cols{j}, a, b, b - a}; %#ok<AGROW>
    end
end
T = cell2table(rows, 'VariableNames', {'case_name','metric','phase1','physical','difference'});
writetable(T, fullfile(outdir, 'validate_compare.csv'));
fprintf('\nLargest difference per metric over %d cases\n', sum(~cellfun(@isempty, B)));
for j = 1:numel(cols)
    s = T(strcmp(T.metric, cols{j}), :);
    if isempty(s), continue, end
    [~, m] = max(abs(s.difference));
    fprintf('  %-16s %10.4g   (phase 1 %.5g, physical %.5g)  %s\n', cols{j}, ...
        s.difference(m), s.phase1(m), s.physical(m), s.case_name{m});
end
end
