function keep = ml_pareto(obj)
%ML_PARETO  Logical index of the non-dominated rows (all objectives minimised).
n = size(obj,1);
keep = true(n,1);
for i = 1:n
    d = all(obj <= repmat(obj(i,:), n, 1), 2) & any(obj < repmat(obj(i,:), n, 1), 2);
    if any(d), keep(i) = false; end
end
[~, first] = unique(obj, 'rows', 'first');          % drop exact duplicates
u = false(n,1);  u(first) = true;
keep = keep & u;
end
