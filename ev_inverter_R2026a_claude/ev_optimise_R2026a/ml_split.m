function [itr, ite, fold] = ml_split(cfg, D)
%ML_SPLIT  Hold-out test set and cross-validation folds (by design).
%   All operating points of a design stay on the same side of the split.
rng(cfg.seed + 100 + D.Vdc/400, 'twister');
ok = find(D.done);
ok = ok(randperm(numel(ok)));
nte = max(1, round(cfg.test_frac*numel(ok)));
ite = ok(1:nte);  itr = ok(nte+1:end);
fold = mod((0:numel(itr)-1).', cfg.kfold) + 1;
end
