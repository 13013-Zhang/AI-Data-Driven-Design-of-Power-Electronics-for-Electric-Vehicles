function D = wide_data(cfg, Vdc)
%WIDE_DATA  Old data set plus new designs above 40 K/kW. Restartable.
if ~exist(cfg.outdir, 'dir'), mkdir(cfg.outdir); end
old = load(fullfile(cfg.srcdir, sprintf('data_%d.mat', Vdc)));
old = old.D;
settings = [cfg.dt_target, cfg.n_tj, cfg.tj_tol, cfg.op_speed, cfg.op_torque, ...
            double(strcmpi(cfg.engine, 'simulink'))];
if ~isequal(old.settings, settings)
    error('The data in %s were made with other simulation settings.', cfg.srcdir);
end
Xn = new_samples(cfg, Vdc);
X = [old.X; Xn];
file = fullfile(cfg.outdir, sprintf('data_%d.mat', Vdc));
if exist(file, 'file')
    s = load(file);  D = s.D;
    if ~isequal(size(D.X), size(X)) || max(abs(D.X(:) - X(:))) > 1e-9
        error('%s was made with different settings. Delete %s.', file, cfg.outdir);
    end
else
    n = size(Xn,1);
    D = old;
    D.X = X;
    D.Y = [old.Y; nan(n, size(old.Y,2))];
    D.done = [old.done; false(n,1)];
    D.time_s = [old.time_s; zeros(n,1)];
    D.n_sim = [old.n_sim; zeros(n,1)];
    D.message = [old.message(:); cell(n,1)];
end
n0 = size(old.X,1);
todo = find(~D.done);  todo = todo(todo > n0);
first = true;
for i = 1:numel(todo)
    k = todo(i);
    try
        [D.Y(k,:), info] = ml_eval_design(cfg, Vdc, X(k,:));
        D.time_s(k) = info.time_s;  D.n_sim(k) = info.n_sim;  D.done(k) = true;
        first = false;
    catch err
        D.message{k} = err.message;
        fprintf('Design %d FAILED: %s\n', k, err.message);
        if first && i <= 3, rethrow(err); end
    end
    save(file, 'D', '-v7');
    t = D.time_s(n0+1:end);  t = t(t > 0);
    fprintf('%d V  new design %d/%d  (about %.0f min left)\n', Vdc, k - n0, ...
        size(Xn,1), (numel(todo) - i)*mean(t)/60);
end
save(file, 'D', '-v7');
ml_write_data_csv(fullfile(cfg.outdir, sprintf('data_%d.csv', Vdc)), cfg, D);
end

function X = new_samples(cfg, Vdc)
% Latin hypercube as in ml_sample, with Rhs between 40 and the device bound
ip = 1 + (Vdc == 800);
rng(cfg.seed + 200 + ip, 'twister');
X = zeros(0,5);
for dev = 1:numel(cfg.devices)
    n = cfg.n_new(dev);
    for md = 1:numel(cfg.mods)
        U = zeros(n,3);
        for j = 1:3, U(:,j) = (randperm(n).' - rand(n,1))/n; end
        fsw = cfg.fsw_kHz(dev,1) + U(:,1)*diff(cfg.fsw_kHz(dev,:));
        N = floor(cfg.Ncap(ip,1) + U(:,2)*(diff(cfg.Ncap(ip,:)) + 1));
        R = 40 + U(:,3)*(cfg.Rhs_max(dev) - 40);
        X = [X; fsw, N, R, md*ones(n,1), dev*ones(n,1)]; %#ok<AGROW>
    end
end
X = X(randperm(size(X,1)),:);
end
