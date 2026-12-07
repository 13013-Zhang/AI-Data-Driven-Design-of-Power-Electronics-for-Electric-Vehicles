function L = ml_learning_curve(cfg, D, M)
%ML_LEARNING_CURVE  Test error against training-set size (loss and Tj, peak point).
[names, logoff] = ml_outputs();
n_out = numel(names);  n_op = numel(cfg.op_speed);
F = ml_features(D.X);
C = ml_candidates(cfg);
frac = [0.25 0.5 0.75 1];
L = [];
for i = 1:2
    col = (n_op-1)*n_out + i;
    y = D.Y(:,col);
    for fam = {'GPR','ANN'}
        sel = find(strcmp({M.table.family}, fam{1}) & [M.table.best_in_family] == 1 & ...
            strcmp({M.table.output}, names{i}) & ...
            strcmp({M.table.operating_point}, cfg.op_name{n_op}));
        if isempty(sel), continue; end
        q = find(strcmp({C.label}, M.table(sel).config) & strcmp({C.family}, fam{1}), 1);
        for f = frac
            a = M.itr(1:max(8, round(f*numel(M.itr))));
            m = ml_fit_one(F(a,:), y(a), C(q), logoff(i), cfg);
            e = ml_predict_one(m, F(M.ite,:)) - y(M.ite);
            r = struct('Vdc', D.Vdc, 'output', names{i}, 'family', fam{1}, ...
                'n_train', numel(a), 'test_rmse', sqrt(mean(e.^2)));
            if isempty(L), L = r; else, L(end+1) = r; end %#ok<AGROW>
        end
    end
end
ev_write_csv(fullfile(cfg.outdir, sprintf('learning_curve_%d.csv', D.Vdc)), L);
end
