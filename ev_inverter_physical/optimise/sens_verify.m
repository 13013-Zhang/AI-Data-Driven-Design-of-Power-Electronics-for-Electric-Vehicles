function V = sens_verify(n_each)
%SENS_VERIFY  Optional: re-simulate a few Pareto designs of every scenario.
%   Run sens_run first. Needs Simulink. n_each designs per scenario
%   (default 6); each distinct design is simulated once. Restartable.
if nargin < 1, n_each = 6; end
out = 'results_sens';
sc = sens_scenarios();
cfg0 = ml_config(false);
if strcmpi(cfg0.engine,'simulink') && exist('ev_inverter_model.slx','file') == 0
    ev_build_model();
end
V = [];
for Vdc = [400 800]
    cache = fullfile(out, sprintf('sim_cache_%d.mat', Vdc));
    CX = zeros(0,5);  CY = [];
    if exist(cache,'file'), L = load(cache); CX = L.CX; CY = L.CY; end
    for s = 1:numel(sc)
        f = fullfile(out, sprintf('opt_%d_%02d.mat', Vdc, s));
        if ~exist(f,'file'), continue, end
        L = load(f);
        if isempty(L.X), continue, end
        X = L.X(ml_select(L.obj, n_each), :);
        Y = [];
        for i = 1:size(X,1)
            [hit, j] = ismember(X(i,:), CX, 'rows');
            if ~hit
                fprintf('%d V  %s  design %d/%d ...\n', Vdc, sc(s).name, i, size(X,1));
                y = ml_eval_design(cfg0, Vdc, X(i,:));
                CX(end+1,:) = X(i,:);  CY(end+1,:) = y; %#ok<AGROW>
                save(cache, 'CX', 'CY', '-v7');
                j = size(CX,1);
            end
            Y(i,:) = CY(j,:); %#ok<AGROW>
        end
        cfg = sens_config(sc(s));
        [~, g] = sens_assess(cfg, Vdc, X, Y, [], sc(s).price);
        row = struct('Vdc', Vdc, 'scenario', sc(s).name, 'verified', size(X,1), ...
            'feasible', nnz(all(g <= 0, 2)), 'max_Tj_excess_K', max(g(:,1)), ...
            'max_ripple_excess_pct', max(g(:,2)), 'max_THD_excess_pct', max(g(:,5)));
        if isempty(V), V = row; else, V(end+1) = row; end %#ok<AGROW>
        ev_write_csv(fullfile(out, 'sensitivity_verified.csv'), V);
    end
end
end
