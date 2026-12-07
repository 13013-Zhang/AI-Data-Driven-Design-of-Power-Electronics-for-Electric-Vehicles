function T = sens_run()
%SENS_RUN  One-at-a-time sensitivity of the optimisation to assumptions.
%   Reuses the data sets and surrogates in results_ml (nothing is simulated
%   or retrained). Prices, operating-point weights and design limits are
%   changed one at a time and the Pareto set is searched again.
%   Output: results_sens/sensitivity.csv. Restartable.
src = 'results_ml';  out = 'results_sens';
if ~exist(out,'dir'), mkdir(out); end
sc = sens_scenarios();
T = [];
for Vdc = [400 800]
    a = load(fullfile(src, sprintf('data_%d.mat', Vdc)));
    b = load(fullfile(src, sprintf('surrogates_%d.mat', Vdc)));
    D = a.D;  M = b.M;
    base_X = [];
    for s = 1:numel(sc)
        file = fullfile(out, sprintf('opt_%d_%02d.mat', Vdc, s));
        cfg = sens_config(sc(s));
        if exist(file,'file')
            L = load(file);  X = L.X;  obj = L.obj;
        else
            fprintf('%d V  scenario %d/%d  %s ...\n', Vdc, s, numel(sc), sc(s).name);
            [X, obj] = sens_optimise(cfg, M, sc(s).price);
            save(file, 'X', 'obj', '-v7');
        end
        if s == 1, base_X = X; check_baseline(src, Vdc, size(X,1)); end
        row = summarise(cfg, sc(s), Vdc, D, M, X, obj, base_X);
        if isempty(T), T = row; else, T(end+1) = row; end %#ok<AGROW>
        ev_write_csv(fullfile(out, 'sensitivity.csv'), T);
    end
end
fprintf('\nDone: %s\n', fullfile(out, 'sensitivity.csv'));
end

function check_baseline(src, Vdc, n)
f = fullfile(src, sprintf('pareto_predicted_%d.csv', Vdc));
fid = fopen(f);  if fid < 0, return, end
m = -1;
while ischar(fgetl(fid)), m = m + 1; end
fclose(fid);
fprintf('%d V baseline front: %d designs (stored result: %d).\n', Vdc, n, m);
if n ~= m
    fprintf('   NOTE: differs from the stored result; check k_margin / versions.\n');
end
end

function [X, obj] = sens_optimise(cfg, M, price)
% same search as ml_optimise, with price factors, writing nothing
ip = 1 + (M.Vdc == 800);
margin = cfg.k_margin*M.cv_rmse;
opts = optimoptions('gamultiobj', 'PopulationSize', cfg.pop, ...
    'MaxGenerations', cfg.gens, 'UseVectorized', true, 'Display', 'off', ...
    'ParetoFraction', 0.5);
X = zeros(0,5);
for dev = 1:numel(cfg.devices)
    for md = 1:numel(cfg.mods)
        rng(cfg.seed + 10*dev + md, 'twister');
        lb = [cfg.fsw_kHz(dev,1), cfg.Ncap(ip,1) - 0.49, cfg.Rhs(1)];
        ub = [cfg.fsw_kHz(dev,2), cfg.Ncap(ip,2) + 0.49, cfg.Rhs(2)];
        full = @(v) [v(:,1), round(v(:,2)), v(:,3), ...
                     md*ones(size(v,1),1), dev*ones(size(v,1),1)];
        fun = @(v) pick_obj(cfg, M, full(v), margin, price);
        con = @(v) pick_con(cfg, M, full(v), margin, price);
        v = gamultiobj(fun, 3, [], [], [], [], lb, ub, con, opts);
        if ~isempty(v), X = [X; full(v)]; end %#ok<AGROW>
    end
end
[obj, g] = sens_assess(cfg, M.Vdc, X, ml_predict_all(M, X), margin, price);
feas = all(g <= 1e-3, 2);
X = X(feas,:);  obj = obj(feas,:);
if isempty(X), return, end
keep = ml_pareto(obj);
X = X(keep,:);  obj = obj(keep,:);
end

function f = pick_obj(cfg, M, X, margin, price)
f = sens_assess(cfg, M.Vdc, X, ml_predict_all(M, X), margin, price);
end

function [c, ceq] = pick_con(cfg, M, X, margin, price)
[~, c] = sens_assess(cfg, M.Vdc, X, ml_predict_all(M, X), margin, price);
ceq = [];
end

function row = summarise(cfg, sc, Vdc, D, M, X, obj, base_X)
margin = cfg.k_margin*M.cv_rmse;
% simulated data set only (independent of surrogate error)
Xd = D.X(D.done,:);
[od, gd] = sens_assess(cfg, Vdc, Xd, D.Y(D.done,:), [], sc.price);
fd = all(gd <= 0, 2);
row.Vdc = Vdc;  row.scenario = sc.name;
row.data_feasible = nnz(fd);
row.data_front_SiC_pct = NaN;
if any(fd)
    Xf = Xd(fd,:);  k = ml_pareto(od(fd,:));
    row.data_front_SiC_pct = 100*mean(Xf(k,5) == 2);
end
% how many baseline Pareto designs survive under the changed assumption
[ob, gb] = sens_assess(cfg, Vdc, base_X, ml_predict_all(M, base_X), margin, sc.price);
fb = all(gb <= 1e-3, 2);
row.base_front_feasible_pct = 100*mean(fb);
% new front
n = size(X,1);
row.front_size = n;
nanf = {'front_SiC_pct','fsw_median_kHz','Ncap_median','Rhs_median'};
for k = 1:numel(nanf), row.(nanf{k}) = NaN; end
row.top_PWM = '-';
tags = {'eff','vol','cost','mid'};
for k = 1:4
    t = tags{k};
    row.([t '_eta_pct']) = NaN;  row.([t '_vol_cm3']) = NaN;
    row.([t '_cost_USD']) = NaN;  row.([t '_design']) = '-';
end
if n == 0, return, end
row.front_SiC_pct = 100*mean(X(:,5) == 2);
row.fsw_median_kHz = median(X(:,1));
row.Ncap_median = median(round(X(:,2)));
row.Rhs_median = median(X(:,3));
row.top_PWM = cfg.mods{mode(round(X(:,4)))};
span = max(obj,[],1) - min(obj,[],1);  span(span == 0) = 1;
P = (obj - repmat(min(obj,[],1), n, 1))./repmat(span, n, 1);
[~, i1] = min(obj(:,1));  [~, i2] = min(obj(:,2));  [~, i3] = min(obj(:,3));
[~, i4] = min(sum(P.^2, 2));                 % closest to the ideal point
pick = [i1 i2 i3 i4];
for k = 1:4
    t = tags{k};  i = pick(k);
    row.([t '_eta_pct']) = 100 - obj(i,1);
    row.([t '_vol_cm3']) = obj(i,2);
    row.([t '_cost_USD']) = obj(i,3);
    row.([t '_design']) = sprintf('%s %s %.1f kHz N=%d R=%.1f', cfg.devices{X(i,5)}, ...
        cfg.mods{X(i,4)}, X(i,1), round(X(i,2)), X(i,3));
end
end
