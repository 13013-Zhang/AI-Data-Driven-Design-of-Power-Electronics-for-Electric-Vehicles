function Y = ml_predict_all(M, X)
%ML_PREDICT_ALL  All outputs of all operating points for designs X.
F = ml_features(X);
Y = zeros(size(X,1), numel(M.best));
for j = 1:numel(M.best), Y(:,j) = ml_predict_one(M.best{j}, F); end
end
