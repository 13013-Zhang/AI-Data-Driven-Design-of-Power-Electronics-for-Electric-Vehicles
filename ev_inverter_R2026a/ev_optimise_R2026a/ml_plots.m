function ml_plots(cfg, D, M, L, O, V)
%ML_PLOTS  Report figures of one platform (PNG, 300 dpi).
[names, ~] = ml_outputs();
n_out = numel(names);  n_op = numel(cfg.op_speed);
tag = sprintf('%d', D.Vdc);
lbl = {'Loss (W)','T_j (\circC)','Ripple (V_{pp})','I_{cap} (A rms)','THD (%)','Torque error (%)'};
% M1: parity plots on the hold-out set, peak operating point
Yp = ml_predict_all(M, D.X(M.ite,:));
f = figure('Position', [80 80 1100 650]);
for i = 1:n_out
    col = (n_op-1)*n_out + i;
    subplot(2,3,i);
    y = D.Y(M.ite,col);  yh = Yp(:,col);
    plot(y, yh, 'o', 'MarkerSize', 4); hold on
    a = [min([y; yh]) max([y; yh])];  plot(a, a, 'k--'); grid on; axis tight
    xlabel(['Simulated ' lbl{i}]); ylabel('Predicted');
end
save_fig(f, cfg, ['M1_parity_' tag]);
% M2: GPR against ANN, test error relative to the spread of each output
T = M.table;
val = nan(n_out, 2);
fam = {'GPR','ANN'};
for i = 1:n_out
    for j = 1:2
        s = strcmp({T.output}, names{i}) & strcmp({T.family}, fam{j}) & [T.best_in_family] == 1;
        if any(s), val(i,j) = mean(1 - [T(s).test_R2]); end
    end
end
f = figure('Position', [80 80 800 420]);
bar(max(val, 1e-6)); set(gca, 'YScale', 'log', 'XTick', 1:n_out, 'XTickLabel', ...
    {'Loss','Tj','Ripple','Icap','THD','Torque err'});
ylabel('1 - R^2 on test set (mean of operating points)'); legend(fam, 'Location', 'northeastoutside'); grid on
save_fig(f, cfg, ['M2_gpr_vs_ann_' tag]);
% M3: learning curves
f = figure('Position', [80 80 900 380]);
for i = 1:2
    subplot(1,2,i); hold on; grid on
    for j = 1:2
        s = strcmp({L.output}, names{i}) & strcmp({L.family}, fam{j});
        if any(s), plot([L(s).n_train], [L(s).test_rmse], '-o'); end
    end
    xlabel('Training designs'); ylabel(['Test RMSE, ' lbl{i}]); legend(fam);
end
save_fig(f, cfg, ['M3_learning_curve_' tag]);
% M4: Pareto sets
f = figure('Position', [80 80 1150 380]);
pairs = [2 1; 3 1; 2 3];
ax = {'100 - weighted efficiency (%)','Volume (cm^3)','Cost (USD)'};
for p = 1:3
    subplot(1,3,p); hold on; grid on
    a = pairs(p,1);  b = pairs(p,2);
    plot(O.obj(:,a), O.obj(:,b), '.', 'Color', [0.7 0.7 0.7]);
    plot(V.obj_data(:,a), V.obj_data(:,b), 'ks', 'MarkerSize', 4);
    % NaN keeps the legend entry when a group is empty
    ok = V.feasible;
    plot([V.obj_sim(ok,a); NaN],  [V.obj_sim(ok,b); NaN],  'bo', 'MarkerSize', 5);
    plot([V.obj_sim(~ok,a); NaN], [V.obj_sim(~ok,b); NaN], 'rx', 'MarkerSize', 7);
    xlabel(ax{a}); ylabel(ax{b});
end
legend({'Surrogate front (predicted)', 'Data-set front (simulated)', ...
    'Verified, feasible', 'Verified, violates limit'}, 'Location', 'best');
save_fig(f, cfg, ['M4_pareto_' tag]);
end
function save_fig(f, cfg, name)
set(f, 'PaperPositionMode', 'auto');
print(f, fullfile(cfg.outdir, [name '.png']), '-dpng', '-r300');
end
