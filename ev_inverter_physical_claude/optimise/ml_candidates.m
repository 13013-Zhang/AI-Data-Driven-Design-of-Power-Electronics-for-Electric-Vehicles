function C = ml_candidates(cfg)
%ML_CANDIDATES  List of surrogate model configurations compared by CV.
C = struct('family', {}, 'label', {}, 'kernel', {}, 'layers', {}, 'lambda', {});
for i = 1:numel(cfg.gpr_kernels)
    C(end+1) = struct('family', 'GPR', 'label', cfg.gpr_kernels{i}, ...
        'kernel', cfg.gpr_kernels{i}, 'layers', [], 'lambda', 0); %#ok<AGROW>
end
for i = 1:numel(cfg.ann_layers)
    for j = 1:numel(cfg.ann_lambda)
        L = cfg.ann_layers{i};
        lab = sprintf('tanh %s lambda=%g', strrep(num2str(L), '  ', '-'), cfg.ann_lambda(j));
        C(end+1) = struct('family', 'ANN', 'label', lab, 'kernel', '', ...
            'layers', L, 'lambda', cfg.ann_lambda(j)); %#ok<AGROW>
    end
end
end
