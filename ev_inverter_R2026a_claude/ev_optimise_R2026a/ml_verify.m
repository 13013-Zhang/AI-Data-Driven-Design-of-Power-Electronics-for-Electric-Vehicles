function V = ml_verify(cfg, D, M, O)
%ML_VERIFY  Re-simulate selected Pareto designs and compare with the data set.
idx = ml_select(O.obj, cfg.n_verify);
n = numel(idx);
X = O.X(idx,:);
ny = size(O.Y,2);
file = fullfile(cfg.outdir, sprintf('verification_%d.mat', D.Vdc));
Ys = nan(n,ny);  tm = zeros(n,1);  ns = zeros(n,1);
if exist(file, 'file')                       % resume if the same designs
    s = load(file);
    if isequal(s.V.X, X), Ys = s.V.Y_sim; tm = s.V.time_each; ns = s.V.nsim_each; end
end
for k = 1:n
    if all(isnan(Ys(k,:)))
        fprintf('%d V  verification %d/%d ...\n', D.Vdc, k, n);
        [Ys(k,:), info] = ml_eval_design(cfg, D.Vdc, X(k,:));
        tm(k) = info.time_s;  ns(k) = info.n_sim;
        V = struct('X', X, 'Y_sim', Ys, 'time_each', tm, 'nsim_each', ns);
        save(file, 'V', '-v7');
    end
end
Yp = O.Y(idx,:);
[op, ~, zp] = ml_assess(cfg, D.Vdc, X, Yp);
[os, gs, zs] = ml_assess(cfg, D.Vdc, X, Ys);
feas = all(gs <= 0, 2);
% direct-simulation baseline: non-dominated feasible designs of the data set
Xd = D.X(D.done,:);
[od, gd] = ml_assess(cfg, D.Vdc, Xd, D.Y(D.done,:));
fd = all(gd <= 0, 2);
od = od(fd,:);  od = od(ml_pareto(od),:);
ov = os(feas,:);
all_obj = [od; ov];
if isempty(all_obj), error('ml_verify: no feasible simulated design at all.'); end
lo = min(all_obj,[],1);  hi = max(all_obj,[],1);
hi = hi + 0.1*max(hi - lo, eps);
S.Vdc = D.Vdc;
S.designs_in_dataset   = nnz(D.done);
S.dataset_feasible     = nnz(fd);
S.dataset_front_size   = size(od,1);
S.predicted_front_size = size(O.X,1);
S.verified             = n;
S.verified_feasible    = nnz(feas);
S.violate_Tj      = nnz(gs(:,1) > 0);
S.violate_ripple  = nnz(gs(:,2) > 0);
S.violate_Icap    = nnz(gs(:,3) > 0);
S.violate_torque  = nnz(gs(:,4) > 0);
S.violate_THD     = nnz(gs(:,5) > 0);
S.eta_err_mean_pts = mean(abs(zp.eta - zs.eta));
S.eta_err_max_pts  = max(abs(zp.eta - zs.eta));
S.loss_err_mean_pct = 100*mean(abs(op(:,1) - os(:,1))./os(:,1));
S.Tj_err_mean_K     = mean(abs(zp.Tj - zs.Tj));
S.Tj_err_max_K      = max(abs(zp.Tj - zs.Tj));
S.ripple_err_mean_pts = mean(abs(zp.ripple_pct - zs.ripple_pct));
S.Icap_err_mean_A     = mean(abs(zp.Icap - zs.Icap));
S.hv_dataset   = ml_hypervolume(od, lo, hi);
S.hv_surrogate = ml_hypervolume(ov, lo, hi);
S.hv_combined  = ml_hypervolume([od; ov], lo, hi);
S.dataset_front_dominated_pct  = 100*frac_dominated(od, ov);
S.verified_dominated_by_data_pct = 100*frac_dominated(ov, od);
S.sim_calls_dataset = sum(D.n_sim);
S.sim_calls_verify  = sum(ns);
S.time_dataset_s    = sum(D.time_s);
S.time_training_s   = M.train_time_s;
S.time_optimise_s   = O.time_s;
S.time_verify_s     = sum(tm);
S.surrogate_evals   = O.n_eval;
S.direct_sim_estimate_h = O.n_eval*mean(D.time_s(D.done))/3600;
ml_write_designs(fullfile(cfg.outdir, sprintf('pareto_verified_%d.csv', D.Vdc)), cfg, D.Vdc, X, Ys);
ev_write_csv(fullfile(cfg.outdir, sprintf('summary_%d.csv', D.Vdc)), S);
V = struct('X', X, 'Y_sim', Ys, 'time_each', tm, 'nsim_each', ns, ...
    'obj_pred', op, 'obj_sim', os, 'feasible', feas, 'obj_data', od, 'summary', S);
save(file, 'V', '-v7');
end
function f = frac_dominated(A, B)
% share of rows of A that are dominated by at least one row of B
if isempty(A), f = 0; return; end
n = 0;
for i = 1:size(A,1)
    a = repmat(A(i,:), size(B,1), 1);
    n = n + any(all(B <= a, 2) & any(B < a, 2));
end
f = n/size(A,1);
end
