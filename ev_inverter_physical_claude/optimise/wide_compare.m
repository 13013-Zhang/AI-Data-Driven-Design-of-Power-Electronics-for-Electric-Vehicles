function wide_compare(cfg)
%WIDE_COMPARE  Verified (simulated) feasible designs: 40 K/kW against wide range.
if nargin < 1, cfg = wide_config(); end
R = [];
for Vdc = cfg.platforms
    a = load(fullfile(cfg.srcdir, sprintf('verification_%d.mat', Vdc)));
    b = load(fullfile(cfg.outdir, sprintf('verification_%d.mat', Vdc)));
    S = {a.V, b.V};  label = {'Rhs up to 40', 'wide Rhs'};
    all_obj = [a.V.obj_sim(a.V.feasible,:); b.V.obj_sim(b.V.feasible,:)];
    lo = min(all_obj,[],1);  hi = max(all_obj,[],1);
    hi = hi + 0.1*max(hi - lo, eps);            % same box for both sets
    for k = 1:2
        V = S{k};  ok = V.feasible;
        obj = V.obj_sim(ok,:);  X = V.X(ok,:);
        r = struct('Vdc', Vdc, 'set', label{k}, 'verified', numel(ok), ...
            'feasible', nnz(ok), 'hypervolume', ml_hypervolume(obj, lo, hi), ...
            'min_volume_cm3', min(obj(:,2)), 'min_cost_USD', min(obj(:,3)), ...
            'max_eta_pct', 100 - min(obj(:,1)), 'SiC_pct', 100*mean(X(:,5) == 2), ...
            'Rhs_median', median(X(:,3)), 'Rhs_above_40', nnz(X(:,3) > 40), ...
            'max_Rhs', max(X(:,3)));
        if isempty(R), R = r; else, R(end+1) = r; end %#ok<AGROW>
    end
end
ev_write_csv(fullfile(cfg.outdir, 'compare_wide.csv'), R);
disp(struct2table(R));
end
