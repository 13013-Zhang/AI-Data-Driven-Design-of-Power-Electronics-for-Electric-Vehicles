function R = ev_run_study(id, engine, quick, outdir)
%EV_RUN_STUDY  Run all cases of one study, save <id>.mat and <id>.csv.
if nargin < 2 || isempty(engine), engine = 'simulink'; end
if nargin < 3 || isempty(quick),  quick = false; end
if nargin < 4, outdir = 'results'; end
if ~exist(outdir, 'dir'), mkdir(outdir); end
cases = ev_study(id, quick);
n = numel(cases);
R = [];  W = cell(n,1);
for k = 1:n
    c = cases{k};
    fprintf('[%s] %d/%d  %s ... ', id, k, n, ev_label(c));
    tic;
    try
        [r, w, S] = ev_run_case(c, engine);
    catch err
        fprintf('FAILED: %s\n', err.message);
        continue
    end
    if strcmp(id, 'S1_validation')
        a = ev_analytic(S, r);
        Pc = r.P_cond_T_W + r.P_cond_D_W;  Ps = r.P_sw_T_W + r.P_sw_D_W;
        r.an_P_cond_W = a.P_cond_W;  r.err_cond_pct = 100*(Pc - a.P_cond_W)/a.P_cond_W;
        r.an_P_sw_W   = a.P_sw_W;    r.err_sw_pct   = 100*(Ps - a.P_sw_W)/a.P_sw_W;
        r.an_I_cap_A  = a.I_cap_rms_A;
        r.err_icap_pct = 100*(r.I_cap_rms_A - a.I_cap_rms_A)/a.I_cap_rms_A;
    end
    if isempty(R), R = r; else, R(end+1) = r; end %#ok<AGROW>
    % keep waveforms only where they are plotted (limits memory use)
    if any(strcmp(id, {'S2_modulation','S8_transient'})), W{numel(R)} = w; end
    fprintf('eta = %.2f %%, THD = %.2f %%, Tj = %.0f C (%.1f s)\n', ...
        r.eta_pct, r.THD_i_pct, r.Tj_T_C, toc);
end
if isempty(R), error('ev_run_study: every case of %s failed.', id); end
W = W(1:numel(R));
save(fullfile(outdir, [id '.mat']), 'R', 'W', '-v7');
ev_write_csv(fullfile(outdir, [id '.csv']), R);
end
