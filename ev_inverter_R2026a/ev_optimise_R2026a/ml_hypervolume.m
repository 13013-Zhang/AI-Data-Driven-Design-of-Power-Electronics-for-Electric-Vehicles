function hv = ml_hypervolume(obj, lo, hi)
%ML_HYPERVOLUME  Dominated fraction of the box [lo, hi] (Monte Carlo, fixed seed).
if isempty(obj), hv = 0; return; end
rng(12345, 'twister');
ns = 200000;
S = rand(ns, size(obj,2));
P = (obj - repmat(lo, size(obj,1), 1))./repmat(hi - lo, size(obj,1), 1);
dom = false(ns,1);
for i = 1:size(P,1)
    dom = dom | all(S >= repmat(P(i,:), ns, 1), 2);
end
hv = mean(dom);
end
