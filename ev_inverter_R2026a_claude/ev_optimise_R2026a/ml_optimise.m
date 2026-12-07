function O = ml_optimise(cfg, M)
%ML_OPTIMISE  Multi-objective search on the surrogates with gamultiobj
%   (elitist genetic algorithm, a variant of NSGA-II). One run per
%   (device, modulation) pair avoids treating these categories as numbers;
%   the fronts are then merged.
ip = 1 + (M.Vdc == 800);
margin = cfg.k_margin*M.cv_rmse;
opts = optimoptions('gamultiobj', 'PopulationSize', cfg.pop, ...
    'MaxGenerations', cfg.gens, 'UseVectorized', true, 'Display', 'off', ...
    'ParetoFraction', 0.5);
X = zeros(0,5);  n_eval = 0;  t0 = tic;
for dev = 1:numel(cfg.devices)
    for md = 1:numel(cfg.mods)
        rng(cfg.seed + 10*dev + md, 'twister');
        lb = [cfg.fsw_kHz(dev,1), cfg.Ncap(ip,1) - 0.49, cfg.Rhs(1)];
        ub = [cfg.fsw_kHz(dev,2), cfg.Ncap(ip,2) + 0.49, cfg.Rhs(2)];
        full = @(v) [v(:,1), round(v(:,2)), v(:,3), ...
                     md*ones(size(v,1),1), dev*ones(size(v,1),1)];
        fun = @(v) pick_obj(cfg, M, full(v), margin);
        con = @(v) pick_con(cfg, M, full(v), margin);
        [v, ~, ~, out] = gamultiobj(fun, 3, [], [], [], [], lb, ub, con, opts);
        X = [X; full(v)]; %#ok<AGROW>
        n_eval = n_eval + out.funccount;
        fprintf('%d V  %-4s %-8s: %d points\n', M.Vdc, cfg.devices{dev}, cfg.mods{md}, size(v,1));
    end
end
Y = ml_predict_all(M, X);
[obj, g] = ml_assess(cfg, M.Vdc, X, Y, margin);
feas = all(g <= 1e-3, 2);
X = X(feas,:);  obj = obj(feas,:);
if isempty(X), error('ml_optimise: no feasible design found. Check the limits in ml_config.'); end
keep = ml_pareto(obj);
O.Vdc = M.Vdc;  O.X = X(keep,:);  O.obj = obj(keep,:);
O.Y = ml_predict_all(M, O.X);
O.margin = margin;  O.n_eval = n_eval;  O.time_s = toc(t0);
ml_write_designs(fullfile(cfg.outdir, sprintf('pareto_predicted_%d.csv', M.Vdc)), cfg, M.Vdc, O.X, O.Y);
save(fullfile(cfg.outdir, sprintf('optimisation_%d.mat', M.Vdc)), 'O', '-v7');
end
function f = pick_obj(cfg, M, X, margin)
f = ml_assess(cfg, M.Vdc, X, ml_predict_all(M, X), margin);
end
function [c, ceq] = pick_con(cfg, M, X, margin)
[~, c] = ml_assess(cfg, M.Vdc, X, ml_predict_all(M, X), margin);
ceq = [];
end
