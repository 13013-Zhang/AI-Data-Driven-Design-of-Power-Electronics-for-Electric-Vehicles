function idx = ml_select(obj, n)
%ML_SELECT  Spread n designs over a front: extremes first, then farthest points.
m = size(obj,1);
if m <= n, idx = (1:m).'; return; end
r = max(obj,[],1) - min(obj,[],1);  r(r == 0) = 1;
P = (obj - repmat(min(obj,[],1), m, 1))./repmat(r, m, 1);
idx = zeros(0,1);
for j = 1:size(obj,2)
    [~, k] = min(P(:,j));
    if ~any(idx == k), idx(end+1,1) = k; end %#ok<AGROW>
end
while numel(idx) < n
    d = inf(m,1);
    for k = idx.'
        d = min(d, sum((P - repmat(P(k,:), m, 1)).^2, 2));
    end
    d(idx) = -1;
    [~, k] = max(d);
    idx(end+1,1) = k; %#ok<AGROW>
end
end
