function cfg = sens_config(sc)
%SENS_CONFIG  Stage-2 settings of the main result, with one scenario applied.
cfg = ml_config(false);
cfg.k_margin = 1;                  % the report's main result (results_ml)
if ~isempty(sc.weight), cfg.op_weight = sc.weight; end
for k = 1:2:numel(sc.change)
    name = sc.change{k};
    if strcmp(name, 'seed'), cfg.seed = sc.change{k+1};
    else, cfg.lim.(name) = sc.change{k+1};
    end
end
end
