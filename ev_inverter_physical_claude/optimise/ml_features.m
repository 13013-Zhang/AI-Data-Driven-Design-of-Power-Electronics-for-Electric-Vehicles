function F = ml_features(X)
%ML_FEATURES  Design vectors -> numeric predictors (modulation one-hot coded).
n = size(X,1);
H = zeros(n, numel(ev_mod_list()));
H(sub2ind(size(H), (1:n).', round(X(:,4)))) = 1;
F = [X(:,1), 1./X(:,1), 1./round(X(:,2)), X(:,3), double(round(X(:,5)) == 2), H];
end
