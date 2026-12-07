function M = ml_train(cfg, D)
%ML_TRAIN  Select and test one surrogate per output and operating point.
%   Selection uses cross-validation on the training set only. The hold-out
%   test set is used once, to report errors.
[names, logoff] = ml_outputs();
n_out = numel(names);  n_op = numel(cfg.op_speed);
[itr, ite, fold] = ml_split(cfg, D);
if numel(itr) < 2*cfg.kfold, error('ml_train: only %d training designs.', numel(itr)); end
F = ml_features(D.X);
C = ml_candidates(cfg);
M.Vdc = D.Vdc;  M.itr = itr;  M.ite = ite;
M.best = cell(1, n_out*n_op);  M.cv_rmse = zeros(1, n_out*n_op);
R = [];  t0 = tic;
for col = 1:n_out*n_op
    i = mod(col-1, n_out) + 1;  j = floor((col-1)/n_out) + 1;
    y = D.Y(:,col);
    cv = inf(numel(C),1);  rows = cell(numel(C),1);  mods = cell(numel(C),1);
    for q = 1:numel(C)
        e = zeros(numel(itr),1);  t1 = tic;
        for f = 1:cfg.kfold
            a = itr(fold ~= f);  b = itr(fold == f);
            m = ml_fit_one(F(a,:), y(a), C(q), logoff(i), cfg);
            e(fold == f) = ml_predict_one(m, F(b,:)) - y(b);
        end
        cv(q) = sqrt(mean(e.^2));
        m = ml_fit_one(F(itr,:), y(itr), C(q), logoff(i), cfg);
        tfit = toc(t1);
        etr = ml_predict_one(m, F(itr,:)) - y(itr);
        t2 = tic;  yh = ml_predict_one(m, F(ite,:));  tp = toc(t2);
        ete = yh - y(ite);
        ss = sum((y(ite) - mean(y(ite))).^2);
        rows{q} = struct('Vdc', D.Vdc, 'operating_point', cfg.op_name{j}, ...
            'output', names{i}, 'family', C(q).family, 'config', C(q).label, ...
            'cv_rmse', cv(q), 'train_rmse', sqrt(mean(etr.^2)), ...
            'test_rmse', sqrt(mean(ete.^2)), 'test_mae', mean(abs(ete)), ...
            'test_max_abs', max(abs(ete)), 'test_R2', 1 - sum(ete.^2)/max(ss, eps), ...
            'best_in_family', 0, 'selected', 0, 'fit_time_s', tfit, ...
            'pred_us_per_design', 1e6*tp/numel(ite));
        mods{q} = m;
    end
    for fam = {'GPR','ANN'}
        q = find(strcmp({C.family}, fam{1}));
        if isempty(q), continue; end
        [~, b] = min(cv(q));  rows{q(b)}.best_in_family = 1;
    end
    [~, b] = min(cv);
    rows{b}.selected = 1;
    M.best{col} = mods{b};  M.cv_rmse(col) = cv(b);
    for q = 1:numel(C)
        if isempty(R), R = rows{q}; else, R(end+1) = rows{q}; end %#ok<AGROW>
    end
    fprintf('%d V  %-6s %-11s -> %s %-26s CV RMSE %.3g, test R2 %.4f\n', D.Vdc, ...
        cfg.op_name{j}, names{i}, rows{b}.family, rows{b}.config, cv(b), rows{b}.test_R2);
end
M.table = R;  M.train_time_s = toc(t0);
ev_write_csv(fullfile(cfg.outdir, sprintf('surrogate_metrics_%d.csv', D.Vdc)), R);
save(fullfile(cfg.outdir, sprintf('surrogates_%d.mat', D.Vdc)), 'M');
end
