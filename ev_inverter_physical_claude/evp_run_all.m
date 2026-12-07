function evp_run_all(mode, use_parallel, studies)
%EVP_RUN_ALL  All 170 phase-1 cases on the physical model, restartable.
%   evp_run_all                 same settings as phase 1 (very long)
%   evp_run_all('fast')         100 ns step, 2 measured periods
%   evp_run_all('fast', true)   parfor (needs Parallel Computing Toolbox)
%   evp_run_all('fast', false, {'S1_validation','S2_modulation'})
%   Every case is saved as soon as it finishes. Stop with Ctrl+C and run the
%   same command again to continue. Both models must already be built.
if nargin < 1 || isempty(mode), mode = 'full'; end
if nargin < 2 || isempty(use_parallel), use_parallel = false; end
if nargin < 3 || isempty(studies)
    studies = {'S1_validation','S2_modulation','S3_fsw','S4_loadmap', ...
               'S5_dcutil','S6_cdc','S7_deadtime','S8_transient'};
end
switch lower(mode)
    case 'full', extra = {};                                outdir = 'results_physical';
    case 'fast', extra = {'dt_target',100e-9, 'n_meas',2};  outdir = 'results_physical_fast';
    otherwise, error('mode must be ''full'' or ''fast''.');
end
casedir = fullfile(outdir, 'cases');
if ~exist(casedir, 'dir'), mkdir(casedir); end
here = fileparts(mfilename('fullpath'));
for d = {'SIC','IGBT'}
    if exist(fullfile(here, ['evp_inverter_' d{1} '.slx']), 'file') == 0
        error('Run evp_build_model(''SiC'') and evp_build_model(''IGBT'') first.');
    end
end

% job list: every case of every study
J = struct('id',{}, 'k',{}, 'c',{}, 'file',{});
for s = 1:numel(studies)
    cases = ev_study(studies{s}, false);
    for k = 1:numel(cases)
        c = cases{k};
        for e = 1:2:numel(extra), c.(extra{e}) = extra{e+1}; end
        J(end+1) = struct('id',studies{s}, 'k',k, 'c',c, ...
            'file', fullfile(pwd, casedir, sprintf('%s_%02d.mat', studies{s}, k))); %#ok<AGROW>
    end
end
todo = J(arrayfun(@(j) exist(j.file, 'file') == 0, J));
fprintf('%d cases in total, %d already done, %d to run (%s mode).\n', ...
    numel(J), numel(J) - numel(todo), numel(todo), mode);

t0 = tic;
if use_parallel && ~isempty(todo)
    parfor n = 1:numel(todo)
        worker_setup(here);
        run_one(todo(n), n, numel(todo));
    end
else
    for n = 1:numel(todo)
        run_one(todo(n), n, numel(todo));
        left = toc(t0)/n*(numel(todo) - n)/3600;
        fprintf('   elapsed %.1f h, roughly %.1f h left\n', toc(t0)/3600, left);
    end
end

% collect into the same <study>.mat / .csv layout as phase 1
for s = 1:numel(studies)
    mine = J(strcmp({J.id}, studies{s}));
    R = [];  W = {};
    for n = 1:numel(mine)
        if exist(mine(n).file, 'file') == 0, continue, end
        L = load(mine(n).file);
        if isempty(R), R = L.r; else, R(end+1) = L.r; end %#ok<AGROW>
        W{end+1,1} = L.w; %#ok<AGROW>
    end
    if isempty(R), continue, end
    save(fullfile(outdir, [studies{s} '.mat']), 'R', 'W', '-v7');
    ev_write_csv(fullfile(outdir, [studies{s} '.csv']), R);
    fprintf('%s: %d of %d cases collected\n', studies{s}, numel(R), numel(mine));
end
end

function run_one(job, n, total)
c = job.c;
fprintf('[%d/%d] %s #%d  %s ...\n', n, total, job.id, job.k, ev_label(c));
t1 = tic;
try
    [r, w, S] = evp_run_case(c);
    if strcmp(job.id, 'S1_validation')
        a = ev_analytic(S, r);
        Pc = r.P_cond_T_W + r.P_cond_D_W;  Ps = r.P_sw_T_W + r.P_sw_D_W;
        r.an_P_cond_W = a.P_cond_W;  r.err_cond_pct = 100*(Pc - a.P_cond_W)/a.P_cond_W;
        r.an_P_sw_W   = a.P_sw_W;    r.err_sw_pct   = 100*(Ps - a.P_sw_W)/a.P_sw_W;
        r.an_I_cap_A  = a.I_cap_rms_A;
        r.err_icap_pct = 100*(r.I_cap_rms_A - a.I_cap_rms_A)/a.I_cap_rms_A;
    end
    if ~any(strcmp(job.id, {'S2_modulation','S8_transient'})), w = []; end
    save_case(job.file, r, w);
    fprintf('   [%d/%d] eta = %.2f %%, THD = %.2f %%, Tj = %.0f C (%.1f min)\n', ...
        n, total, r.eta_pct, r.THD_i_pct, r.Tj_T_C, toc(t1)/60);
catch err
    fprintf('   [%d/%d] FAILED: %s\n', n, total, err.message);
end
end

function save_case(file, r, w)
save(file, 'r', 'w', '-v7');
end

function worker_setup(here)
% each worker gets its own build folder so that caches do not collide
persistent done
if isempty(done)
    addpath(here);
    d = tempname;  mkdir(d);
    Simulink.fileGenControl('set', 'CacheFolder', d, 'CodeGenFolder', d, 'createDir', true);
    done = true;
end
end
