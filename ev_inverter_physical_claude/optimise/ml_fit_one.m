function mdl = ml_fit_one(F, y, cand, logoff, cfg)
%ML_FIT_ONE  Fit one surrogate (GPR or ANN) with target transformation.
if ~isnan(logoff), z = log(max(y - logoff, 1e-6)); else, z = y; end
mdl.logoff = logoff;
mdl.mu = mean(z);  mdl.sd = std(z);
if ~(mdl.sd > 0), mdl.sd = 1; end
z = (z - mdl.mu)/mdl.sd;
if strcmp(cand.family, 'GPR')
    mdl.obj = fitrgp(F, z, 'KernelFunction', cand.kernel, ...
        'BasisFunction', 'constant', 'Standardize', true);
else
    rng(cfg.seed, 'twister');
    mdl.obj = fitrnet(F, z, 'LayerSizes', cand.layers, 'Lambda', cand.lambda, ...
        'Activations', 'tanh', 'Standardize', true, 'IterationLimit', cfg.ann_iter);
end
mdl.obj = compact(mdl.obj);
end
