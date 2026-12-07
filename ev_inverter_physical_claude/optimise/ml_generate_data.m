function D = ml_generate_data(cfg, Vdc)
%ML_GENERATE_DATA  Build (or resume) the simulation data set of one platform.
%   The file is saved after every design, so the run can be stopped with
%   Ctrl+C and started again later.
if ~exist(cfg.outdir, 'dir'), mkdir(cfg.outdir); end
file = fullfile(cfg.outdir, sprintf('data_%d.mat', Vdc));
X = ml_sample(cfg, Vdc);
n = size(X,1);
ny = numel(ml_outputs())*numel(cfg.op_speed);
settings = ml_settings(cfg);
if exist(file, 'file')
    s = load(file);  D = s.D;
    if ~isequal(size(D.X), size(X)) || max(abs(D.X(:) - X(:))) > 1e-9 || ...
            ~isequal(D.settings, settings)
        error(['%s was made with different settings. Rename or delete that ' ...
               'folder, or restore ml_config.'], file);
    end
else
    D = struct('Vdc', Vdc, 'X', X, 'Y', nan(n,ny), 'done', false(n,1), ...
               'time_s', zeros(n,1), 'n_sim', zeros(n,1), 'settings', settings);
    D.message = cell(n,1);
end
todo = find(~D.done);
for i = 1:numel(todo)
    k = todo(i);
    try
        [D.Y(k,:), info] = ml_eval_design(cfg, Vdc, X(k,:));
        D.time_s(k) = info.time_s;  D.n_sim(k) = info.n_sim;  D.done(k) = true;
    catch err
        D.message{k} = err.message;
        fprintf('Design %d FAILED: %s\n', k, err.message);
        if i <= 3 && ~any(D.done), rethrow(err); end   % set-up problem: stop at once
    end
    save(file, 'D', '-v7');
    left = (numel(todo) - i)*mean(D.time_s(D.done))/60;
    fprintf('%d V  %d/%d  %.1f s  (about %.0f min left)\n', Vdc, k, n, D.time_s(k), left);
end
ml_write_data_csv(fullfile(cfg.outdir, sprintf('data_%d.csv', Vdc)), cfg, D);
end
function s = ml_settings(cfg)
s = [cfg.dt_target, cfg.n_tj, cfg.tj_tol, cfg.op_speed, cfg.op_torque, ...
     double(strcmpi(cfg.engine, 'simulink'))];
end
